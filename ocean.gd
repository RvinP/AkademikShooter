extends "res://runner.gd"

const STAGES := [
	preload("res://breakwater.gd"), preload("res://hadal.gd"), preload("res://mantle.gd"),
	preload("res://ribbon.gd"), preload("res://bell.gd"), preload("res://corona.gd"),
	preload("res://abyss_fight.gd")
]
const ABYSS := 6
const SHOTS := ["marksman","rifle","pulse","heavy"]
const START := Vector3(0,10,24)
const DIVE_MINIMUM := Vector3(-32,-75,-8)
const COLLAPSE := 2.4
const MINIMUM := Vector3(-32,-12,-8)
const MAXIMUM := Vector3(32,19,40)
const DODGE := 7.0

var encounter := 0
var abyss_test := false
var abyss_phase := -1
var phase_start := 0.0
var shielded := false
var slowed := 0.0
var stage
var water
var canister: Node3D
var deep := false
var crossing := false
var route
var transition := 0.0
var entered := 0.0
var surface_y := 0.0
var leaking := false
var air := 100.0
var patch := 0.0
var inventory: Array[int] = [0]
var weapon := 0
var smite := false
var reload_left := 0.0
var reload_span := 0.0
var checkpoint_time := 0.0
var checkpoint_depth := 0.0
var checkpoint_weapon := 0
var checkpoint_count := 1
var trails := preload("res://night_trails.gd").new()

func _ready() -> void:
	if abyss_test and testing:
		encounter = ABYSS-1
		inventory = [0,1,2,3]
		weapon = 0
	elapsed = checkpoint_time
	deep = encounter > 0
	add_child(sound)
	sound.start_ocean(deep)
	add_child(trails)
	trails.glow.disable_fog = true
	gear = preload("res://harpoon.gd").new()
	_spawn(Vector3.ZERO)
	slot = gear.kind_slot(weapon)
	camera.far = 1000
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = preload("res://ocean_hud.gd").new()
	hud.game = self
	layer.add_child(hud)
	if abyss_test and testing:
		surface_y = START.y + 315.0
		player.position = START-camera.position
		_descend()
		player.position = route.goal-camera.position
		_cross(0.0)
	else:
		_begin()

func _begin() -> void:
	crossing = false
	checkpoint_time = elapsed
	checkpoint_weapon = weapon
	checkpoint_count = inventory.size()
	surface_y = START.y + checkpoint_depth
	life = 100
	stage = STAGES[encounter].new()
	stage.struck.connect(_hurt)
	stage.warning.connect(_warn)
	add_child(stage)
	if encounter >= 2:
		water = preload("res://brine.gd").new(encounter)
		stage.add_child(water)
	if deep:
		_place_canister()
	gear.show()
	_position(stage.aim)
	if encounter == ABYSS:
		_phase_changed()
	else:
		sound.whale(encounter,stage.aim)

func _phase_changed() -> void:
	abyss_phase = stage.phase
	phase_start = elapsed
	sound.abyss_phase(abyss_phase,stage.aim)
	if abyss_phase == 2:
		slowed = 0
		attacking = false
		gear.charge = 0

func _descend() -> void:
	surface_y = START.y + (depth() if deep else 10.0)
	if stage:
		stage.free()
		stage = null
	water = null
	canister = null
	deep = true
	crossing = true
	route = preload("res://seabed.gd").new(encounter+1)
	add_child(route)
	_position(route.goal)
	if encounter+1 < ABYSS:
		sound.whale(encounter+1,route.goal)

func depth() -> float:
	return maxf(0,surface_y-camera.global_position.y) if deep else 0.0

func _position(target: Vector3) -> void:
	entered = elapsed
	var eye := START
	if not deep:
		eye.y = stage.height_at(eye)+2.1
	player.position = eye - camera.position
	player.rotation.y = 0
	player.velocity = Vector3.ZERO
	pitch = atan2(target.y-eye.y,eye.z-target.z) * (1.0 if deep else 0.55)
	camera.rotation = Vector3(pitch,0,0)
	camera.fov = 66 if deep else 60
	hurt = 0
	hit_time = 0
	message_time = 0
	slowed = 0
	shielded = false
	evade_wait = 0
	reload_left = 0
	gear.loading = 0
	gear.hold(slot,step_phase,1,elapsed)
	_set_state("play")

func _set_state(next: String) -> void:
	gear.charge = 0
	if next == "lost":
		leaking = false
		patch = 0
	super(next)

func _restart() -> void:
	var next = load(scene_file_path).instantiate()
	next.smite = smite
	if state == "lost":
		next.encounter = encounter
		next.checkpoint_time = checkpoint_time
		next.checkpoint_depth = checkpoint_depth
		next.inventory = inventory.slice(0,checkpoint_count)
		next.weapon = checkpoint_weapon
	_continue_to(next)

func _unhandled_input(event: InputEvent) -> void:
	if state == "play" and testing and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_I:
			immortal = not immortal
		elif event.keycode == KEY_B:
			smite = not smite
	if state == "play" and (transition > 0 or (crossing and route.revealing)):
		return
	super(event)
	if state != "play" or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_Q and evade_queued and _direction() == Vector3.ZERO:
		evade_direction = Vector3.RIGHT if player.position.x <= 0 else Vector3.LEFT
	else:
		var index: int = event.keycode - KEY_1
		if index >= 0 and index < inventory.size() and weapon != inventory[index]:
			_equip(inventory[index])
			sound.play("load")

func _equip(kind: int) -> void:
	weapon = kind
	slot = gear.kind_slot(kind)
	click_slot = -1
	attacking = false
	gear.charge = 0
	gear.loading = 0
	gear.hold(slot,step_phase,1,elapsed)

func _direction() -> Vector3:
	var direction := super()
	if deep:
		direction.y = int(Input.is_key_pressed(KEY_SPACE)) - int(Input.is_key_pressed(KEY_CTRL))
	return direction.normalized()

func _move(delta: float) -> void:
	if evade_queued:
		evade_queued = false
		evade_wait = EVADE_COOLDOWN
		sound.play("near" if deep else "lapping")
	var burst := clampf(evade_wait - (EVADE_COOLDOWN-EVADE_DURATION),0,delta)
	var motion := _direction() * (12.0 if Input.is_key_pressed(KEY_SHIFT) else 9.0)
	player.velocity = motion.lerp(evade_direction*(DODGE/EVADE_DURATION),burst/delta)
	if not crossing and encounter == 4:
		player.velocity += stage.pull
	evade_wait = maxf(0,evade_wait-delta)
	step_phase += delta * player.velocity.length() * 0.46
	var eye := (camera.global_position + player.velocity*delta).clamp(DIVE_MINIMUM if crossing else MINIMUM,MAXIMUM)
	if not deep:
		eye.y = stage.height_at(eye)+2.1
	player.position = eye - camera.position
	var bank := -player.velocity.dot(player.basis.x)*0.0016
	camera.rotation.z = move_toward(camera.rotation.z,bank,delta*0.52)

func _warn() -> void:
	sound.surge(encounter,stage.aim)

func _hurt(amount: int) -> void:
	if shielded and not immortal and state == "play" and hurt <= 0:
		shielded = false
		sound.play("key")
		_notice("Osłona pochłonęła cios.")
		return
	var before := life
	super(amount)
	if deep and life < before and life > 0:
		leaking = true

func _place_canister() -> void:
	canister = Node3D.new()
	canister.position = Vector3(-14,4,8)
	canister.rotation.z = -0.21
	stage.add_child(canister)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("497273")
	steel.metallic = 0.45
	var tank := CapsuleMesh.new()
	tank.material = steel
	tank.height = 2.8
	var hull := MeshInstance3D.new()
	hull.mesh = tank
	canister.add_child(hull)
	var beacon := StandardMaterial3D.new()
	beacon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beacon.albedo_color = Color("ffcb63")
	var ring := CylinderMesh.new()
	ring.material = beacon
	ring.top_radius = 0.54
	ring.bottom_radius = 0.54
	ring.height = 0.25
	for y: float in [-0.8,0.8,1.43]:
		var band := MeshInstance3D.new()
		band.mesh = ring
		band.position.y = y
		if y > 1:
			band.scale = Vector3(0.39,1.7,0.39)
		canister.add_child(band)

func _seal() -> void:
	leaking = false
	patch = 0
	air = 100
	sound.play("key")
	_notice("Skafander szczelny. Pełny zapas powietrza.")

func _repair(delta: float) -> void:
	var tank: bool = not crossing and canister.visible and camera.global_position.distance_squared_to(canister.global_position) <= 16
	if not tank and not Input.is_physical_key_pressed(KEY_R):
		patch = 0
		return
	gear.charge = 0
	attacking = false
	click_slot = -1
	if tank:
		canister.hide()
	patch += delta/2.0
	if tank or patch >= 1:
		_seal()

func _fire() -> void:
	reload_span = gear.interval(weapon)
	reload_left = reload_span
	sound.play(SHOTS[weapon])
	if weapon == 0:
		sound.play("snare")
	var hit: bool = gear.fire_at(weapon,stage,camera,trails,step_phase,elapsed,smite)
	if weapon == 1:
		var eye := (camera.global_position + camera.global_basis.z*5.5).clamp(MINIMUM,MAXIMUM)
		if not deep:
			eye.y = stage.height_at(eye)+2.1
		player.position = eye-camera.position
	if not hit:
		return
	hit_time = 0.24
	sound.play("impact")
	match weapon:
		0:
			if air < 100:
				var previous := air
				air = minf(100,air+15)
				_notice("Powietrze   +%d%%" % ceili(air-previous))
		2:
			slowed = 2.4
		3:
			_seal()
			shielded = true
			_notice("Skafander szczelny. Osłona aktywna.")
	if stage.health == 0:
		slowed = 0
		transition = COLLAPSE
		sound.play("abyss" if deep else "toll")

func _cycle(delta: float) -> void:
	if reload_left > 0:
		if reload_left > 0.22 and reload_left-delta <= 0.22 and transition == 0 and abyss_phase != 2:
			sound.play("slide")
		reload_left = maxf(0,reload_left-delta)
		gear.loading = 1.0-smoothstep(0.0,reload_span-0.18,reload_left) if reload_left > 0 else 0.0
	var fire := false
	if not crossing and transition == 0 and patch == 0 and reload_left == 0 and abyss_phase != 2:
		if weapon != 3:
			fire = attacking or click_slot == slot
		elif attacking and (gear.charge == 0 or click_slot != slot):
			gear.charge = minf(1,gear.charge+delta/gear.CHARGE_TIME)
		elif gear.charge > 0 or click_slot == slot:
			fire = gear.charge == 1
			if not fire:
				_notice("Przytrzymaj LPM do pełnego naładowania.")
			gear.charge = 0
	click_slot = -1
	if fire:
		_fire()
	else:
		gear.hold(slot,step_phase,1,elapsed)
		if patch > 0:
			gear.position.y -= 0.11*smoothstep(0,0.12,patch)

func _physics_process(delta: float) -> void:
	if state != "play":
		return
	elapsed += delta
	hurt = maxf(0,hurt-delta)
	hit_time = maxf(0,hit_time-delta)
	message_time = maxf(0,message_time-delta)
	trails.advance(delta)
	if not crossing or not route.revealing:
		if transition == 0:
			_move(delta)
			if leaking:
				_repair(delta)
		_cycle(delta)
	if crossing:
		_cross(delta)
	else:
		if water:
			water.advance(delta)
		if encounter == ABYSS and abyss_phase != stage.phase:
			_phase_changed()
		var delay := minf(delta,slowed)
		slowed -= delay
		stage.advance(delta-delay*0.55,camera.global_position)
		if encounter == ABYSS and abyss_phase != stage.phase:
			_phase_changed()
		if transition > 0:
			_collapse(delta)
	if state != "play":
		return
	if deep:
		if leaking and not immortal and transition == 0:
			air = maxf(0,air-delta*5.0)
			if air == 0:
				life = 0
				_set_state("lost")
				sound.play("loss")
				return
		sound.dive_mix(delta,encounter+int(crossing),leaking,camera.global_position)
	hud.queue_redraw()

func _cross(delta: float) -> void:
	var eye := camera.global_position
	if not route.taken and eye.distance_squared_to(route.wreck) <= 16:
		route.salvage()
		_seal()
		if encounter < 3:
			inventory.append(encounter+1)
			_equip(encounter+1)
			_notice("%d   %s   /   Pełny zbiornik" % [inventory.size(),gear.kind_name(weapon)])
	var watching: bool = route.revealing
	var reached: bool = route.advance(delta,eye)
	if route.revealing:
		if not watching:
			gear.hide()
			leaking = false
			patch = 0
			player.velocity = Vector3.ZERO
			sound.whale(ABYSS,route.goal)
		var line: Vector3 = eye.direction_to(route.goal)
		var blend := 1.0-exp(-delta*4.5)
		player.rotation.y = lerp_angle(player.rotation.y,atan2(-line.x,-line.z),blend)
		pitch = lerpf(pitch,asin(line.y),blend)
		camera.rotation = Vector3(pitch,0,0)
	if not reached:
		return
	checkpoint_depth = depth()
	route.free()
	route = null
	encounter += 1
	_begin()

func _collapse(delta: float) -> void:
	var age := COLLAPSE-transition
	transition = maxf(0,transition-delta)
	var t := COLLAPSE-transition
	gear.position.y -= 0.32*smoothstep(0.27,1.22,t)
	camera.rotation.z = sin(t*5.3)*0.054*sin(t*PI/COLLAPSE)
	if deep:
		camera.fov = 66 - 13*smoothstep(0.0,2.1,t)
	else:
		var pull := smoothstep(1.47,COLLAPSE,t)
		player.position.y = stage.height_at(player.position)+2.1-camera.position.y-14*pull
		camera.rotation.x = lerpf(pitch,-0.54,smoothstep(1.06,2.2,t))
		camera.fov = 60 - 5*sin(t*PI/COLLAPSE) + 22*pull
		if age < 1.68 and t >= 1.68:
			sound.submerge()
	if transition == 0:
		if encounter == ABYSS:
			_set_state("won")
			sound.play("win")
		else:
			_descend()
