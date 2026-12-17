extends "res://runner.gd"

const Garden = preload("res://garden.gd")
const LIFT := 11.0
const MINIMUM := Vector3(-82,-8,-125)
const MAXIMUM := Vector3(82,120,42)

var score := 0
var fight_time := 0.0
var wings := false
var manual_view := false
var mourner := preload("res://castle_mourner.gd").new()
var cradle := preload("res://castle_cradle.gd").new()
var choir := preload("res://choir.gd").new(Vector3(-3.3,3.8,2.4))
var sky := preload("res://sky_devourer.gd").new(21.0)

func _ready() -> void:
	add_child(preload("res://cloud_sea.gd").new())
	add_child(Garden.new())
	mourner.position = Vector3(-83,-18,-132)
	mourner.rotation.y = 0.77
	add_child(mourner)
	cradle.position = Vector3(88,-18,-121)
	cradle.rotation.y = -0.84
	add_child(cradle)
	add_child(choir)
	add_child(sky)
	add_child(sound)
	sound.highland()
	gear = Node3D.new()
	_spawn(Garden.START)
	camera.far = 1000
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = preload("res://canopy_hud.gd").new()
	hud.game = self
	layer.add_child(hud)
	_set_state("play")

func _unhandled_input(event: InputEvent) -> void:
	if not wings and state == "play" and event is InputEventMouseMotion and absf(event.relative.y) > 0.1:
		manual_view = true
	super(event)

func _physics_process(delta: float) -> void:
	if state != "play":
		return
	elapsed += delta
	if wings:
		_fly(delta)
	else:
		_move(delta)
		if not manual_view:
			pitch = deg_to_rad(32)*(1.0-smoothstep(LIFT,LIFT+6,player.position.z))
			camera.rotation.x = pitch
		if player.position.z <= LIFT:
			wings = true
			player.velocity.y = 0
			player.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
			sound.play("key")
	var eye := camera.global_position
	choir.pose(elapsed,eye)
	mourner.pose(elapsed,eye)
	cradle.pose(elapsed,eye)
	sky.advance(delta,camera,sound)
	hud.queue_redraw()

func _fly(delta: float) -> void:
	var speed := 28.0 if Input.is_key_pressed(KEY_SHIFT) else 12.0
	var rise := int(jump_held) - int(Input.is_key_pressed(KEY_CTRL))
	player.velocity = _direction() * speed
	player.velocity.y = rise * speed * 1.2
	player.move_and_slide()
	player.position = player.position.clamp(MINIMUM,MAXIMUM)
	camera.position.y = 1.62 + sin(elapsed*1.9)*0.028
	camera.fov = move_toward(camera.fov,83.0 if player.velocity.length_squared() > 640 else 77.0,delta*22)
	var offset: Vector3 = player.position - Garden.LANDING
	if absf(offset.y) < 0.55 and Vector2(offset.x,offset.z).length() < 5:
		_set_state("won")
		sound.play("win")

func _restart() -> void:
	get_tree().change_scene_to_file("res://prologue.tscn")
