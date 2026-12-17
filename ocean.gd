extends "res://runner.gd"

const Props = preload("res://night_props.gd")
const RELOAD := 0.9
const COLLAPSE := 2.4
const MINIMUM := Vector3(-32,-12,-8)
const MAXIMUM := Vector3(32,19,40)
const DODGE := 7.0

var stage
var deep := false
var reload_left := 0.0
var transition := 0.0
var checkpoint_time := 0.0
var trails := preload("res://night_trails.gd").new()

func _ready() -> void:
	elapsed = checkpoint_time
	add_child(sound)
	sound.start_ocean(deep)
	add_child(trails)
	trails.glow.disable_fog = true
	slot = Props.STAKE
	gear = preload("res://harpoon.gd").new()
	_spawn(Vector3.ZERO)
	camera.far = 1000
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = preload("res://ocean_hud.gd").new()
	hud.game = self
	layer.add_child(hud)
	_begin()

func _begin() -> void:
	if deep:
		stage = preload("res://hadal.gd").new()
	else:
		stage = preload("res://breakwater.gd").new()
	stage.struck.connect(_hurt)
	stage.warning.connect(_warn)
	add_child(stage)
	var eye := Vector3(0,10,24)
	if not deep:
		eye.y = stage.height_at(eye)+2.1
	player.position = eye - camera.position
	player.rotation.y = 0
	player.velocity = Vector3.ZERO
	pitch = atan2(stage.aim.y-eye.y,eye.z-stage.aim.z) * (1.0 if deep else 0.55)
	camera.rotation = Vector3(pitch,0,0)
	camera.fov = 66 if deep else 60
	life = 100
	hurt = 0
	hit_time = 0
	evade_wait = 0
	reload_left = 0
	gear.loading = 0
	gear.hold(slot,step_phase,1,elapsed)
	_set_state("play")

func _restart() -> void:
	var next = load(scene_file_path).instantiate()
	if state == "lost" and deep:
		next.deep = true
		next.checkpoint_time = checkpoint_time
	_continue_to(next)

func _unhandled_input(event: InputEvent) -> void:
	if state == "play" and transition > 0:
		return
	super(event)
	if state != "play" or not event is InputEventKey or not event.pressed or event.echo:
		return
	if testing and event.keycode == KEY_I:
		immortal = not immortal
	elif event.physical_keycode == KEY_Q and evade_queued and _direction() == Vector3.ZERO:
		evade_direction = Vector3.RIGHT if player.position.x <= 0 else Vector3.LEFT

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
	evade_wait = maxf(0,evade_wait-delta)
	step_phase += delta * player.velocity.length() * 0.46
	var eye := (camera.global_position + player.velocity*delta).clamp(MINIMUM,MAXIMUM)
	if not deep:
		eye.y = stage.height_at(eye)+2.1
	player.position = eye - camera.position
	var bank := -player.velocity.dot(player.basis.x)*0.0016
	camera.rotation.z = move_toward(camera.rotation.z,bank,delta*0.52)

func _warn() -> void:
	if deep:
		sound.play("pulse")
	sound.play("toll" if deep else "abyss")

func _fire() -> void:
	var eye := camera.global_position
	var ray := -camera.global_basis.z
	var distance := eye.distance_to(stage.aim)
	trails.begin(Props.HARPOON,camera,0)
	trails.start = gear.shoot(slot,step_phase,elapsed)
	reload_left = RELOAD
	sound.play("marksman")
	sound.play("snare")
	if stage.shoot(eye,ray):
		trails.impact(-1,"boss",eye+ray*distance,ray,false)
		hit_time = 0.24
		sound.play("impact")
		if stage.health == 0:
			transition = COLLAPSE
			sound.play("abyss" if deep else "toll")
	else:
		trails.miss(eye+ray*180,player.collision_mask)
	trails.finish()

func _cycle(delta: float) -> void:
	if reload_left > 0:
		if reload_left > 0.22 and reload_left-delta <= 0.22 and transition == 0:
			sound.play("slide")
		reload_left = maxf(0,reload_left-delta)
		gear.loading = 1.0-smoothstep(0.0,RELOAD-0.18,reload_left) if reload_left > 0 else 0.0
	if transition == 0 and reload_left == 0 and (attacking or click_slot == slot):
		_fire()
	else:
		gear.hold(slot,step_phase,1,elapsed)
	click_slot = -1

func _physics_process(delta: float) -> void:
	if state != "play":
		return
	elapsed += delta
	hurt = maxf(0,hurt-delta)
	hit_time = maxf(0,hit_time-delta)
	trails.advance(delta)
	if transition == 0:
		_move(delta)
	_cycle(delta)
	stage.advance(delta,camera.global_position)
	if transition > 0:
		_collapse(delta)
	hud.queue_redraw()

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
	if transition > 0:
		return
	if deep:
		_set_state("won")
		sound.play("win")
	else:
		stage.free()
		deep = true
		checkpoint_time = elapsed
		_begin()
