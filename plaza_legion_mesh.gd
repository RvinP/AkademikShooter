extends "res://worm_tissue.gd"

const TAR := Color("160e1b")
const IRON := Color("4d3546")
const GORE := Color("83102b")
const IVORY := Color("ffdea0")
const BRASS := Color("b46625")
const EMBER := Color("ff5414")
const ICE := Color("36edff")

func _init() -> void:
	super()
	var grain: Texture2D = material.get_shader_parameter("grain")
	material.shader = preload("res://plaza_legion.gdshader")
	material.set_shader_parameter("grain", grain)

func build(flying: bool) -> ArrayMesh:
	var kind := float(flying)
	var fire := ICE if flying else EMBER
	_surface.set_uv(Vector2(0, kind))
	grow([Vector4(0,-0.73,-0.26,0.07), Vector4(0,-0.46,-0.19,0.36), Vector4(0,0.04,-0.09,0.45), Vector4(0,0.52,0,0.83), Vector4(0,0.79,-0.08,0.44), Vector4(0,0.86,0,0.04)], TAR, GORE, 0.68, 7)
	grow([Vector4(0,-0.29,0.21,0.01), Vector4(0,0.25,0.43,0.18), Vector4(0,0.54,0.53,0.04)], GORE, fire, 0.63, 5, 1.0)
	grow([Vector4(0,0.32,0.54,0.07), Vector4(0,0.56,0.57,0.22), Vector4(0,0.91,0.43,0.46), Vector4(0,1.21,0.29,0.36), Vector4(0,1.34,0.22,0.04)], BRASS, IVORY, 0.97, 8)
	for s: int in [-1, 1]:
		grow([Vector4(0,0.76,0.85,0.03), Vector4(s*0.19,0.85,0.81,0.151), Vector4(s*0.41,1.04,0.55,0.02)], TAR, TAR, 0.84, 5)
		grow([Vector4(s*0.017,0.82,0.91,0.032),Vector4(s*0.17,0.98,0.82,0.082),Vector4(s*0.46,1.18,0.49,0.003)], BRASS, IVORY, 0.69, 5)
		_surface.set_uv(Vector2(-1, kind))
		grow([Vector4(s*0.064,0.78,0.966,0.013),Vector4(s*0.17,0.847,0.997,0.063),Vector4(s*0.32,0.951,0.865,0.006)], fire, IVORY, 0.7, 6, 1.0)
		_surface.set_uv(Vector2(0, kind))
		grow([Vector4(s*0.41,0.81,0.46,0.055),Vector4(s*0.25,0.66,0.76,0.107),Vector4(s*0.15,0.49,0.86,0.046)], IRON, IVORY, 0.68, 5)
		grow([Vector4(s*0.14,0.59,0.84,0.077), Vector4(s*0.13,0.33,0.96,0.003)], BRASS, IVORY, 1.0, 5)
		grow([Vector4(s*0.056,0.56,0.84,0.051), Vector4(s*0.05,0.45,0.91,0.003)], IVORY, BRASS, 0.89, 4)
		var curl := 0.55 if flying else 1.0
		grow([Vector4(s*0.23,1.11,0.33,0.2), Vector4(s*0.72*curl,1.36,0.01,0.16), Vector4(s*0.93*curl,1.67,-0.21,0.09), Vector4(s*0.72*curl,2.4-0.44*curl,0.04,0.002)], IRON, IVORY, 0.78, 5)
		grow([Vector4(s*0.32,0.29,-0.06,0.24), Vector4(s*0.77,0.58,0.01,0.36), Vector4(s*1.32,1.05,-0.39,0.002)], TAR, BRASS, 0.83, 5)
		for j in 3:
			var y := 0.41 - 0.22*j
			grow([Vector4(s*(0.78-0.13*j),y+0.12,0,0.11), Vector4(s*0.4,y,0.4-0.08*j,0.083), Vector4(s*0.06,y-0.23,0.46-0.1*j,0.01)], IRON, IVORY, 0.74, 4)
	for s: int in [-1, 1]:
		_surface.set_uv(Vector2(1, kind))
		grow([Vector4(s*0.19,-0.36,-0.11,0.22), Vector4(s*0.46,-0.74,0.19,0.18), Vector4(s*0.49,-1.17,-0.29,0.10), Vector4(s*0.49,-1.31,0.03,0.145), Vector4(s*0.49,-1.39,0.38,0.01)], GORE, TAR, 0.85, 5)
		_surface.set_uv(Vector2(2, kind))
		grow([Vector4(s*0.61,0.56,0,0.285), Vector4(s*1.03,0.12,-0.21,0.165), Vector4(s*1.15,-0.18,0.24,0.242), Vector4(s*1.02,-0.33,0.62,0.132)], TAR, GORE, 0.96, 5)
		for j in 2:
			var x := s*(0.93+0.21*j)
			grow([Vector4(x,-0.27,0.53,0.112), Vector4(x,-0.36,1.07,0.084), Vector4(x*0.86,0.01+0.2*j,1.41,0.003)], BRASS, IVORY, 0.75, 4)
		if flying:
			_wing(s)
	return finish()

func _wing(s: int) -> void:
	_surface.set_uv(Vector2(3, 1))
	grow([Vector4(s*0.41,0.52,-0.21,0.145), Vector4(s*1.44,1.47,-0.62,0.115), Vector4(s*2.52,1.52,-0.81,0.072), Vector4(s*3.47,1.02,-1.21,0.005)], TAR, IVORY, 0.84, 4)
	var hub := Vector3(s*1.44,1.47,-0.62)
	var hem := [Vector3(0.39,0.52,-0.21), Vector3(0.7,-0.47,-1.1), Vector3(1.19,0.19,-0.94), Vector3(1.61,-0.54,-1.43), Vector3(2.07,0.47,-1.18), Vector3(2.61,-0.12,-1.59), Vector3(2.93,0.84,-1.14), Vector3(3.47,1.02,-1.21), Vector3(2.52,1.52,-0.81)]
	_surface.set_color(Color(TAR, 0.0))
	_surface.add_vertex(hub)
	for i in hem.size():
		var point: Vector3 = hem[i]
		point.x *= s
		_surface.set_color(Color("31659838") if i % 2 else Color("46204400"))
		_surface.add_vertex(point)
		if i > 0:
			_surface.add_index(_index)
			_surface.add_index(_index + i)
			_surface.add_index(_index + i + 1)
	_index += hem.size() + 1
