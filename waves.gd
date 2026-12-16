extends "res://night.gd"

const Dorm = preload("res://night_dorm.gd")
const WAVES := [
	{count = 60, target = 20},
	{count = 80, target = 35, groups = 6, pack = 2, interval = 2.64},
	{count = 100, target = 50, groups = 8, pack = 3, interval = 1.9}
]
const DORM := {
	start = Vector3(0,0,19), gate = Dorm.GATE, bounds = Dorm.BOUNDS,
	drops = {
		Props.BAR: [Vector3(0,0,17),Vector3(-11,0,16)],
		Props.SWORD: [Vector3(0,0,14)], Props.STARS: [Vector3(0,0,-4)],
		Props.SPARK: [Vector3(0,0,-11)], Props.PRISM: [Vector3(0,0,10)],
		Props.BELL: [Vector3(-11,0,0)], Props.COMET: [Vector3(11,0,0)],
		Props.NOVA: [Vector3(0,0,6), Vector3(11,0,16), Vector3(-11,0,-16)],
		Props.KIT: [Vector3(0,0,-15), Vector3(-6,0,0), Vector3(6,0,0), Vector3(11,0,-16)]
	}
}
const PLAZA := {
	start = Vector3(0,0,36), gate = Vector3(0,0,-12), bounds = Rect2(-24,-16,48,55),
	drops = {
		Props.BAR: [Vector3(0,0,33),Vector3(0,0,-8)],
		Props.SWORD: [Vector3(0,0,15)], Props.STARS: [Vector3(-4,0,-4)],
		Props.SPARK: [Vector3(4,0,-4)], Props.PRISM: [Vector3(0,0,29)],
		Props.BELL: [Vector3(-19,0,28)], Props.COMET: [Vector3(19,0,28)],
		Props.NOVA: [Vector3(0,0,24), Vector3(0,0,7), Vector3(0,0,-4)],
		Props.KIT: [Vector3(-19,0,12), Vector3(19,0,12), Vector3(0,0,10), Vector3(0,0,1)]
	}
}

class Checkpoint:
	var unlocked: Array[bool]
	var bars: int
	var charges: int
	var slot: int
	var time: float
	var score: int

	func _init(game) -> void:
		unlocked = game.unlocked.duplicate()
		bars = game.bars
		charges = game.charges
		slot = game.slot
		time = game.elapsed
		score = game.defeated()

var checkpoint: Checkpoint
var dorm: Dorm
var has_rune := false
var _use_rune := false
var wave := 0
var previous := 0
var must_reenter := false
var course: Dictionary

func _setup_level() -> void:
	hud = preload("res://waves_hud.gd").new()
	course = PLAZA if checkpoint else DORM
	var arena: Node3D
	if checkpoint:
		arena = preload("res://night_campus.gd").new()
	else:
		dorm = Dorm.new()
		arena = dorm
	add_child(arena)
	_spawn(course.start)
	if checkpoint:
		_demons(arena)
		unlocked.assign(checkpoint.unlocked)
		bars = checkpoint.bars
		charges = checkpoint.charges
		slot = checkpoint.slot
		_notice("Politechnika   /   Punkt kontrolny")
	else:
		unlocked.resize(Gear.NAMES.size())
		_notice("Akademik   /   Zbieraj sprzęt w biegu")
	props.setup(gear,course.gate,course.drops,unlocked)
	swarm = preload("res://relic_swarm.gd").new()
	swarm.prepare(arena,course.bounds)
	for batch in WAVES:
		capacity += batch.count
	swarm.reinforce(WAVES[wave].count,player.position)

func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if dorm and state == "play" and event is InputEventKey and event.physical_keycode == KEY_E and event.pressed and not event.echo:
		_use_rune = true

func _set_state(next: String) -> void:
	_use_rune = false
	super(next)

func _physics_process(delta: float) -> void:
	if dorm and state == "play":
		dorm.advance(delta)
		if _use_rune:
			_use_rune = false
			_break_panel()
	super(delta)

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
	var panel: StaticBody3D = hit.collider
	var collision: CollisionShape3D = panel.shape_owner_get_owner(panel.shape_find_owner(hit.shape))
	var box: BoxShape3D = collision.shape
	swarm.routes.open_panel(collision.global_transform * AABB(-box.size * 0.5,box.size),player.position)
	dorm.break_panel(panel)
	sound.play("crack")
	_notice("Skrót otwarty!")

func defeated() -> int:
	return swarm.zombies.size() - swarm.living

func _attack(tool: int) -> void:
	super(tool)
	_advance_wave()

func _supernova() -> void:
	super()
	_advance_wave()

func _advance_wave() -> void:
	if props.exit_light.visible or defeated() - previous < WAVES[wave].target:
		return
	if wave + 1 == WAVES.size():
		props.exit_light.show()
		sound.play("door")
		_notice("Brama otwarta! Wyjdź z niej i wróć" if must_reenter else "Brama otwarta! Biegnij do wyjścia")
	else:
		previous = defeated()
		wave += 1
		var batch: Dictionary = WAVES[wave]
		var arrivals: int = batch.groups * batch.pack if dorm else 0
		swarm.reinforce(batch.count - arrivals,player.position)
		if arrivals:
			swarm.stream(dorm.windows,arrivals,batch.pack,batch.interval)
		sound.play("near")
		_notice("Fala %d    /    +%d nieumarłych" % [wave+1,batch.count])

func _check_exit(foot: Vector3) -> void:
	if dorm and not has_rune and foot.distance_squared_to(Dorm.RUNE) <= REACH*REACH:
		has_rune = true
		dorm.rune.hide()
		sound.play("key")
		_notice("Runa   /   %s   Rozbij pękniętą ścianę" % preload("res://bindings.gd").label(KEY_E))
	waypoint = Vector3(0,0,6) if checkpoint and foot.z > 7 else course.gate
	if foot.distance_squared_to(course.gate) > REACH*REACH:
		must_reenter = false
		return
	if not props.exit_light.visible:
		must_reenter = true
		return
	if must_reenter:
		return
	if checkpoint:
		sound.play("win")
		_set_state("won")
	else:
		_enter_plaza(Checkpoint.new(self))

func _enter_plaza(save: Checkpoint) -> void:
	state = "leaving"
	var next = load(scene_file_path).instantiate()
	next.checkpoint = save
	get_tree().change_scene_to_node(next)

func _restart() -> void:
	if checkpoint and state == "lost":
		_enter_plaza(checkpoint)
	else:
		super()
