extends "res://runner.gd"

const LEAD := 2.0
const PERIOD := 12.0
const WINDUP := 8.0
const REFUGES := [
	Vector3(-6,0,-9), Vector3(11,0,0), Vector3(-10,0,7), Vector3(6,0,-10),
	Vector3(-13,0,-3), Vector3(6,0,11), Vector3(1,0,-2)
]

var basilica := preload("res://basilica.gd").new()
var herald := preload("res://last_trumpet.gd").new()
var queen := preload("res://judgement.gd").new()
var duel := false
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
	add_child(herald)
	queen.hide()
	add_child(queen)
	add_child(sound)
	sound.start_plaza()
	gear = preload("res://thurible.gd").new()
	gear.hide()
	_spawn(REFUGES.back() if duel else Vector3(0,0,9))
	camera.far = 1000
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = preload("res://plaza_hud.gd").new()
	hud.game = self
	layer.add_child(hud)
	_set_state("play")
	if duel:
		peal = REFUGES.size()
		refuge = REFUGES.back()
		elapsed = LEAD+(peal-1)*PERIOD+WINDUP
		until_impact = 0
		pitch = 0.22
		camera.rotation.x = pitch
		queen.awaken(self)
	_scenery()

func _restart() -> void:
	var level = load(scene_file_path).instantiate()
	level.duel = duel
	_continue_to(level)

func menu_action(key: Key) -> void:
	if key == KEY_N and testing and state == "pause" and not duel:
		duel = true
		_restart()
	else:
		super(key)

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
	hit_time = maxf(0,hit_time-delta)
	var previous := elapsed
	elapsed += delta
	if duel:
		surge = maxf(0,surge-delta/1.6)
		queen.advance_fight(self,delta)
		if queen.fallen > 1.4:
			if flood == 0:
				sound.play("deluge")
			flood = minf(1,(queen.fallen-1.4)/4.0)
	else:
		_trumpets(previous)
	click_slot = -1
	_scenery()
	hud.queue_redraw()
	if flood >= 1.0:
		_continue_to(load("res://ocean.tscn").instantiate())

func _scenery() -> void:
	basilica.advance(elapsed,peal,refuge,0.0 if duel else radius,warning,surge,flood)
	herald.advance(elapsed,peal,warning,surge,flood,queen.rush,queen.origin,queen.target)

func _trumpets(previous: float) -> void:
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
		return
	warning = 0.0
	surge = maxf(0,1.0+until_impact/1.6)
	if previous < impact:
		sound.judgement(peal)
		if to_circle > 0:
			_hurt(34 + (peal-1)*2)
		if peal == REFUGES.size() and state == "play":
			duel = true
			queen.awaken(self)
