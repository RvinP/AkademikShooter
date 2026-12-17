extends "res://trench_beast.gd"

const GAP_RADIUS := 3.25
const SHIFT := 10.0

var gap_x := 0.0
var _side := -1

func _init() -> void:
	var front := QuadMesh.new()
	front.size = Vector2(240, 160)
	super(19, Vector3(4.8, 8.6, 4.8), preload("res://corona_body.gd").new(), front, preload("res://corona_pressure.gdshader"), 1.6)
	_current.set_shader_parameter("gap_radius", GAP_RADIUS)

func _target(eye: Vector3) -> void:
	var shift := 8.0 if _volley.returning else SHIFT
	if _volley.returning or health > maximum / 2.0:
		_side = -_side
	if absf(eye.x + _side * shift) > 32.0 - GAP_RADIUS:
		_side = -_side
	gap_x = snappedf(eye.x + _side * shift, 0.25)
	hint = "Druga fala! Wpłyń w nową szczelinę" if _volley.returning else "Fala! Wpłyń w szczelinę"

func _surge(eye: Vector3) -> void:
	_wave.position = Vector3(gap_x, 0, lerpf(aim.z, eye.z, danger))

func _caught(eye: Vector3) -> bool:
	return absf(eye.x - gap_x) > GAP_RADIUS
