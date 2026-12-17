extends "res://trench_body.gd"

const HOOD := Color("253353")
const SILK := Color("9170aa")
const COMB := Color("65f5ed")
const GUM := Color("38142e")

var _hood: MeshInstance3D
var _jaws: MeshInstance3D

func _ready() -> void:
	var cap: Array[Vector4] = []
	for j in 28:
		var a := j * PI * 0.5 / 27.0
		cap.append(Vector4(0, 5 + 48 * cos(a), -43, 0.1 + 59 * sin(a)))
	cap.append(Vector4(0, 3, -43, 60))
	cap.append(Vector4(0, 1, -43, 56))
	cap.append(Vector4(0, 9, -43, 0.1))
	flesh.grow(cap, HOOD, Color("47688e"), 0.61, 144, 0.21)
	for i in 40:
		var angle := TAU * i / 40
		var rib: Array[Vector4] = []
		for j in 28:
			var p := cap[j]
			var a := angle + 0.16 * sin(j * 0.14)
			var r := p.w * (1.01 + 0.052 * sin(5 * a + j * 1.3 / 30) + 0.076 * sin(3 * a - j * 0.9 / 30))
			rib.append(Vector4(r * cos(a), p.y, p.z + r * sin(a) * 0.61, 0.35 + 0.96 * sin(j * 0.09)))
		var rim := rib[-1]
		rib.append(Vector4(rim.x, 3, rim.z, 2.2))
		rib.append(Vector4(rim.x, 0, rim.z, 0.19))
		flesh.grow(rib, HOOD, COMB if i % 2 else SILK, 0.68, 9, 0.86)
		_cilia(i, Vector3(rim.x, 3, rim.z))
	_hood = _part()
	_maw()

func _cilia(i: int, root: Vector3) -> void:
	var length := 52.0 + 26 * sin(4.7 * i) + 19 * cos(1.7 * i)
	for strand in 2:
		var thread: Array[Vector4] = []
		for j in 49:
			var f := j / 48.0
			var coil := i + 15 * f + 2.8 * sin(9 * f) + strand * PI
			var knot := pow(maxf(0.0, cos(f * 25 + i)), 6)
			var width := (1.0 - f) * (1.2 - 0.65 * strand + 1.1 * knot)
			var x := root.x + (1.7 + 1.6 * knot) * sin(coil) + 6 * f * cos(7 * f + i)
			var z := root.z + 2.0 * cos(coil) + 4 * f * sin(10 * f + i)
			thread.append(Vector4(x, root.y - f * length, z, width + 0.02))
		flesh.grow(thread, HOOD, COMB if strand else SILK, 0.83, 7, 0.82)

func _maw() -> void:
	flesh.grow([Vector4(0, 6, -30, 8), Vector4(0, 2, -13, 16), Vector4(0, 0, -6, 14),
		Vector4(0, 0, -1, 12), Vector4(0, 0, -2, 9), Vector4(0, 0, -10, 0.1)], HOOD, GUM, 1.0, 64)
	_part()
	for i in 36:
		var turn := Basis(Vector3.BACK, TAU * i / 36)
		var length := 4 + 2 * cos(PI * i) + sin(i * 3.7)
		flesh.grow([Vector4(13, 0, -7, 1.9), Vector4(12, 0, -1, 1.4), Vector4(11, 0, 1, 0.95),
			Vector4(9, 0.7, length, 0.51), Vector4(6.7, 1, length + 0.6, 0.04)], GUM, Color("f9e3b8"), 0.91, 8, 0.41, turn)
	_jaws = _part()

func pose(age: float, charge: float, recoil: float) -> void:
	var pulse := sin(age * 1.75)
	position = Vector3(8 * sin(age * 0.67), 8 + 4 * pulse, -53 + 4 * cos(age) - 6 * recoil + 8 * charge)
	_hood.rotation.z = 0.08 * sin(age * 0.64)
	_hood.scale = Vector3(1.0 + 0.054 * pulse - 0.19 * charge, 1.0 - 0.07 * pulse + 0.2 * charge, 1.0)
	var spread := 1.0 + 0.05 * pulse + 0.31 * charge - 0.59 * recoil
	_jaws.scale = Vector3(spread, spread, 1.0 + charge)
	_jaws.rotation.z = age * 0.12 + charge * 0.8
