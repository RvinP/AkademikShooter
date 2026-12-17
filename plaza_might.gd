extends RefCounted

const Arsenal = preload("res://plaza_arsenal.gd")
const ALTITUDE := 125.0

var flying := false
var diving := false
var beam_wait := 0.0
var slam_wait := 0.0
var _height := 0.0
var _beam := false
var _slam := false
var _dig := false
var _dig_held := false
var _dig_wait := 0.0
var _collision_wait := 0.0

func release() -> void:
	_beam = false
	_slam = false
	_dig = false
	_dig_held = false

func input(game, event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_RIGHT:
				_beam = true
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				game.arsenal.cycle(game,1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
	if not event is InputEventKey or event.echo:
		return
	var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
	if key == KEY_R:
		_dig_held = event.pressed
		_dig = _dig or _dig_held
	if not event.pressed:
		return
	match key:
		KEY_F:
			if not diving:
				flying = not flying
				game.player.velocity = Vector3.ZERO
				game.jump_buffer = 0
		KEY_E:
			_slam = true
		KEY_1, KEY_2, KEY_3:
			game.arsenal.choose(game,key-KEY_1)
		KEY_TAB:
			game.arsenal.cycle(game,1)

func move(game, delta: float) -> void:
	var body: CharacterBody3D = game.player
	if _slam and slam_wait == 0 and not diving:
		diving = true
		flying = false
		_height = body.position.y
	_slam = false
	if not flying and not diving:
		game._move(delta)
		return
	if diving:
		body.velocity = Vector3.DOWN*215
	else:
		var direction: Vector3 = game._direction()
		direction.y = int(game.jump_held)-int(Input.is_key_pressed(KEY_CTRL))
		body.velocity = direction.normalized()*(82.0 if Input.is_key_pressed(KEY_SHIFT) else 38.0)
		if game.evade_queued:
			game.evade_wait = game.EVADE_COOLDOWN
		if game.evade_wait > game.EVADE_COOLDOWN-game.EVADE_DURATION:
			body.velocity = game.evade_direction*150
	game.evade_wait = maxf(0,game.evade_wait-delta)
	game.evade_queued = false
	game.jump_buffer = 0
	body.move_and_slide()
	body.position.y = minf(body.position.y,ALTITUDE)

func advance(game, delta: float) -> void:
	var foot: Vector3 = game.player.position
	var city = game.basilica.skyline
	slam_wait = maxf(0,slam_wait-delta)
	beam_wait = maxf(0,beam_wait-delta)
	_dig_wait = maxf(0,_dig_wait-delta)
	_collision_wait = maxf(0,_collision_wait-delta)
	if _beam and beam_wait == 0:
		beam_wait = 2.3/(1+0.38*game.arsenal.rank[Arsenal.LIGHT])
		game.arsenal.lance(game)
	_beam = false
	if (_dig or _dig_held) and _dig_wait == 0 and game.ground.height_at(foot) > -99.99:
		_dig_wait = 0.48
		game.ground.dig(foot)
		game.sound.judgement(1)
		game.nova.pulse(Vector3(foot.x,game.ground.height_at(foot),foot.z),14,Color("ffa547"))
		city.wreck(Vector3(foot.x,0,foot.z),14,game.ground)
	_dig = false
	if diving and game.player.is_on_floor():
		diving = false
		slam_wait = 5.0
		var radius: float = 58+clampf(_height-foot.y,0,125)*0.63+game.arsenal.rank[Arsenal.QUAKE]*17
		game.explode(foot,radius,30,Color("ff9335"))
		for i in 10:
			var point := foot + Vector3.RIGHT.rotated(Vector3.UP,TAU*i/10)*radius*0.49
			game.ground.strike(point,9.0)
		game._clear_plague()
		game.plague_age = 0
		game.sound.judgement(7)
		game.surge = 1.0
	if _collision_wait == 0:
		_collision_wait = 0.09
		if city.wreck(foot,11 if flying else 4,game.ground):
			game.sound.play("crack")
			game.nova.pulse(foot,22,Color("ffbe75"))
