extends "res://night.gd"

const Grotto = preload("res://grotto.gd")
const GUNS := {
	Props.PISTOLS: {capacity = 24, reload_time = 1.45, kick = 0.023, cue = "rifle"},
	Props.STAKE: {capacity = 6, reload_time = 2.0, kick = 0.061, cue = "marksman"}
}
const Hunt = preload("res://siege_hunt.gd")
const BLOOD_REACH := 12
const BLOOD_LIMIT := 4
const BLOOD_HEAL := 5
const BLOOD_COOLDOWN := 10
const WAVES := [
	{count = 60, target = 20, hp = 16},
	{count = 80, target = 35, hp = 20},
	{count = 100, target = 50, hp = 21},
	{count = 120, target = 55, hp = 24},
	{count = 140, target = 60, hp = 28},
	{count = 160, target = 70, hp = 32}
]
const HALFWAY := 3
const DROPS := {
	Props.CLAWS: [Vector3(0,0,27)],
	Props.SWORD: [Vector3(0,0,24), Vector3(0,0,3), Vector3(0,0,-26)],
	Props.SHARD: [Vector3(-2.2,0,28), Vector3(-5,0,22), Vector3(5,0,12), Vector3(-5,0,-12), Vector3(5,0,-21)],
	Props.PISTOLS: [Vector3(2.2,0,28), Vector3(0,0,20), Vector3(-5,0,0)],
	Props.BELLOWS: [Vector3(0,0,17)],
	Props.FLAIL: [Vector3(0,0,14)],
	Props.HARPOON: [Vector3(0,0,11)],
	Props.COIL: [Vector3(0,0,8)],
	Props.STAKE: [Vector3(0,0,5), Vector3(-5,0,-21)],
	Props.AMMO: [Vector3(-5,0,12), Vector3(5,0,0), Vector3(0,0,-15)],
	Props.NOVA: [Vector3(0,0,22), Vector3(0,0,-3), Vector3(5,0,-12), Vector3(0,0,-21)],
	Props.KIT: [Vector3(5,0,22), Vector3(-5,0,8), Vector3(0,0,-8), Vector3(5,0,-17), Vector3(0,0,-23.5)]
}

class Checkpoint:
	var unlocked: Array[bool]
	var hotbar: Array[int]
	var ammo: Dictionary
	var levels: PackedByteArray
	var shards: int
	var charges: int
	var slot: int
	var time: float
	var score: int
	var taken := PackedInt32Array()

	func _init(game) -> void:
		unlocked = game.unlocked.duplicate()
		hotbar = game.hotbar.duplicate()
		ammo = game.ammo.duplicate(true)
		levels = game.gear.levels.duplicate()
		shards = game.shards
		charges = game.charges
		slot = game.slot
		time = game.elapsed
		score = game.defeated()
		for i in game.props.drops.size():
			if not game.props.drops[i].visible:
				taken.append(i)

var checkpoint: Checkpoint
var saved: Dictionary
var ammo: Dictionary
var shards := 0
var reload_left := 0.0
var _recoil := 0.0
var cave := Grotto.new()
var prior_score := 0
var _use_blood := false
var blood_ready := 0.0
var blood_sources := PackedVector3Array()
var wave := 0
var previous := 0
var hunt := Hunt.new()
const Hole = preload("res://black_hole.gd")
var hole: Hole

func _setup_level() -> void:
	gear = preload("res://siege_gear.gd").new()
	hud = preload("res://waves_hud.gd").new()
	add_child(cave)
	if testing:
		hole = Hole.new()
		add_child(hole)
		hole.hide()
	_spawn(Grotto.START)
	unlocked.resize(gear.names.size())
	for gun in GUNS:
		ammo[gun] = {magazine = 0, reserve = 0}
	props.setup(gear,Grotto.GATE,DROPS)
	if checkpoint:
		unlocked.assign(checkpoint.unlocked)
		hotbar.assign(checkpoint.hotbar)
		ammo = checkpoint.ammo.duplicate(true)
		gear.levels = checkpoint.levels.duplicate()
		shards = checkpoint.shards
		charges = checkpoint.charges
		slot = checkpoint.slot
		elapsed = checkpoint.time
		prior_score = checkpoint.score
		previous = prior_score
		wave = HALFWAY
		for i in checkpoint.taken:
			props.drops[i].hide()
		_notice("Jaskinia   /   Druga połowa próby")
	else:
		if not saved.is_empty():
			for kind: int in saved.hotbar:
				_pickup(kind)
		_notice("Jaskinia   /   Zbieraj sprzęt w biegu")
	swarm = preload("res://relic_swarm.gd").new()
	swarm.prepare(cave,Grotto.BOUNDS)
	for index in range(wave,WAVES.size()):
		capacity += WAVES[index].count
	swarm.reinforce(WAVES[wave].count,player.position,wave+1)
	add_child(hunt)
	hunt.routes = swarm.routes
	hunt.damage.connect(_hurt)

	hunt.sound.connect(sound.play)

	hunt.cleared.connect(_finish_fight)
	sound.start_siege()

func _pickup(kind: int) -> void:
	if kind == Props.SHARD:
		shards += 1
		_notice("Krwawy odłamek   /   U   Ulepsz broń w ręku")
		return
	if kind == Props.AMMO:
		for gun in GUNS:
			ammo[gun].reserve += GUNS[gun].capacity
		_notice("Amunicja   /   %s +24    %s +6" % [gear.names[Props.PISTOLS],gear.names[Props.STAKE]])
		return
	if kind in GUNS:
		if unlocked[kind]:
			ammo[kind].reserve += GUNS[kind].capacity
		else:
			ammo[kind].magazine = GUNS[kind].capacity
			ammo[kind].reserve += 2 * GUNS[kind].capacity
	super(kind)

func _unhandled_input(event: InputEvent) -> void:
	var before := slot
	super(event)
	if state != "play":
		return
	if before != slot:
		reload_left = 0
		click_slot = -1
	elif reload_left > 0 and click_slot == slot and ammo[slot].magazine > 0:
		reload_left = 0
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R:
			_reload()
		elif event.physical_keycode == KEY_G:
			_use_blood = true
		elif event.keycode == KEY_U:
			if not unlocked[slot]:
				_notice("Najpierw podnieś broń")
			elif not testing and not shards:
				_notice("Znajdź czerwony odłamek")
			elif _upgrade(slot) and not testing:
				shards -= 1
		elif testing and event.keycode == KEY_B:
			hole.queued = true
		elif testing and event.keycode == KEY_I:
			immortal = not immortal

func _reload() -> void:
	if slot not in GUNS or not unlocked[slot] or reload_left > 0:
		return
	if ammo[slot].magazine == GUNS[slot].capacity:
		return
	if not ammo[slot].reserve:
		_notice("Brak amunicji   /   Poszukaj zielonej skrzynki")
		return
	reload_left = GUNS[slot].reload_time
	sound.play("reload")

func _cycle(delta: float) -> void:
	if _recoil > 0:
		var recovery := minf(_recoil,delta*0.19)
		_recoil -= recovery
		pitch = maxf(-1.32,pitch-recovery)
		camera.rotation.x = pitch
	gear.loading = 0.0
	if reload_left <= 0:
		return
	reload_left = maxf(0,reload_left-delta)
	if reload_left > 0:
		gear.loading = 1.0 - reload_left/GUNS[slot].reload_time
		return
	var rounds := mini(GUNS[slot].capacity - ammo[slot].magazine,ammo[slot].reserve)
	ammo[slot].reserve -= rounds
	ammo[slot].magazine += rounds

func _set_state(next: String) -> void:

	_use_blood = false
	if hole:
		hole.queued = false
	super(next)

func _physics_process(delta: float) -> void:
	if state != "play":
		return
	_cycle(delta)
	if hole:
		hole.advance(self,delta)
	if _use_blood:
		_use_blood = false
		_cast_blood()
	super(delta)
	if state != "play":
		return
	if hunt.boss:
		hunt.boss.advance(delta,player.position)
		waypoint = hunt.boss.target()
	sound.advance_siege(delta,player.position,swarm.zombies)

func _blood_exposed(point: Vector3) -> bool:
	return camera.is_position_in_frustum(point) and swarm.routes.clear(camera.global_position,point)

func _cast_blood() -> void:
	if elapsed < blood_ready:
		_notice("Krwawy żer   /   Odnowienie za %d s" % ceili(blood_ready-elapsed))
		return
	var eye := camera.global_position
	var target: Vector3 = hunt.boss.target() if hunt.boss else Vector3.INF
	var boss_hit := eye.distance_squared_to(target) <= BLOOD_REACH*BLOOD_REACH and _blood_exposed(target)
	blood_sources = swarm.reap(eye,BLOOD_REACH,BLOOD_LIMIT-int(boss_hit),_blood_exposed)
	if boss_hit:
		blood_sources.append(target)
	if blood_sources.is_empty():
		_notice("Krwawy żer   /   Brak widocznych celów do %d m" % BLOOD_REACH)
		return
	blood_ready = elapsed + BLOOD_COOLDOWN
	var healed := mini(100-life,BLOOD_HEAL*blood_sources.size())
	life += healed
	hit_time = 0.3
	sound.play("toll")
	sound.play("spit")
	var result := "+%d kondycji" % healed if healed else "Pełna kondycja"
	_notice("Krwawy żer   ×%d   /   %s" % [blood_sources.size(),result])
	if boss_hit:
		hunt.apply_hit(5)
	_advance_wave()

func defeated() -> int:
	return prior_score + swarm.zombies.size() - swarm.living

func _attack(tool: int) -> void:
	if reload_left > 0:
		return
	if tool in GUNS and unlocked[tool] and not ammo[tool].magazine:
		attacking = false
		sound.play("empty")
		return
	super(tool)

func _contact(tool: int) -> void:
	super(tool)
	_advance_wave()

func _use(tool: int, origin: Vector3, direction: Vector3) -> String:
	if tool in GUNS:
		return _shoot(tool,origin,direction)
	match tool:
		Props.CLAWS, Props.SWORD: sound.play("blade")
		Props.FLAIL: sound.play("heavy")
		Props.HARPOON: sound.play("snare")
		Props.BELLOWS: sound.play("spit")
		Props.COIL: sound.play("flash")
	var hit: String = swarm.use(tool,origin,direction,gear.levels[tool])
	return "boss" if _strike_boss(tool,origin,direction) else hit

func _strike_boss(tool: int, origin: Vector3, direction: Vector3) -> bool:
	if not hunt.strike(tool,origin,direction,gear.levels[tool]):
		return false
	trails.impact(-1,"boss",hunt.impact,direction,false)
	return true

func _shoot(tool: int, origin: Vector3, direction: Vector3) -> String:
	var gun: Dictionary = GUNS[tool]
	ammo[tool].magazine -= 1
	sound.play(gun.cue)
	var kick := minf(gun.kick,1.32-pitch)
	_recoil += kick
	pitch += kick
	camera.rotation.x = pitch
	trails.start = gear.shoot(tool,step_phase,elapsed)
	var limit := hunt.pistol_reach(origin,direction) if tool == Props.PISTOLS else INF
	var hit: String = swarm.use(tool,origin,direction,gear.levels[tool],limit)
	if (tool == Props.STAKE or hit.is_empty()) and _strike_boss(tool,origin,direction):
		return "boss"
	if hit.is_empty():
		trails.miss(origin + direction*Props.reach(tool),player.collision_mask)
	return hit

func _supernova() -> void:
	var available := charges > 0
	super()
	if not available:
		return
	if hunt.strike(Props.NOVA,props.pulse.position,-camera.global_basis.z):
		hit_time = 0.3
	_advance_wave()

func _advance_wave() -> void:
	if props.exit_light.visible or hunt.boss or defeated() - previous < WAVES[wave].target:
		return
	hunt.summon(wave+1,WAVES[wave].hp,player.position,-camera.global_basis.z,cave)
	_notice(hunt.boss.title)

func _finish_fight() -> void:
	life = mini(100,life+30)
	if wave == WAVES.size()-1:
		cave.open_gate()
		props.exit_light.show()
		sound.play("door")
		_notice("Biegnij do światła!")
		return
	previous = defeated()
	wave += 1
	if wave == HALFWAY:
		checkpoint = Checkpoint.new(self)
	var batch: Dictionary = WAVES[wave]
	swarm.reinforce(batch.count,player.position,wave+1)
	sound.play("near")
	if wave == 2 or wave == 4:
		shards += 1
		_notice("Fala %d    /    Odłamek z bossa    /    U   Ulepsz broń" % [wave+1])
	elif wave == HALFWAY:
		_notice("Punkt kontrolny   /   Fala 4")
	else:
		_notice("Fala %d    /    +%d    /    %s" % [wave+1,batch.count,swarm.TYPES[wave]])

func _check_exit(foot: Vector3) -> void:
	waypoint = Grotto.GATE
	if not props.exit_light.visible or foot.distance_squared_to(Grotto.GATE) > REACH*REACH:
		return
	state = "leaving"
	var garden = load("res://canopy.tscn").instantiate()
	garden.score = defeated()
	garden.fight_time = elapsed
	_continue_to(garden)

func _restart() -> void:
	var next = load(scene_file_path).instantiate()
	next.checkpoint = checkpoint
	next.saved = saved
	_continue_to(next)
