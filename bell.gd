extends "res://trench_beast.gd"

const REACH := 4.2

var pull := Vector3.ZERO
var _lock: Vector3

func _init() -> void:
	var funnel := CylinderMesh.new()
	funnel.cap_top = false
	funnel.cap_bottom = false
	funnel.rings = 32
	funnel.height = 1.0
	funnel.top_radius = 1.0
	funnel.bottom_radius = 1.0
	super(17, Vector3.ONE * 5.5, preload("res://bell_body.gd").new(), funnel, preload("res://bell_funnel.gdshader"))
	_wave.extra_cull_margin = 140.0
	_current.set_shader_parameter("reach", REACH)

func _target(eye: Vector3) -> void:
	_lock = eye
	hint = "Wir! Płyń w bok (A / D)"

func _surge(eye: Vector3) -> void:
	var offset := _lock - eye
	pull = Vector3(offset.x * 0.21, offset.y * 0.21, -4.0 - 8.0 * danger)
	_wave.position = aim
	_current.set_shader_parameter("target", _lock - aim)

func _caught(eye: Vector3) -> bool:
	pull = Vector3.ZERO
	return Vector2(eye.x - _lock.x, eye.y - _lock.y).length_squared() <= REACH * REACH
