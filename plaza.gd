extends "res://runner.gd"

const RADIUS := 100.0
const STRIKE_RADIUS := 7.0

var ground := preload("res://plaza_paving.gd").new()
var basilica := preload("res://basilica.gd").new()
var herald := preload("res://last_trumpet.gd").new()
var queen := preload("res://judgement.gd").new()
var peal := 0
var strike_point := Vector3.ZERO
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
	var reached := floori(7.0*(queen.HEALTH-queen.health)/queen.HEALTH)
	if reached > peal:
		peal = reached
		_trumpet()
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
	basilica.advance(elapsed,surge,flood)
	herald.advance(elapsed,peal,0.0,surge,flood,queen.rush,queen.origin,queen.target)

func _trumpet() -> void:
	surge = 1.0
	sound.trumpet(peal)
	sound.judgement(peal)
	var ahead := player.position - player.basis.z*(25.0-2.0*peal)
	ahead.y = 0
	var flank := player.basis.x*(10.0 if peal%2 == 1 else -10.0)
	var limit := RADIUS-STRIKE_RADIUS
	if (ahead+flank).length_squared() > limit*limit and ahead.dot(flank) > 0:
		flank = -flank
	strike_point = (ahead+flank).limit_length(limit)
	strike_point.y = ground.height_at(strike_point)
	basilica.smite(strike_point)
	ground.strike(strike_point,STRIKE_RADIUS)
