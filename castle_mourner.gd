extends Node3D

const SCULPTURE := preload("res://castle_mourner.glb")

var _model := SCULPTURE.instantiate() as Node3D
var _mask: Node3D = _model.get_node("Visage")
var _left: Node3D = _model.get_node("Sinister")
var _right: Node3D = _model.get_node("Dexter")
var _finish := ShaderMaterial.new()

func _init() -> void:
	add_child(_model)
	_finish.shader = preload("res://castle_mourner.gdshader")
	_finish.set_shader_parameter("grain", preload("res://siege_patina.png"))
	for part: MeshInstance3D in _model.get_children():
		part.material_override = _finish
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func pose(time: float, viewer: Vector3) -> void:
	var gaze := (to_local(viewer) - _mask.position).normalized()
	var sigh := sin(time * 0.63 + 0.32 * sin(time * 1.17))
	var tilt := sin(time * 0.37)
	_mask.rotation = Vector3(
		clampf(-0.57 * gaze.y, -0.21, 0.34) + 0.036 * sigh,
		clampf(gaze.x * 0.72, -0.34, 0.34) + 0.032 * tilt,
		0.077 * tilt - 0.034 * gaze.x
	)
	var parting := 0.046 * (1.0 - sigh)
	var reach := 0.045 * sin(time * 0.63 - 0.94)
	_left.rotation = Vector3(reach, 0.041 * tilt, -parting)
	_right.rotation = Vector3(reach + 0.02 * tilt, -0.041 * tilt, parting)
	_finish.set_shader_parameter("phase", time)
