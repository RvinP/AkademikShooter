@abstract
extends Node3D

var flesh := preload("res://worm_tissue.gd").new()
var skin := flesh.material

@abstract func pose(age: float, charge: float, recoil: float) -> void

func _init() -> void:
	var grain = skin.get_shader_parameter("grain")
	skin.shader = preload("res://trench_skin.gdshader")
	skin.set_shader_parameter("grain", grain)

func _part() -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = flesh.finish()
	part.extra_cull_margin = 12.0
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part
