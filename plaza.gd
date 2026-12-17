extends "res://runner.gd"

const LEAD := 2.0
const PERIOD := 12.0
const WINDUP := 8.0
const REFUGES := [
	Vector3(-6,0,-9), Vector3(11,0,0), Vector3(-10,0,7), Vector3(6,0,-10),
	Vector3(-13,0,-3), Vector3(6,0,11), Vector3(1,0,-2)
]

var basilica := preload("res://basilica.gd").new()
var peal := 1
var refuge: Vector3 = REFUGES[0]
var radius := 5.0
var warning := 0.0
var surge := 0.0
var flood := 0.0
var until_impact := LEAD + WINDUP
var to_circle: float:
	get:
		var distance := Vector3(player.position.x,0,player.position.z).distance_to(refuge)
		return 0.0 if is_equal_approx(distance,radius) else distance-radius

func _ready() -> void:
	add_child(basilica)
	add_child(sound)
	sound.start_plaza()
	gear = Node3D.new()
	_spawn(Vector3(0,0,9))
	camera.far = 1000
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = preload("res://plaza_hud.gd").new()
	hud.game = self
	layer.add_child(hud)
	_set_state("play")
	basilica.advance(elapsed,peal,refuge,radius,warning,surge,flood)

func _restart() -> void:
	_continue_to(load(scene_file_path).instantiate())

func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if testing and state == "play" and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_I:
		immortal = not immortal

func _physics_process(delta: float) -> void:
	if state != "play":
		return
	_move(delta)
	var foot := Vector2(player.position.x,player.position.z)
	if foot.length_squared() > 22*22:
		foot = foot.limit_length(22)
		player.position = Vector3(foot.x,player.position.y,foot.y)
	hurt = maxf(0,hurt-delta)
	var previous := elapsed
	elapsed += delta
	var start := LEAD + (peal-1)*PERIOD
	if elapsed >= start+PERIOD and peal < REFUGES.size():
		peal += 1
		start += PERIOD
		refuge = REFUGES[peal-1]
		radius = 5.0 - (peal-1)/3.0
	if previous < start and elapsed >= start:
		sound.trumpet(peal)
	var impact := start + WINDUP
	until_impact = impact - elapsed
	if until_impact > 0:
		warning = maxf(0,1.0-until_impact/WINDUP)
	else:
		warning = 0.0
		surge = maxf(0,1.0+until_impact/1.6)
		if previous < impact:
			sound.judgement(peal)
			if to_circle > 0:
				_hurt(34 + (peal-1)*2)
		if peal == REFUGES.size() and state == "play":
			flood = minf(1.0,-until_impact/(PERIOD-WINDUP))
	basilica.advance(elapsed,peal,refuge,radius,warning,surge,flood)
	hud.queue_redraw()
	if flood >= 1.0:
		_continue_to(load("res://ocean.tscn").instantiate())
