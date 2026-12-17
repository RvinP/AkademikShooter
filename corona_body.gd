extends "res://trench_body.gd"

const BONE := Color("b7bda0")
const DEPTH := Color("142636")
const NERVE := Color("9effc6")
const BLOOD := Color("78293c")

var _spines: MeshInstance3D
var _cage: MeshInstance3D
var _cords: MeshInstance3D

func _ready() -> void:
	skin.set_shader_parameter("crown", true)
	for i in 44:
		var turn := Basis(Vector3.BACK, TAU * i / 44)
		var reach := 59 + 13 * cos(i * PI) + 7 * sin(i * 4.1)
		flesh.grow([Vector4(34, 0, -24, 5), Vector4(42, -2, -19, 6.7), Vector4(48, -1, -18, 4),
			Vector4(reach * 0.85, 3, -13, 2), Vector4(reach, 7, -5, 0.12)], DEPTH, BONE, 0.65, 12, 0.45, turn)
		for j in 3:
			var root := 44 + 2 * j
			flesh.grow([Vector4(root, -2, -19, 1.4), Vector4(root + 4, -4, -14, 0.72),
				Vector4(root + 6 + 2 * j, -8, -8, 0.04)], DEPTH, NERVE, 0.67, 7, 0.83, turn)
	_spines = _part()
	var spine: Array[Vector4] = []
	for j in 145:
		var a := TAU * j / 144
		spine.append(Vector4(39 * cos(a), 39 * sin(a), -15 + 1.6 * sin(7 * a), 5 + cos(36 * a)))
	flesh.grow(spine, DEPTH, DEPTH, 1.15, 16)
	for i in 36:
		_rib(i, Basis(Vector3.BACK, TAU * i / 36))
	_cage = _part()
	for i in 16:
		var turn := Basis(Vector3.BACK, TAU * i / 16)
		var cord: Array[Vector4] = []
		for j in 22:
			var f := j / 21.0
			var twist := 4.6 * f + i
			cord.append(Vector4(40 - 38 * f, 6 * sin(twist) * sin(f * PI), -17 + 13 * f + 2 * cos(twist),
				0.3 + 1.2 * pow(f, 4) + 0.45 * cos(f * 29) * f))
		flesh.grow(cord, DEPTH, BLOOD, 0.76, 8, 0.52, turn)
	_cords = _part()

func _rib(i: int, turn: Basis) -> void:
	var tip := 18 + 4 * cos(PI * i) + 1.7 * sin(2 * i)
	var bow: Array[Vector4] = []
	for j in 17:
		var f := j / 16.0
		var r := lerpf(39, tip, f * f) + 2 * sin(PI * f)
		var z := -18 + 25 * sin(2.45 * f)
		bow.append(Vector4(r, 4 * sin(f * 4.2), z, 0.08 + (1.0 - f) * (4.4 + 0.62 * cos(j * PI))))
	flesh.grow(bow, DEPTH, BONE, 0.8, 12, 0.46, turn)
	for j in range(4, 13, 2):
		var p := bow[j]
		flesh.grow([p, Vector4(p.x - 3, p.y, p.z + 0.4, 1.25), Vector4(p.x - 4.9, p.y, p.z - 1.7, 0.14)],
			DEPTH, NERVE, 0.74, 8, 0.96, turn)

func pose(age: float, charge: float, recoil: float) -> void:
	var beat := sin(age * 1.3)
	position = Vector3(7 * sin(age * 0.78), 9 + 5 * sin(age * 0.94), -67 + 4 * beat - 5 * recoil)
	_spines.rotation.z = 0.07 * sin(age * 0.6) - 0.32 * charge
	_spines.scale = Vector3(1.31 + charge * 0.14, 0.95 + 0.04 * beat, 1.0)
	_cage.rotation.z = age * 0.072 + 0.24 * charge
	_cage.scale = Vector3(1.18, 1.0, 1.0 + 0.37 * charge) * (1.0 + 0.035 * beat - 0.12 * recoil)
	_cords.rotation.z = -age * 0.09
	_cords.scale = Vector3(1.1, 1.0, 1.0 + recoil * 0.42)
