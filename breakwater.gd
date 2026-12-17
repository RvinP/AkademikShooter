extends Node3D

signal struck(amount: int)
signal warning

const Abyss = preload("res://abyss.gd")
const Surge = preload("res://surge.gd")
const HUNT := "Zgaś świecące oczy"
const REST := 2.1
const FEINT := 0.62
const RADIUS := 5.0

var maximum: int = 2 * Abyss.EYES.size()
var health: int = maximum
var hint := HUNT
var aim: Vector3
var vulnerable := true
var danger := 0.0

var _sea := Surge.new()
var _monster := Abyss.new()
var _lash := MeshInstance3D.new()
var _blocker: TriangleMesh
var _bearing: Basis
var _mark: Vector3
var _age := 0.0
var _volley := preload("res://trench_beast.gd").Volley.new()
var _feint := 0.0
var _side := 1
var _splash := 0.0
var _recoil := 0.0
var _collapse := 0.0

func _ready() -> void:
	add_child(_sea)
	add_child(_monster)
	_lash.mesh = _monster.lash()
	_blocker = _lash.mesh.generate_triangle_mesh()
	add_child(_lash)
	advance(0.0, Vector3(0, 26.1, 24))

func height_at(point: Vector3) -> float:
	return _sea.height_at(point, _age)

func advance(delta: float, eye: Vector3) -> void:
	_age += delta
	_recoil = maxf(0.0, _recoil - delta * 3.8)
	_splash = maxf(0.0, _splash - delta * 1.6)
	if health > 0:
		_attack(delta, eye)
	else:
		_collapse += delta
	_monster.pose(_age, eye, danger, _recoil, smoothstep(0.0, 2.3, _collapse))
	_sea.pose(_age, _monster.position, danger, _splash)
	_swing()
	aim = _monster.eyes[0].global_position if health > 0 else _monster.global_position
	if health > 0 and _volley.starting:
		warning.emit()

func _attack(delta: float, eye: Vector3) -> void:
	if _volley.returning:
		danger = _volley.advance(delta, 0.66, 1.0)
	else:
		danger = _volley.advance(delta, REST, 1.15)
	if _volley.starting:
		_feint = 0.0
		_raise_lash(eye)
		_sea.mark(_mark, RADIUS)
		hint = "Druga macka! Znów odpłyń!" if _volley.returning else "Macka! Zrób unik!"
	elif _volley.impact:
		_splash = 1.0
		hint = "Nadciąga druga macka!" if _volley.returning else HUNT
		if Vector2(eye.x - _mark.x, eye.z - _mark.z).length_squared() <= RADIUS * RADIUS:
			struck.emit(34)
	elif not _volley.returning and danger == 0.0 and _volley.elapsed > REST - FEINT:
		if _feint == 0.0:
			_raise_lash(eye)
			hint = "Zwód! Czekaj na sygnał"
		_feint = (_volley.elapsed - REST + FEINT) / FEINT
	var exposed := not _volley.returning and danger < 0.32
	if exposed != vulnerable:
		vulnerable = exposed
		for pupil in _monster.eyes:
			pupil.visible = exposed

func _raise_lash(eye: Vector3) -> void:
	_side = -_side
	_mark = Vector3(eye.x, Surge.LEVEL, eye.z)
	var toward := Vector3(_monster.position.x - eye.x, 0, _monster.position.z - eye.z).normalized()
	_lash.position = _mark + toward.rotated(Vector3.UP, _side * 0.58) * 17.0
	_bearing = Basis.looking_at(_lash.position.direction_to(_mark))

func _swing() -> void:
	_lash.visible = danger > 0.0 or _splash > 0.0 or _feint > 0.0
	if not _lash.visible:
		return
	var angle := -1.05 * smoothstep(0.0, 0.7, 1.0 - _splash)
	if _feint > 0.0:
		angle += 1.92 * sin(PI * _feint)
	elif danger > 0.0:
		angle = lerpf(-1.05, 1.12, smoothstep(0.0, 0.59, danger))
		angle *= 1.0 - smoothstep(0.81, 1.0, danger)
	_lash.basis = _bearing * Basis(Vector3.RIGHT, angle)

func shoot(origin: Vector3, direction: Vector3, lethal := false) -> bool:
	if not vulnerable or not direction.is_normalized():
		return false
	if _lash.visible:
		var local := _lash.global_transform.affine_inverse()
		if not _blocker.intersect_ray(local * origin, local.basis * direction).is_empty():
			return false
	if not _monster.pierce(origin, direction, lethal):
		return false
	_recoil = 1.0
	health = _monster.eyes.size()
	vulnerable = health > 0
	if vulnerable:
		aim = _monster.eyes[0].global_position
	else:
		danger = 0.0
		_feint = 0.0
		hint = "Bestia tonie"
		aim = _monster.global_position
	return true
