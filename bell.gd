extends "res://trench_beast.gd"

const REACH := 4.2

var pull := Vector3.ZERO
var locked_at: Vector3
var vertical := false

func _init() -> void:
	var funnel := CylinderMesh.new()
	funnel.cap_top = false
	funnel.cap_bottom = false
	funnel.rings = 32
	funnel.height = 1.0
	funnel.top_radius = 1.0
	funnel.bottom_radius = 1.0
	super(17, Vector3.ONE * 5.5, preload("res://bell_body.gd").new(), funnel, preload("res://bell_funnel.gdshader"), 1.4)
	_wave.extra_cull_margin = 140.0
	_current.set_shader_parameter("reach", REACH)

func _target(eye: Vector3) -> void:
	locked_at = eye
	vertical = _volley.returning
	hint = "Wir!"
	if vertical:
		hint = "Prąd poprzeczny! Zmień głębokość: Spacja lub Ctrl"

func _surge(eye: Vector3) -> void:
	var offset := locked_at - eye
	pull = Vector3(offset.x * 0.21, offset.y * 0.28, -4.0 - 8.0 * danger)
	_wave.position = aim
	_wave.scale.x = 1.0 + 17.0 * smoothstep(0.0, 0.5, danger) if vertical else 1.0
	_current.set_shader_parameter("target", _wave.to_local(locked_at))

func _caught(eye: Vector3) -> bool:
	pull = Vector3.ZERO
	if vertical:
		return absf(eye.y - locked_at.y) <= REACH
	return Vector2(eye.x - locked_at.x, eye.y - locked_at.y).length_squared() <= REACH * REACH
