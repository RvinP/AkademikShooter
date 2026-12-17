extends "res://runner.gd"

const RADIUS := 100.0
const PLAGUES := [
	preload("res://plague_1.gd"),preload("res://plague_2.gd"),preload("res://plague_3.gd"),
	preload("res://plague_4.gd"),preload("res://plague_5.gd"),preload("res://plague_6.gd"),
	preload("res://plague_7.gd")
]
const PLAGUE_DURATION := 2.9

var ground := preload("res://plaza_paving.gd").new()
var basilica := preload("res://basilica.gd").new()
var herald := preload("res://last_trumpet.gd").new()
var queen := preload("res://judgement.gd").new()
var peal := 0
var plague
var plague_age := 0.0
var impact_pending := false
var surge := 0.0
var flood := 0.0

func _ready() -> void:
	add_child(ground)
	add_child(basilica)
	add_child(herald)
	add_child(queen)
	add_child(sound)
	sound.start_plaza()
	gear = preload("res://thurible.gd").new()
	_spawn(Vector3(1,0,-2))
	player.floor_snap_length = 0.4
	player.floor_constant_speed = true
	camera.far = 1000
	pitch = 0.22
	camera.rotation.x = pitch
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = preload("res://plaza_hud.gd").new()
	hud.game = self
	layer.add_child(hud)
	_set_state("play")
	queen.awaken(self)
	_scenery()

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
	if foot.length_squared() > RADIUS*RADIUS:
		foot = foot.limit_length(RADIUS)
		player.position = Vector3(foot.x,player.position.y,foot.y)
	hurt = maxf(0,hurt-delta)
	hit_time = maxf(0,hit_time-delta)
	elapsed += delta
	surge = maxf(0,surge-delta/1.6)
	ground.advance(delta)
	queen.advance_fight(self,delta)
	var reached := floori(8.0*(queen.HEALTH-queen.health)/queen.HEALTH)
	if reached > peal and reached <= PLAGUES.size():
		_trumpet(reached)
	elif plague:
		var before := plague_age
		plague_age += delta
		if plague_age >= PLAGUE_DURATION:
			plague.queue_free()
			plague = null
		else:
			plague.advance(self,before,plague_age)
	if queen.fallen > 1.4:
		if flood == 0:
			sound.play("deluge")
		flood = minf(1,(queen.fallen-1.4)/4.0)
	click_slot = -1
	_scenery()
	hud.queue_redraw()
	if flood >= 1.0:
		_continue_to(load("res://ocean.tscn").instantiate())

func _scenery() -> void:
	var eclipse := 0.0
	var shake := 0.0
	if plague and peal == 4:
		eclipse = smoothstep(0,0.42,plague_age)*(1.0-smoothstep(2.1,PLAGUE_DURATION,plague_age))
	if plague and peal == 7:
		shake = smoothstep(0.2,1.55,plague_age)*(1.0-smoothstep(1.6,2.7,plague_age))
	camera.rotation.z = 0.032*shake*sin(57*elapsed)
	camera.v_offset = 0.13*shake*sin(86*elapsed)
	basilica.advance(elapsed,surge,flood,eclipse)
	herald.advance(elapsed,peal,0.0,surge,flood,queen.rush,queen.origin,queen.target)

func _trumpet(number: int) -> void:
	peal = number
	surge = 1.0
	sound.trumpet(peal)
	plague = PLAGUES[peal-1].new()
	plague.position = Vector3(player.position.x,0,player.position.z)
	var back: Vector3 = player.position-queen.position
	plague.rotation.y = atan2(back.x,back.z)
	add_child(plague)
	plague_age = 0.0
	impact_pending = true
	plague.advance(self,-0.01,0.0)

func scar(local: Vector3, radius: float) -> void:
	if impact_pending:
		sound.judgement(peal)
		impact_pending = false
	var point: Vector3 = plague.to_global(local)
	point.y = 0.0
	ground.strike(point.limit_length(RADIUS),radius)
