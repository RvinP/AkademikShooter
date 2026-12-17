@abstract
extends "res://runner.gd"

const Props = preload("res://night_props.gd")
const Trails = preload("res://night_trails.gd")
const Bodies = preload("res://revenants.gd")
const REACH := 1.35

const INTERVALS := [0.24, 0.36, 0.49, 0.13, 0.66, 1.32, 0.91, 0.72]
const CONTACT := [0.30, 0.32, 0.25, 0.0, 0.18, 0.45, 0.20, 0.0]
var props := Props.new()
var trails := Trails.new()
var capacity := 0
var swarm
var bodies

var charges := 0
var unlocked: Array[bool] = []
var hotbar: Array[int] = []
var next_use: Array[float] = []
var pulse := false
var nova := 0.0
var waypoint := Vector3(0,0,6)

func _ready() -> void:
	add_child(sound)
	add_child(props)
	add_child(trails)
	_setup_level()
	next_use.resize(unlocked.size())
	if unlocked[slot]:
		gear.hold(slot,step_phase,1,elapsed)
	gear.visible = unlocked[slot]
	add_child(swarm)
	bodies = Bodies.new()
	add_child(bodies)
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	layer.add_child(hud)
	hud.game = self
	bodies.setup(swarm.zombies,swarm.routes,capacity)
	bodies.pose(0.0,swarm.zombies,player.position)
	swarm.struck.connect(bodies.impact)
	swarm.struck.connect(trails.impact)
	swarm.damage.connect(_hurt)
	props.pose(0.0,player.position,0.0)
	_set_state("play")

@abstract func _setup_level() -> void

func _set_state(next: String) -> void:
	pulse = false
	super(next)

func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if state != "play":
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		pulse = true
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_Q and evade_queued:
			return
		var index: int = event.keycode - KEY_1
		if index < 0 or index >= hotbar.size():
			return
		if slot != hotbar[index]:
			slot = hotbar[index]
			swing = 0

func _physics_process(delta: float) -> void:
	if state != "play":
		return
	_move(delta)
	elapsed += delta
	hurt = maxf(0,hurt-delta)
	hit_time = maxf(0,hit_time-delta)
	message_time -= delta
	nova = maxf(0,nova-delta*2.7)
	_collect()
	if state != "play":
		return
	trails.advance(delta)
	if click_slot >= 0:
		_attack(click_slot)
	elif attacking and slot == Props.PISTOLS:
		_attack(slot)
	if pulse:
		_supernova()
	click_slot = -1
	pulse = false
	if gear.visible:
		var before := 1.0 - swing
		swing = maxf(0,swing-delta/minf(0.26,INTERVALS[slot]))
		var phase := 1.0 - swing
		var contact: bool = before < CONTACT[slot] and phase >= CONTACT[slot]
		if contact and slot in [Props.SWORD, Props.CLAWS]:
			trails.previous_tip = gear.muzzle_world()
		gear.hold(slot,step_phase,phase,elapsed)
		if contact:
			_contact(slot)
	props.pose(elapsed,player.position,nova)
	swarm.advance(delta,player.position)
	bodies.pose(delta,swarm.zombies,player.position)
	hud.queue_redraw()

func _collect() -> void:
	var foot := Vector3(player.position.x,0,player.position.z)
	for item in props.drops:
		if not item.visible or absf(player.position.y - item.floor_y) > 2.0:
			continue
		var pos := Vector3(item.position.x,0,item.position.z)
		var distance := foot.distance_squared_to(pos)
		if distance > REACH*REACH:
			continue
		match item.kind:
			Props.KIT:
				if life == 100:
					continue
				var healed := mini(50,100-life)
				life += healed
				_notice("Apteczka   +%d" % healed)
			Props.NOVA:
				charges += 1
				_notice("Supernowa   +1")
			_:
				_pickup(item.kind)
		item.visible = false
		sound.play("key")
	_check_exit(foot)

func _upgrade(kind: int) -> bool:
	if gear.levels[kind] == Props.MAX_LEVEL:
		_notice("%s +%d   /   Maksymalny poziom" % [gear.names[kind],Props.MAX_LEVEL])
		return false
	gear.levels[kind] += 1
	_notice("%s +%d   /   %s" % [gear.names[kind],gear.levels[kind],Props.EVOLUTION[kind]])
	return true

func _pickup(kind: int) -> void:
	if unlocked[kind]:
		_upgrade(kind)
		return
	if hotbar.is_empty():
		slot = kind
	unlocked[kind] = true
	hotbar.append(kind)
	gear.visible = true
	_notice("%d    %s" % [hotbar.size(),gear.names[kind]])

@abstract func _check_exit(foot: Vector3) -> void

func _attack(tool: int) -> void:
	if not unlocked[tool]:
		_notice("Podnieś sprzęt w biegu")
		return
	if elapsed < next_use[tool]:
		return
	next_use[tool] = elapsed + INTERVALS[tool]
	swing = 1
	if CONTACT[tool] == 0:
		_contact(tool)

func _contact(tool: int) -> void:
	trails.begin(tool,camera,gear.levels[tool])
	if not trails.ballistic:
		trails.start = gear.muzzle_world()
	var hit := _use(tool,camera.global_position,-camera.global_basis.z)
	trails.finish()
	if not hit.is_empty():
		hit_time = 0.17
		if tool == Props.CLAWS:
			life = mini(100,life+4+gear.levels[tool])
		sound.play("crack")

@abstract func _use(tool: int, origin: Vector3, direction: Vector3) -> String

func _supernova() -> void:
	if charges == 0:
		_notice("Znajdź ładunek Supernowej")
		return
	charges -= 1
	nova = 1.0
	props.pulse.position = player.position + Vector3.UP*0.68
	sound.play("flash")
	sound.play("door")
	var hit: String = swarm.strike(props.pulse.position,-camera.global_basis.z,true)
	if not hit.is_empty():
		hit_time = 0.3
		sound.play("crack")
