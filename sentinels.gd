extends Node3D

signal damage(amount: int)
signal attack(cue: String)

const Routes = preload("res://swarm_routes.gd")
const Form = preload("res://sentinel_form.gd")
const Field = preload("res://sentinel_field.gd")
const RAM := 4
const BELL := 5
const WEAVER := 6
const KINDS := {
	RAM: {title = "Taran rodu Kości", hint = "Zejdź z toru szarży", cue = "stomp", reach = 14.0, speed = 6.8, warning = 1.05, radius = 0.78},
	BELL: {title = "Wieszcz Popiołu", hint = "Przeskocz falę dzwonu", cue = "toll", reach = 12.0, speed = 7.0, warning = 0.95, radius = 0.74},
	WEAVER: {title = "Tkaczka podziemi", hint = "Stań między nićmi", cue = "snare", reach = 14.0, speed = 7.6, warning = 1.15, radius = 0.68}
}
const RUSH := 18.0
const RING := 17.0
const THREAD := 6.5
const FLOOR := Vector3.UP * 0.18

enum { CHASE, WINDUP, STRIKE, STAGGER }

var radius: float
var title: String
var hint: String
var _wave: int
var _kind: Dictionary
var _routes: Routes
var _form := Form.new()
var _field := Field.new()
var _phase := CHASE
var _time := 0.0
var _ready_in := 0.42
var _aim := Vector3.BACK
var _source: Vector3
var _center: Vector3
var _ends := PackedVector3Array()
var _spent := false
var _web_delay := 0.0

func setup(wave: int, spawn: Vector3, routes) -> void:
	_wave = wave
	_kind = KINDS[wave]
	title = _kind.title
	name = title
	hint = _kind.hint
	radius = _kind.radius
	_routes = routes
	position = spawn
	add_child(_form)
	_form.setup(wave)
	add_child(_field)
	_field.setup(wave, _form.tint)

func target() -> Vector3:
	return _form.eye.global_position

func flash() -> void:
	_form.flash()

func advance(delta: float, player: Vector3) -> void:
	var foot := Vector3(player.x, 0, player.z)
	var before := position
	_time += delta
	match _phase:
		CHASE:
			_pursue(delta, player, foot)
			if _time >= _ready_in and position.distance_to(foot) <= _kind.reach and _clear(position, foot):
				_lock(foot)
		WINDUP:
			if _time >= _kind.warning:
				_phase = STRIKE
				_time = 0.0
				_spent = false
				attack.emit(_kind.cue)
		STRIKE:
			match _wave:
				RAM: _rush(delta, foot)
				BELL: _toll(foot, player.y)
				WEAVER:
					_pursue(delta, player, foot)
					_snare(delta, foot)
		STAGGER:
			if _time >= 1.7:
				_recover(0.35)
	var wind := _time / float(_kind.warning) if _phase == WINDUP else 0.0
	var release := maxf(0.0, 1.0 - _time * 2.0) if _phase == STRIKE else 0.0
	_form.pose(delta, before != position, wind, release, _phase == STAGGER)
	if _phase == WINDUP or _phase == STRIKE:
		_field.pose(wind, _phase == STRIKE, _time)

func _clear(a: Vector3, b: Vector3) -> bool:
	return _routes.clear(a + FLOOR, b + FLOOR)

func _pursue(delta: float, player: Vector3, foot: Vector3) -> void:
	_routes.chase(player)
	var direction := position.direction_to(_routes.towards(position, foot))
	if position.distance_squared_to(foot) < 2.25 and _clear(position, foot):
		direction = position.direction_to(foot)
	else:
		position = _routes.slide(position, direction * float(_kind.speed) * delta)
	if not direction.is_zero_approx():
		_form.rotation.y = rotate_toward(_form.rotation.y, atan2(direction.x, direction.z), 10.0 * delta)

func _lock(foot: Vector3) -> void:
	_phase = WINDUP
	_time = 0.0
	_source = position
	_aim = position.direction_to(foot) if position != foot else _form.basis.z
	_form.rotation.y = atan2(_aim.x, _aim.z)
	_field.global_position = position
	_field.show()
	match _wave:
		RAM:
			var end := _routes.landing(position, position + _aim * RUSH)
			_field.lane(0, end - position)
		BELL:
			_field.clip_ring(_routes, RING)
		WEAVER:
			_center = foot
			_field.global_position = foot
			_web_delay = 0.0
			_ends.resize(4)
			for i in 4:
				var axis := _aim.rotated(Vector3.UP, PI / 4.0 + i * PI / 2.0)
				_ends[i] = _routes.landing(foot, foot + axis * THREAD)
				_field.lane(i, _ends[i] - foot)

func _recover(delay: float) -> void:
	_field.hide()
	_phase = CHASE
	_time = 0.0
	_ready_in = delay

func _rush(delta: float, foot: Vector3) -> void:
	var distance := minf(21.0 * delta, RUSH - position.distance_to(_source))
	while distance > 0.0001:
		var step := minf(distance, Routes.CELL * 0.5)
		var motion := _aim * step
		var start := position
		position = _routes.slide(start, motion)
		if not _spent and position.distance_to(foot) <= Field.RAM_WIDTH and _clear(position, foot):
			_spent = true
			damage.emit(26)
		if not position.is_equal_approx(start + motion):
			position = _routes.slide(position, -_aim * Routes.CELL * 0.5)
			_field.hide()
			_phase = STAGGER
			_time = 0.0
			return
		distance -= step
	if _time >= RUSH / 21.0:
		_recover(0.85)

func _toll(foot: Vector3, height: float) -> void:
	var gap := position.distance_to(foot)
	var front := _time * Field.WAVE_SPEED
	if not _spent and gap <= front + 0.22 and gap <= RING:
		_spent = true
		if height < 0.4 and _clear(position, foot):
			damage.emit(21)
	if front >= RING:
		_recover(0.82)

func _snare(delta: float, foot: Vector3) -> void:
	_web_delay -= delta
	if _web_delay <= 0 and _clear(_source, foot):
		for end in _ends:
			var closest := Geometry3D.get_closest_point_to_segment(foot, _center, end)
			if closest.distance_to(foot) <= Field.WEB_WIDTH and _clear(_center, foot):
				damage.emit(16)
				_web_delay = 0.9
				break
	if _time >= 2.45:
		_recover(0.58)
