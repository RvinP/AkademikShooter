extends Node3D

signal struck(amount: int)
signal warning

const Colossus = preload("res://vault_colossus.gd")
const Maw = preload("res://abyss_maw.gd")
const START := Vector3(0, 10, 24)
const SEABED := Vector3(0, -20, -29)
const REACH := 4.8
const LAST_HUNT := 7

var phase := 0
var maximum := 8
var health := maximum
var aim := START + SEABED
var hint := "Strzel w źrenicę"
var vulnerable := true
var danger := 0.0
var dodge := Vector3.ZERO
var locked_at: Vector3

var _floor := Colossus.new()
var _maw := Maw.new()
var _age := 0.0
var _beat := 0.0
var _since := 0.0
var _recoil := 0.0
var _attacks := 0
var _follow := false
var _lane := Vector3.ZERO
var _fallen: Transform3D
var _bearing: Vector3

func _ready() -> void:
	add_child(_floor)
	_maw.hide()
	add_child(_maw)
	advance(0.0, START)

func shoot(origin: Vector3, direction: Vector3, lethal := false) -> bool:
	if not vulnerable:
		return false
	if phase == 3:
		var offset := aim - origin
		if offset.dot(direction) <= 0.0 or offset.cross(direction).length_squared() > Maw.RADIUS * Maw.RADIUS:
			return false
	elif not _floor.hits_pupil(origin, direction):
		return false
	vulnerable = false
	_recoil = 1.0
	hint = ""
	if lethal or health == 1:
		_age = 0.0
		if phase == 3:
			health = 0
			_fallen = _maw.transform
		else:
			phase = 2
			_fallen = _floor.transform
			_bearing = origin.direction_to(aim)
			maximum = LAST_HUNT
			health = maximum
	else:
		health -= 1
		if phase == 0:
			phase = 1
			_age = 0.0
			_beat = -4.85
	return true

func advance(delta: float, eye: Vector3) -> void:
	_age += delta
	_recoil = maxf(0.0, _recoil - delta * 1.8)
	if health == 0 or phase == 2:
		_sink(eye)
		return
	if phase == 0:
		aim = _resting_position(eye)
		_floor.look_at_from_position(aim, eye, Vector3.UP, true)
		_floor.pose(_age, 1.0, 0.0, 0.0, 0.0)
		_floor.rake(Vector3.ZERO, false, 0.0, 0.0)
		return
	_beat += delta
	_since += delta
	var windup := 1.26 if _follow else (1.36 if phase == 3 else 1.5)
	var starting := _beat >= 0.0 and danger == 0.0
	if starting:
		_lock(eye)
	if _beat >= windup:
		_impact(eye)
	danger = maxf(0.001, _beat / windup) if _beat >= 0.0 else 0.0
	var wind := smoothstep(0.0, 0.52, danger)
	var snap := smoothstep(0.63, 1.0, danger)
	if _attacks > 0 and _since < 0.42:
		wind = 1.0 - smoothstep(0.08, 0.42, _since)
		snap = 1.0 - smoothstep(0.0, 0.4, _since)
	var open := 0.0
	if not _follow and (phase == 1 or _attacks > 0):
		open = smoothstep(0.27, 0.62, _since) * smoothstep(0.0, 0.31, -_beat)
		open *= 1.0 - smoothstep(0.0, 0.54, _recoil)
	if phase == 1:
		_breach(eye, wind, snap, open)
	else:
		_hunt(eye, wind, snap, open)
	if starting:
		warning.emit()

func _lock(eye: Vector3) -> void:
	locked_at = eye
	var across := _attacks % 2 == 1
	if across:
		dodge = Vector3.RIGHT if eye.x <= 0.0 else Vector3.LEFT
	else:
		dodge = Vector3.UP if eye.y < 3.5 else Vector3.DOWN
	_lane = dodge
	var action := "Kleszcze!" if phase == 1 else "Szczęki!"
	if _follow:
		action = "Drugi cios!"
	if across:
		hint = action + ("   Unik w prawo" if dodge.x > 0 else "   Unik w lewo")
	else:
		hint = action + ("   Spacja • płyń w górę" if dodge.y > 0 else "   Ctrl • nurkuj")

func _impact(eye: Vector3) -> void:
	var distance := (eye - locked_at).dot(dodge)
	var caught := absf(distance) <= REACH if phase == 1 else distance <= REACH
	dodge = Vector3.ZERO
	_follow = not _follow and (_attacks % 3 == 1 or health <= 3 or (phase == 3 and _attacks == 0))
	_attacks += 1
	_since = 0.0
	_beat = -0.42 if _follow else (-2.24 if phase == 3 else -2.59)
	if caught:
		struck.emit(39 if phase == 3 else 34)

func _breach(eye: Vector3, wind: float, snap: float, open: float) -> void:
	var rise := smoothstep(0.0, 2.65, _age)
	var t := _age
	var course := Vector3(29 * sin(1.05 * t), 4 - 20 * cos(1.37 * t), eye.z - 96 - 24 * sin(t * 1.63))
	course.z += 13 * wind - 9 * _recoil
	aim = _resting_position(eye).lerp(course, rise)
	_floor.look_at_from_position(aim, eye, Vector3.UP, true)
	_floor.rotate_object_local(Vector3.BACK, rise * (0.25 * sin(t) + 0.17 * snap))
	var aperture := open * smoothstep(1.98, 2.56, _age)
	_floor.pose(t, aperture, _recoil, wind, 0.0)
	_floor.rake(Vector3(locked_at.x, locked_at.y, eye.z), _lane.x != 0, wind, snap)
	vulnerable = aperture >= 0.78
	if danger == 0.0:
		hint = "Strzel w źrenicę" if vulnerable else "Śledź oko kolosa"
		if _age < 2.0:
			hint = "Dno się podnosi!"
		elif _follow:
			hint = "Uwaga, wraca!"

func _resting_position(eye: Vector3) -> Vector3:
	var point := START + SEABED
	point.z = minf(point.z, eye.z + SEABED.z)
	return point

func _hunt(eye: Vector3, wind: float, snap: float, open: float) -> void:
	var t := _age
	var reveal := smoothstep(0.0, 3.45, t)
	var feint := 0.0
	if not _follow and _beat < 0.0:
		feint = smoothstep(-1.06, -0.64, _beat) * (1.0 - smoothstep(-0.64, 0.0, _beat))
	var stalk := Vector3(26 * sin(1.38 * t), 3 + 15 * cos(t * 1.86), eye.z - 76 + 9 * sin(t) + 12 * feint - 7 * _recoil)
	var center := (eye + _bearing * 157).lerp(stalk, reveal)
	var bite := Vector3(locked_at.x, locked_at.y, eye.z) - _lane * 7.0
	center = center.lerp(bite + Vector3.FORWARD * (72 - 30 * snap), wind)
	_maw.look_at_from_position(center, eye.lerp(bite, wind), Vector3.UP, true)
	var twist := _lane.x * PI * 0.5
	_maw.rotate_object_local(Vector3.BACK, lerpf(0.21 * sin(t * 1.97), twist, wind))
	var gape := maxf(open, 0.14 + 0.24 * reveal + 0.12 * feint)
	if danger > 0.0:
		gape = lerpf(gape, 1.0, wind) * (1.0 - smoothstep(0.76, 1.0, snap))
	elif _attacks > 0:
		gape *= smoothstep(0.08, 0.41, _since)
	_maw.pose(t, gape, maxf(wind, _recoil), 0.0)
	aim = _maw.target.global_position
	vulnerable = open >= 0.78
	if danger == 0.0:
		hint = "Strzel w twarz w paszczy" if vulnerable else "Czekaj, aż otworzy paszczę"
		if _attacks == 0:
			hint = "Oświetl mrok przed sobą"
		elif _follow:
			hint = "Uwaga, wraca!"

func _sink(eye: Vector3) -> void:
	var sink := smoothstep(0.0, 2.4, _age)
	var corpse: Node3D = _maw if health == 0 else _floor
	corpse.transform = _fallen.rotated_local(Vector3.BACK, -0.85 * sink)
	corpse.position += Vector3(18, -184, -42) * sink
	if health == 0:
		_maw.pose(_age, 1.0 - sink, _recoil, sink)
		return
	aim = eye + _bearing * 157
	if _age < 2.4:
		_floor.pose(_age, 1.0 - smoothstep(0.0, 0.68, _age), _recoil, 0.0, sink)
		_floor.rake(Vector3.ZERO, false, 0.0, 0.0)
		return
	_floor.hide()
	if _age >= 4.2:
		phase = 3
		_age = 0.0
		_attacks = 0
		_follow = false
		_lane = Vector3.ZERO
		_beat = -3.86
		_maw.show()
		_hunt(eye, 0.0, 0.0, 0.0)
