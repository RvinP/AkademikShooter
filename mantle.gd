extends "res://raker.gd"

const HIDE := Color("1c4552")
const GILL := Color("43787b")
const PEARL := Color("84ede1")

var _crown := Node3D.new()
var _chin := Node3D.new()
var _barbels := Node3D.new()

func _grow() -> void:
	_axis = Vector3.AXIS_Y
	_rest = 3.15
	_windup = 1.65
	_dodge = "Poziome cięcie!   Spacja w górę lub Ctrl w dół"
	_exposed = "Traf w żar pod podniebieniem"
	_closed = "Poczekaj, aż rozchyli szczęki"
	_heart.scale = Vector3(8, 3.7, 2.8)
	_wings()
	var skull := Tissue.new()
	skull.grow([Vector4(0, 29, -85, 0.1), Vector4(0, 21, -64, 18), Vector4(0, 9, -38, 29),
		Vector4(0, 2, -18, 27), Vector4(0, 0, -9, 21), Vector4(0, 0, -4, 10),
		Vector4(0, 0, -5, 0.1)], HIDE, Color("0d1822"), 0.52, 48)
	var fringe := Tissue.new()
	for side: int in [-1, 1]:
		for i in 8:
			var x := side * (13.5 + 2.35 * i)
			var z := -5.0 - i * 1.4
			skull.grow([Vector4(x * 0.69, 17, z - 18, 2.3), Vector4(x, 6, z, 2.6),
				Vector4(x, -1, z + 4, 1.65), Vector4(x * 0.87, -7, z + 2, 1.2),
				Vector4(x * 0.79, -11, z - 6, 0.1)], HIDE, GILL, 0.8, 12, 0.47)
			skull.grow([Vector4(x, 5, z, 1.1), Vector4(x, 5, z + 2.8, 1.5 - i * 0.12),
				Vector4(x, 5, z + 4, 0.1)], GILL, PEARL, 0.7, 10, 0.95)
		for i in 13:
			var path: Array[Vector4] = []
			var length := 16 + 32 * pow(1.0 - i / 13.0, 2)
			for j in 17:
				var t := j / 16.0
				var x := 13 + 1.65 * i + t * (11.0 + 7.0 * sin(t * 5 + i * 0.23))
				var z := -8 - i * 0.87 + t * (18.0 + 5.0 * cos(t * 7.0 + i))
				path.append(Vector4(side * x, 2 - t * length, z, (1.01 - t) * (4.4 if i < 2 else 1.1)))
			fringe.grow(path, HIDE, PEARL, 0.6, 10, 0.51)
		_jaw(side)
	skull.attach(_head)
	_head.add_child(_barbels)
	fringe.attach(_barbels)

func _jaw(side: int) -> void:
	var lip := Tissue.new()
	var arch: Array[Vector4] = []
	for i in range(-16, 17):
		var y := (3.4 - i * i * 0.008) * side
		var z := 0.6 - i * i * 0.031
		arch.append(Vector4(-z, y, i, 5.2 - i * i * 0.016))
		if abs(i) < 13:
			lip.grow([Vector4(i, y, z + 1, 0.77), Vector4(i * 0.97, y * 0.57, z + 4, 0.45),
				Vector4(i * 0.93, side * (-0.3 + cos(i * PI) * 0.52), z + 4.7, 0.03)],
				Color("744451"), Color("edca9e"), 0.74, 8, 0.61)
	lip.grow(arch, HIDE, GILL, 0.63, 20, 0.16, Basis(Vector3.UP, PI * 0.5))
	var jaw := _crown if side > 0 else _chin
	_head.add_child(jaw)
	lip.attach(jaw)

func _wings() -> void:
	var sail := SurfaceTool.new()
	sail.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index := 0
	for side: int in [-1, 1]:
		for i in 145:
			var u := i / 144.0
			var chord := pow(1.01 - u, 0.65)
			for j in 33:
				var v := j / 32.0
				var ray := absf(sin(u * 67 + v * 2.8))
				var x := 8 + u * 103 + v * chord * 15
				var y := -9 + 31 * u + 16 * sin(PI * u) + (53 * v + 3 * ray) * chord
				var z := -8 - 35 * u * u - (65 * v + 3 * ray + 7 * ray * pow(v, 5)) * chord
				sail.set_uv(Vector2(u, v))
				var tone := HIDE.lerp(GILL, 0.7 * ray)
				tone.a = 0.21 * (1.0 - v) * (1.0 - ray) + 0.61 * exp(-v * 47)
				sail.set_color(tone)
				sail.add_vertex(Vector3(side * x, y, z))
				if i and j:
					sail.add_index(index - 34)
					sail.add_index(index - 33)
					sail.add_index(index - 1)
					sail.add_index(index - 1)
					sail.add_index(index - 33)
					sail.add_index(index)
				index += 1
	sail.generate_normals()
	var fins := MeshInstance3D.new()
	fins.mesh = sail.commit()
	fins.material_override = _fin
	fins.extra_cull_margin = 58.0
	_head.add_child(fins)

func _swim(charge: float, gape: float) -> Vector3:
	var approach := 1.0 - smoothstep(0.0, 1.94, _age)
	_crown.position.y = gape * 6.6
	_chin.position.y = -gape * 7.4
	_barbels.rotation.x = 0.17 * sin(2.1 * _age) + 0.67 * charge
	_barbels.rotation.z = 0.15 * sin(_age) - 0.34 * _recoil
	return Vector3(11 * sin(0.73 * _age), 8 + 5 * cos(1.35 * _age) + 24 * approach,
		-58 - 52 * approach - 8 * _recoil + 13 * charge + 4 * sin(_age * 1.51))
