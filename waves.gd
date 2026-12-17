extends "res://night.gd"

const Dorm = preload("res://night_dorm.gd")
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
	{count = 80, target = 35, hp = 36, groups = 6, pack = 2, interval = 2.64},
	{count = 100, target = 50, hp = 21, groups = 8, pack = 3, interval = 1.9},
	{count = 120, target = 55, hp = 24},
	{count = 140, target = 60, hp = 28},
	{count = 160, target = 70, hp = 32}
]
const DORM := {
	start = Vector3(0,0,19), gate = Dorm.GATE, bounds = Dorm.BOUNDS,
	drops = {
		Props.CLAWS: [Vector3(0,0,17),Vector3(-11,0,16),Vector3(36,0,19)],
		Props.SWORD: [Vector3(0,0,14),Vector3(-2.2,0,18),Vector3(-24,0,0),Vector3(-36,0,12),Vector3(36,4.8,53)],
		Props.HARPOON: [Vector3(0,0,-4),Vector3(-11,0,5),Vector3(36,0,-8)],
		Props.PISTOLS: [Vector3(0,0,-11),Vector3(2.2,0,18),Vector3(11,0,5),Vector3(24,0,0),Vector3(-36,4.8,53)],
		Props.BELLOWS: [Vector3(0,0,10),Vector3(-36,0,-8),Vector3(36,4.8,30)],
		Props.FLAIL: [Vector3(-11,0,0),Vector3(36,0,45)],
		Props.COIL: [Vector3(11,0,0),Vector3(-36,0,45),Vector3(-36,4.8,30)],
		Props.STAKE: [Vector3(36,0,0),Vector3(-36,0,0)],
		Props.AMMO: [Vector3(-39,0,0),Vector3(39,0,0),Vector3(-36,4.8,37),Vector3(36,0,12),Vector3(36,4.8,37)],
		Props.NOVA: [Vector3(0,0,6), Vector3(11,0,16), Vector3(-11,0,-16)],
		Props.KIT: [Vector3(0,0,-15), Vector3(-6,0,0), Vector3(6,0,0), Vector3(11,0,-16)]
	}
}
const VILLAGE := {
	start = Vector3(0,0,36), gate = Vector3(0,0,-12), bounds = preload("res://dark_village.gd").BOUNDS,
	drops = {
		Props.CLAWS: [Vector3(0,0,-8)],
		Props.SWORD: [Vector3(0,0,33),Vector3(0,0,15),Vector3(-4,0,30)],
		Props.HARPOON: [Vector3(-4,0,-4),Vector3(-18,0,18)],
		Props.PISTOLS: [Vector3(4,0,-4),Vector3(4,0,30)],
		Props.BELLOWS: [Vector3(0,0,31.5),Vector3(18,0,18)],
		Props.FLAIL: [Vector3(-19,0,28)], Props.COIL: [Vector3(19,0,28)],
		Props.STAKE: [Vector3(-13.5,0,18),Vector3(13.5,0,18)],
		Props.AMMO: [Vector3(-10,0,29), Vector3(10,0,29), Vector3(0,0,20)],
		Props.NOVA: [Vector3(0,0,24), Vector3(0,0,7), Vector3(0,0,-4)],
		Props.KIT: [Vector3(-19,0,12), Vector3(19,0,12), Vector3(0,0,10), Vector3(0,0,1)]
	}
}

class Checkpoint:
	var unlocked: Array[bool]
	var hotbar: Array[int]
	var ammo: Dictionary
	var sword_level: int
	var charges: int
	var slot: int
	var time: float
	var score: int

	func _init(game) -> void:
		unlocked = game.unlocked.duplicate()
		hotbar = game.hotbar.duplicate()
		ammo = game.ammo.duplicate(true)
		sword_level = game.gear.sword_level
		charges = game.charges
		slot = game.slot
		time = game.elapsed
		score = game.defeated()

var checkpoint: Checkpoint
var ammo: Dictionary
var reload_left := 0.0
var _recoil := 0.0
var dorm: Dorm
var has_rune := false
var _use_rune := false
var _use_blood := false
var blood_ready := 0.0
var blood_sources := PackedVector3Array()
var wave := 0
var previous := 0
var must_reenter := false
var course: Dictionary
var hunt := Hunt.new()
var _return_pose: Transform3D
var _deck_weapon: Props.Pickup
var cut := 0.0

func _setup_level() -> void:
	gear = preload("res://siege_gear.gd").new()
	hud = preload("res://waves_hud.gd").new()
	course = VILLAGE if checkpoint else DORM
	var arena: Node3D
	if checkpoint:
		arena = preload("res://dark_village.gd").new()
	else:
		dorm = Dorm.new()
		if OS.get_cmdline_user_args().has("--shots"):
			dorm.layout_seed = 217
		arena = dorm
	add_child(arena)
	_spawn(course.start)
	if checkpoint:
		unlocked.assign(checkpoint.unlocked)
		hotbar.assign(checkpoint.hotbar)
		ammo = checkpoint.ammo.duplicate(true)
		gear.sword_level = checkpoint.sword_level
		charges = checkpoint.charges
		slot = checkpoint.slot
		_notice("Dark Village   /   Punkt kontrolny")
	else:
		unlocked.resize(gear.names.size())
		for gun in GUNS:
			ammo[gun] = {magazine = 0, reserve = 0}
		_notice("Akademik   /   Zbieraj sprzęt w biegu")
	props.setup(gear,course.gate,course.drops,unlocked)
	swarm = preload("res://relic_swarm.gd").new()
	swarm.prepare(arena,course.bounds)
	swarm.gallery = dorm
	wave = 3 if checkpoint else 0
	for index in range(wave,wave+3):
		capacity += WAVES[index].count
	swarm.reinforce(WAVES[wave].count,player.position,wave+1)
	add_child(hunt)
	hunt.routes = swarm.routes
	hunt.damage.connect(_hurt)
	hunt.breach.connect(_open_panel)
	hunt.sound.connect(sound.play)
	hunt.surfaced.connect(_surface)
	hunt.cleared.connect(_finish_fight)
	sound.start_siege(dorm != null)

func _pickup(kind: int) -> void:
	if kind == Props.AMMO:
		for gun in GUNS:
			ammo[gun].reserve += GUNS[gun].capacity
		_notice("Amunicja   /   %s +24    %s +6" % [gear.names[Props.PISTOLS],gear.names[Props.STAKE]])
		return
	if kind in GUNS:
		if unlocked[kind]:
			ammo[kind].reserve += GUNS[kind].capacity
			_notice("%s    +%d" % [gear.names[kind],GUNS[kind].capacity])
			return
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
		if dorm and not roof and event.physical_keycode == KEY_E:
			_use_rune = true
		elif event.physical_keycode == KEY_R:
			_reload()
		elif event.physical_keycode == KEY_G:
			_use_blood = true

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
	_use_rune = false
	_use_blood = false
	super(next)

func _physics_process(delta: float) -> void:
	if state != "play":
		return
	if cut > 0:
		cut = maxf(0,cut-delta*1.45)
		hud.tape.set_shader_parameter("shock",cut)
		camera.rotation.z = sin(27*cut)*cut*0.085
	_cycle(delta)
	if dorm and not roof:
		dorm.advance(delta)
		if _use_rune:
			_use_rune = false
			_break_panel()
	if _use_blood:
		_use_blood = false
		_cast_blood()
	super(delta)
	if state != "play":
		return
	if hunt.boss:
		hunt.boss.advance(delta,roof.to_local(player.position) if roof else player.position)
		waypoint = hunt.boss.target()
	sound.advance_siege(delta,player.position,swarm.zombies,roof != null)

func _blood_exposed(point: Vector3) -> bool:
	if not camera.is_position_in_frustum(point):
		return false
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position,point,player.collision_mask)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _cast_blood() -> void:
	if elapsed < blood_ready:
		_notice("Krwawy żer   /   Odnowienie za %d s" % ceili(blood_ready-elapsed))
		return
	var eye := camera.global_position
	var target: Vector3 = hunt.boss.target() if hunt.boss else Vector3.INF
	var boss_hit := eye.distance_squared_to(target) <= BLOOD_REACH*BLOOD_REACH and _blood_exposed(target)
	if roof:
		blood_sources.clear()
	else:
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

func _break_panel() -> void:
	if not has_rune:
		_notice("Znajdź runę przy wyjściu z akademika")
		return
	if dorm.panels.is_empty():
		_notice("Oba skróty są już otwarte")
		return
	var eye := camera.global_position
	var ray := PhysicsRayQueryParameters3D.create(eye,eye - camera.global_basis.z * 4.0,player.collision_mask)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit.collider not in dorm.panels:
		_notice("Podejdź i wyceluj w pękniętą ścianę")
		return
	_open_panel(hit.collider)
	_notice("Skrót otwarty!")

func _open_panel(panel: StaticBody3D) -> void:
	var collision: CollisionShape3D = panel.shape_owner_get_owner(panel.get_shape_owners()[0])
	var box: BoxShape3D = collision.shape
	swarm.routes.open_panel(collision.global_transform * AABB(-box.size * 0.5,box.size),player.position)
	dorm.break_panel(panel)
	sound.play("crack")

func defeated() -> int:
	return swarm.zombies.size() - swarm.living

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
	var hit: String = "" if roof else swarm.use(tool,origin,direction,gear.sword_level)
	return "boss" if _strike_boss(tool,origin,direction) else hit

func _strike_boss(tool: int, origin: Vector3, direction: Vector3) -> bool:
	if not hunt.strike(tool,origin,direction,gear.sword_level):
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
	var hit := ""
	if not roof:
		var limit := hunt.pistol_reach(origin,direction) if tool == Props.PISTOLS else INF
		hit = swarm.use(tool,origin,direction,0,limit)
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
	hunt.summon(wave+1,WAVES[wave].hp,player.position,-camera.global_basis.z,dorm)
	_notice(hunt.boss.title)

func _surface() -> void:
	_return_pose = player.transform
	roof = preload("res://ward_roof.gd").new()
	roof.position = Hunt.ROOF
	add_child(roof)
	if not unlocked[Props.HARPOON]:
		_deck_weapon = props.place_weapon(gear,Hunt.ROOF+Vector3.BACK*7,Props.HARPOON)
	_relocate(Transform3D(Basis.IDENTITY,Hunt.ROOF+Vector3.BACK*11))
	sound.play("roar")
	_notice("Przebił strop!    /    Celuj w paszczę")

func _relocate(pose: Transform3D) -> void:
	cut = 1.0
	blood_sources.clear()
	trails.hide()
	player.transform = pose
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	pitch = 0
	_recoil = 0
	camera.rotation.x = 0
	click_slot = -1
	pulse = false
	swing = 0.0
	evade_wait = 0
	hurt = 0.9
	bodies.visible = roof == null
	sound.play("stomp")

func _finish_fight() -> void:
	if roof:
		if _deck_weapon:
			_deck_weapon.hide()
		roof.queue_free()
		roof = null
		_relocate(_return_pose)
	life = mini(100,life+30)
	if wave == 2 or wave == WAVES.size()-1:
		props.exit_light.show()
		sound.play("door")
		_notice("Brama otwarta! Wyjdź z niej i wróć" if must_reenter else "Brama otwarta! Biegnij do wyjścia")
	else:
		previous = defeated()
		wave += 1
		var batch: Dictionary = WAVES[wave]
		var arrivals: int = batch.groups * batch.pack if dorm else 0
		swarm.reinforce(batch.count - arrivals,player.position,wave+1)
		if arrivals:
			swarm.stream(dorm.windows,arrivals,batch.pack,batch.interval)
		sound.play("near")
		_notice("Fala %d    /    +%d    /    %s" % [wave+1,batch.count,swarm.TYPES[wave]])

func _check_exit(foot: Vector3) -> void:
	if dorm and not has_rune and foot.distance_squared_to(Dorm.RUNE) <= REACH*REACH:
		has_rune = true
		dorm.rune.hide()
		sound.play("key")
		_notice("Runa   /   %s   Rozbij pękniętą ścianę" % preload("res://bindings.gd").label(KEY_E))
	waypoint = course.gate
	if foot.distance_squared_to(course.gate) > REACH*REACH:
		must_reenter = false
		return
	if not props.exit_light.visible:
		must_reenter = true
		return
	if must_reenter:
		return
	if checkpoint:
		state = "leaving"
		var finale = load("res://titans.tscn").instantiate()
		finale.previous_score = checkpoint.score + defeated()
		finale.previous_time = checkpoint.time + elapsed
		get_tree().change_scene_to_node(finale)
	else:
		_enter_village(Checkpoint.new(self))

func _enter_village(save: Checkpoint) -> void:
	state = "leaving"
	var next = load(scene_file_path).instantiate()
	next.checkpoint = save
	get_tree().change_scene_to_node(next)

func _restart() -> void:
	if checkpoint and state == "lost":
		_enter_village(checkpoint)
	else:
		super()
