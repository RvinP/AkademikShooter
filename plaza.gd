extends "res://runner.gd"

const RADIUS := preload("res://plaza_paving.gd").LIMIT
const HORNS := [
	{title="Krwawy Jeleń", attack="POROŻE", monster=preload("res://hail_stag.gd"), plague=preload("res://plague_1.gd")},
	{title="Piec Popiołów", attack="MŁOT", monster=preload("res://furnace_beast.gd"), plague=preload("res://plague_2.gd")},
	{title="Żmij Goryczy", attack="UKĄSZENIE", monster=preload("res://bile_hydra.gd"), plague=preload("res://plague_3.gd")},
	{title="Serafin Zaćmienia", attack="SKRZYDŁA", monster=preload("res://eclipse_seraph.gd"), plague=preload("res://plague_4.gd")},
	{title="Królowa szarańczy", attack="ŻĄDŁO", monster=preload("res://locust_queen.gd"), plague=preload("res://plague_5.gd")},
	{title="Jeździec Końca", attack="TRATOWANIE", monster=preload("res://pale_rider.gd"), plague=preload("res://plague_6.gd")},
	{title="Gardziel Ziemi", attack="SZCZĘKI", monster=preload("res://rift_maw.gd"), plague=preload("res://plague_7.gd")}
]
const PLAGUE_DURATION := 2.9
const FALL := 1.4

var ground := preload("res://plaza_paving.gd").new()
var basilica := preload("res://basilica.gd").new()
var herald := preload("res://last_trumpet.gd").new()
var boss := preload("res://judgement.gd").new()
var legion := preload("res://plaza_legion.gd").new()
var arsenal := preload("res://plaza_arsenal.gd").new()
var vaults := preload("res://plaza_vaults.gd").new()
var might := preload("res://plaza_might.gd").new()
var nova := preload("res://plaza_nova.gd").new()
var _last_count := 0
var peal := 0
var plague
var plague_age := 0.0
var impact_pending := false
var fractures := 0
var surge := 0.0
var flood := 0.0

func _ready() -> void:
	add_child(ground)
	add_child(basilica)
	add_child(herald)
	add_child(boss)
	add_child(legion)
	add_child(nova)
	add_child(vaults)
	vaults.prepare(basilica.skyline)
	add_child(sound)
	sound.start_plaza()
	gear = preload("res://thurible.gd").new()
	_spawn(Vector3(1,0,-2))
	player.floor_snap_length = 0.4
	player.floor_constant_speed = true
	camera.far = 1400
	pitch = 0.22
	camera.rotation.x = pitch
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = preload("res://plaza_hud.gd").new()
	hud.game = self
	layer.add_child(hud)
	_set_state("play")
	gear.show()
	sound.play("brood")
	_trumpet(1)
	_scenery()

func _restart() -> void:
	_continue_to(load(scene_file_path).instantiate())

func _set_state(next: String) -> void:
	might.release()
	super(next)

func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if state != "play" or flood > 0:
		return
	might.input(self,event)
	if testing and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_I:
		immortal = not immortal

func _physics_process(delta: float) -> void:
	if state != "play":
		return
	might.move(self,delta)
	var foot := Vector2(player.position.x,player.position.z)
	if foot.length_squared() > RADIUS*RADIUS:
		foot = foot.limit_length(RADIUS)
		player.position = Vector3(foot.x,player.position.y,foot.y)
	hurt = maxf(0,hurt-delta)
	hit_time = maxf(0,hit_time-delta)
	elapsed += delta
	surge = maxf(0,surge-delta/1.6)
	message_time = maxf(0,message_time-delta)
	ground.advance(delta)
	basilica.skyline.advance(delta)
	nova.advance(delta)
	boss.advance_fight(self,delta)
	if flood == 0 and state == "play":
		might.advance(self,delta)
		vaults.advance(self)
		arsenal.advance(self,delta)
	if boss.health == 0:
		_collapse(delta)
	else:
		var before := plague_age
		plague_age += delta
		if plague:
			if plague_age >= PLAGUE_DURATION:
				_clear_plague()
			else:
				plague.advance(self,before,plague_age)
		elif plague_age >= 10.0-0.5*peal:
			_cast()
	click_slot = -1
	_scenery()
	hud.queue_redraw()
	if flood >= 1.0:
		_continue_to(load("res://ocean.tscn").instantiate())

func explode(point: Vector3, radius: float, power: int, color: Color) -> void:
	nova.pulse(point,radius,color)
	if legion.living:
		legion.blast(point,radius,power)
	if boss.health > 0 and boss.to_global(boss.BODY).distance_to(point) < radius+3.2*boss.size:
		boss.damage(self,power)
	var demolished := basilica.skyline.wreck(point,radius,ground)
	if absf(point.y-ground.height_at(point)) <= radius and point.length_squared() < 540*540:
		ground.strike(point,minf(18,radius*0.27))
	elif demolished:
		ground.burst(point,radius*0.52)

func _collapse(delta: float) -> void:
	if boss.fallen == 0:
		_clear_plague()
		sound.play("shatter" if peal == HORNS.size() else "crack")
		surge = 1.0
		legion.unleash(self)
		_last_count = legion.living
		arsenal.roll(peal)
	else:
		if legion.living:
			legion.advance(self,delta)
		var healed := _last_count/50 - legion.living/50
		if healed and state == "play":
			life = mini(100,life+healed*arsenal.rank[arsenal.VIGOR])
		_last_count = legion.living
	if fractures < 2*peal and boss.fallen >= fractures*0.09:
		var side := 1 if fractures%2 == 0 else -1
		var row := floori(fractures/2.0)+1
		var point := boss.position + Vector3(side*row*2,0,row*5).rotated(Vector3.UP,boss.rotation.y)
		point.y = 0
		ground.strike(point.limit_length(RADIUS),3.0+1.5*peal)
		fractures += 1
	if boss.fallen > FALL and not legion.living:
		if peal < HORNS.size():
			_trumpet(peal+1)
		else:
			if flood == 0:
				sound.play("deluge")
			flood = minf(1,flood+delta/4.0)

func _scenery() -> void:
	var eclipse := 0.0
	var shake := surge*peal*0.09
	if plague and peal == 4:
		eclipse = smoothstep(0,0.42,plague_age)*(1.0-smoothstep(2.1,PLAGUE_DURATION,plague_age))
	if plague and peal == 7:
		shake += smoothstep(0.2,1.55,plague_age)*(1.0-smoothstep(1.6,2.7,plague_age))
	camera.rotation.z = 0.032*shake*sin(57*elapsed)
	camera.v_offset = 0.13*shake*sin(86*elapsed)
	basilica.advance(elapsed,surge,flood,eclipse)
	herald.advance(elapsed,peal,0.0,surge,flood,boss.rush,boss.origin,boss.target)

func _trumpet(number: int) -> void:
	peal = number
	fractures = 0
	surge = 1.0
	sound.trumpet(peal)
	boss.awaken(self,HORNS[peal-1].monster)
	_cast()

func _clear_plague() -> void:
	if plague:
		plague.queue_free()
		plague = null

func _cast() -> void:
	_clear_plague()
	plague = HORNS[peal-1].plague.new()
	plague.position = Vector3(player.position.x,0,player.position.z)
	plague.rotation.y = boss.rotation.y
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
