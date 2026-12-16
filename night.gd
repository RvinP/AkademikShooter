extends "res://runner.gd"

const Campus = preload("res://campus.gd")
const Gear = preload("res://night_gear.gd")
const Props = preload("res://night_props.gd")
const Trails = preload("res://night_trails.gd")
const Bodies = preload("res://revenants.gd")
const Hud = preload("res://night_hud.gd")
const REACH := 1.35
const INTERVAL := [0.42, 0.51, 0.33, 0.095, 0.65, 1.3, 0.85]

var props := Props.new()
var trails := Trails.new()
var capacity := 0
var swarm
var bodies
var coven
var seals := 0
var bars := 0
var charges := 0
var unlocked: Array[bool] = []
var next_use: Array[float] = []
var pulse := false
var nova := 0.0
var waypoint := Vector3(0,0,6)

func _ready() -> void:
	gear = Gear.new()
	add_child(sound)
	add_child(props)
	add_child(trails)
	_setup_level()
	next_use.resize(unlocked.size())
	if unlocked[slot]:
		gear.hold(slot,step_phase,0,elapsed)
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

func _setup_level() -> void:
	hud = Hud.new()
	var campus := Campus.new()
	add_child(campus)
	_spawn(Props.GATE)
	_demons(campus)
	swarm = load("res://swarm.gd").new()
	swarm.setup(campus)
	unlocked.resize(Props.SPARK + 1)
	props.setup(gear)

func _demons(campus: Node3D) -> void:
	coven = load("res://coven.gd").new()
	add_child(coven)
	coven.setup(campus)
	coven.damage.connect(_hurt)

func _set_state(next: String) -> void:
	pulse = false
	super(next)
	if coven:
		coven.warning.visible = state == "play"

func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if state != "play":
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		pulse = true
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_Q and evade_queued:
			return
		var choice: int = event.keycode - KEY_1
		if choice < 0 or choice >= unlocked.size():
			return
		if unlocked[choice]:
			slot = choice
			swing = 0
		else:
			_notice("Znajdź sprzęt: " + Gear.NAMES[choice])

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
	if click_slot >= 0:
		_attack(click_slot)
	elif attacking and slot == Props.SPARK:
		_attack(slot)
	if pulse:
		_supernova()
	click_slot = -1
	pulse = false
	trails.advance(delta)
	swing = maxf(0,swing-delta/minf(0.26,INTERVAL[slot]))
	if gear.visible:
		gear.hold(slot,step_phase,sin(swing*PI),elapsed)
	props.pose(elapsed,player.position,nova)
	swarm.advance(delta,player.position)
	bodies.pose(delta,swarm.zombies,player.position)
	if coven and state == "play":
		coven.advance(delta,player.position)
	hud.queue_redraw()

func _collect() -> void:
	var foot := Vector3(player.position.x,0,player.position.z)
	var closest := INF
	for item in props.drops:
		if not item.visible:
			continue
		var pos := Vector3(item.position.x,0,item.position.z)
		var distance := foot.distance_squared_to(pos)
		if distance > REACH*REACH:
			if item.kind == Props.SEAL and distance < closest:
				waypoint = pos
				closest = distance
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
			Props.SEAL:
				seals += 1
				props.exit_light.visible = seals == Props.SEALS.size()
				_notice("Wróć do bramy" if props.exit_light.visible else "Pieczęć   %d / 3" % seals)
			_:
				if item.kind == Props.BAR:
					bars += 1
				if not unlocked[slot]:
					slot = item.kind
				unlocked[item.kind] = true
				gear.visible = true
				_notice("Szybszy zamach" if item.kind == Props.BAR and bars > 1 else "%d    %s" % [item.kind+1,Gear.NAMES[item.kind]])
		item.visible = false
		sound.play("key")
	_check_exit(foot)

func _check_exit(foot: Vector3) -> void:
	if seals == Props.SEALS.size():
		waypoint = Vector3(0,0,8) if foot.z < 7 else Props.GATE
		if foot.distance_squared_to(Props.GATE) <= REACH*REACH:
			sound.play("win")
			_set_state("won")
	elif foot.z > 6:
		waypoint = Vector3(0,0,5)

func _attack(tool: int) -> void:
	if not unlocked[tool]:
		_notice("Podnieś sprzęt w biegu")
		return
	if elapsed < next_use[tool]:
		return
	next_use[tool] = elapsed + INTERVAL[tool]
	var origin := camera.global_position
	var direction := -camera.global_basis.z
	var hit: String
	trails.begin(tool,camera)
	match tool:
		Props.BAR:
			next_use[tool] -= 0.075*(bars-1)
			hit = swarm.strike(origin,direction,false)
		Props.SWORD:
			hit = swarm.slash(origin,direction)
		Props.STARS:
			hit = swarm.stars(origin,direction)
		Props.SPARK:
			hit = swarm.spark(origin,direction)
		Props.PRISM:
			hit = swarm.prism(origin,direction)
		Props.BELL:
			hit = swarm.bell(origin,direction)
		Props.COMET:
			hit = swarm.comet(origin,direction)
	trails.finish()
	if tool == slot:
		swing = 1
	sound.play("flash" if tool >= Props.SPARK else "slide")
	if not hit.is_empty():
		hit_time = 0.17
		if tool != Props.SPARK:
			sound.play("crack")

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
