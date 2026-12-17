@abstract
extends Node3D

signal struck(amount: int)
signal warning

const Tissue = preload("res://worm_tissue.gd")
const START := Vector3(0, 10, 24)
const REACH := 4.3

var maximum := 11
var health := maximum
var hint: String
var aim: Vector3
var vulnerable := false
var danger := 0.0
var locked_at: Vector3
var axis: int

var _axis: int
var _windup: float
var _rest: float
var _exposed: String
var _closed: String
var _head := Node3D.new()
var _heart := MeshInstance3D.new()
var _pulse := ShaderMaterial.new()
var _fin := ShaderMaterial.new()
var _blade := MeshInstance3D.new()
var _age := 0.0
var _volley := preload("res://trench_beast.gd").Volley.new()
var _recoil := 0.0
var _fall := 0.0
var _death_pose: Transform3D

@abstract func _grow() -> void
@abstract func _swim(charge: float, gape: float) -> Vector3

func _ready() -> void:
	add_child(_head)
	_fin.shader = preload("res://raker_fin.gdshader")
	_fin.set_shader_parameter("patina", preload("res://siege_patina.png"))
	_grow()
	axis = _axis
	_volley.elapsed = -1.25
	_fin.set_shader_parameter("wing", _axis == Vector3.AXIS_Y)
	_pulse.shader = preload("res://raker_heart.gdshader")
	_pulse.set_shader_parameter("patina", preload("res://siege_patina.png"))
	var sac := SphereMesh.new()
	sac.radius = 1.0
	sac.height = 2.0
	_heart.mesh = sac
	_heart.material_override = _pulse
	_head.add_child(_heart)
	_edge()
	advance(0.0, START)

func advance(delta: float, eye: Vector3) -> void:
	_age += delta
	_recoil = maxf(0.0, _recoil - delta * 1.65)
	_fin.set_shader_parameter("age", _age)
	if health == 0:
		_fall += delta
		var sink := smoothstep(0.0, 2.4, _fall)
		_fin.set_shader_parameter("sink", sink)
		_head.transform = _death_pose.rotated_local(Vector3.BACK, sink * (1.45 if _axis == Vector3.AXIS_X else -0.62))
		_head.position += Vector3(0, -117, -36) * sink
		return
	if _volley.returning:
		danger = _volley.advance(delta, 0.42, 1.05)
	else:
		danger = _volley.advance(delta, _rest, _windup)
	if _volley.starting:
		axis = _axis
		if _volley.returning:
			axis = Vector3.AXIS_Y if _axis == Vector3.AXIS_X else Vector3.AXIS_X
		locked_at = eye
		_blade.rotation.z = PI * 0.5 if axis == Vector3.AXIS_X else 0.0
	if _volley.impact and absf(eye[axis] - locked_at[axis]) <= REACH:
		struck.emit(34)
	var charge := smoothstep(0.0, 0.46, danger)
	if _age > _rest and _volley.elapsed < 0.42:
		charge = 1.0 - smoothstep(0.0, 0.42, _volley.elapsed)
	var gape := 0.0
	if not _volley.returning:
		gape = smoothstep(0.26, 0.68, _volley.elapsed) * (1.0 - smoothstep(0.0, 0.22, danger))
		gape *= 1.0 - smoothstep(0.0, 0.48, _recoil)
	var center := _swim(charge, gape)
	center[axis] = lerpf(center[axis], locked_at[axis], charge)
	_head.look_at_from_position(center, eye, Vector3.UP, true)
	aim = _heart.global_position
	vulnerable = gape > 0.85 and danger == 0.0
	_heart.visible = vulnerable
	if vulnerable:
		_pulse.set_shader_parameter("age", _age)
	_fin.set_shader_parameter("strain", maxf(_recoil, charge))
	hint = _exposed if vulnerable else _closed
	if danger > 0.0:
		hint = "Pionowe cięcie!" if axis == Vector3.AXIS_X else "Poziome cięcie!   Spacja w górę lub Ctrl w dół"
	elif _volley.returning:
		hint = "Uwaga, tnie na krzyż!"
	_cut(eye.z)
	if _volley.starting:
		warning.emit()

func shoot(origin: Vector3, direction: Vector3, lethal := false) -> bool:
	if not vulnerable:
		return false
	var local := _heart.global_transform.affine_inverse()
	var ray := (local.basis * direction).normalized()
	var offset := local * origin
	if offset.dot(ray) >= 0.0 or offset.cross(ray).length_squared() > 1.0:
		return false
	health = 0 if lethal else health - 1
	_recoil = 1.0
	vulnerable = false
	_heart.hide()
	hint = _closed
	if health == 0:
		_death_pose = _head.transform
		hint = ""
		_blade.hide()
	return true

func _cut(depth: float) -> void:
	_blade.visible = danger > 0.0 or (_age > _rest and _volley.elapsed < 0.27)
	if not _blade.visible:
		return
	var stretch := smoothstep(0.0, 0.52, danger)
	var z := lerpf(aim.z + 7, depth - 4.0, 0.2 * stretch + 0.8 * smoothstep(0.66, 1.0, danger))
	if danger == 0.0:
		stretch = 1.0
		z = depth - 4.0 + _volley.elapsed * 117.0
	var center := aim
	center[axis] = locked_at[axis]
	center.z = z
	_blade.position = center
	_blade.scale = Vector3(0.16 + 0.84 * stretch, 0.1 + 0.9 * stretch, 1.0)

func _edge() -> void:
	var vertical := _axis == Vector3.AXIS_X
	var tissue := Tissue.new()
	var spine: Array[Vector4] = []
	var bone := Color("ffeab2")
	var blood := Color("e53f24")
	var turn := Basis(Vector3.UP, PI * 0.5)
	for i in range(-24, 25):
		var x := 3.0 * i
		var breadth := 1.0 - smoothstep(53.0, 73.0, absf(x))
		var ridge := float(i % 2 == 0) if vertical else 0.0
		spine.append(Vector4(2, 0, x, breadth * (6.2 + 0.6 * ridge)))
		for side in [-1, 1]:
			var y: float = side * breadth
			tissue.grow([Vector4(x, y, -6, breadth * 1.7), Vector4(x, y * 3, 0, breadth * 1.2),
				Vector4(x + (1.0 if vertical else 3.5), y * 3.7, 4 + ridge * 3, 0.02)], blood, bone, 0.7, 8, 0.95)
	tissue.grow(spine, blood, blood, 0.63, 24, 0.52, turn)
	_blade.mesh = tissue.finish()
	add_child(_blade)
