extends "res://raker.gd"

const CARAPACE := Color("453954")
const BONE := Color("ccb682")
const TEAL := Color("4fd5cc")

var _left := Node3D.new()
var _right := Node3D.new()
var _crest := Node3D.new()

func _grow() -> void:
	_axis = Vector3.AXIS_X
	_rest = 2.92
	_windup = 1.53
	_dodge = "Pionowe cięcie!   Odpłyń w bok: A lub D"
	_exposed = "Traf w złoty rdzeń między kłami"
	_closed = "Poczekaj, aż rozsunie kły"
	_heart.scale = Vector3(3.8, 8, 2.6)
	_coils()
	var skull := Tissue.new()
	skull.grow([Vector4(10, -13, -22, 6), Vector4(2, -4, -18, 12), Vector4(0, 0, -13, 14),
		Vector4(0, 2, -6, 9.5), Vector4(0, 0, -4, 6), Vector4(0, 0, -5, 0.1)],
		CARAPACE, Color("281624"), 1.38, 40)
	var crest := Tissue.new()
	for side: int in [-1, 1]:
		for i in 7:
			var x := side * (6.6 + i * 0.93)
			var z := -5.0 - 1.5 * i
			var height := 47 - i * 6.8 + cos(i * PI) * 4.1
			crest.grow([Vector4(x * 0.77, -6, z, 3.9), Vector4(x, 6, z + 1, 3.3),
				Vector4(x * 1.35, 13 - i * 1.4, z, 2.2), Vector4(x * 1.8, height * 0.67, z - 8, 1.4),
				Vector4(x * (1.45 + i * 0.35), height, z - 13, 0.02)], CARAPACE, BONE, 0.74, 12, 0.54)
			skull.grow([Vector4(x, 8 - i * 2, z - 1, 1.4), Vector4(x, 8 - i * 2, z + 3, 1.6),
				Vector4(x, 8 - i * 2, z + 5.2, 0.18)], CARAPACE, TEAL, 0.68, 12, 0.89)
		_jaw(side)
	skull.attach(_head)
	_head.add_child(_crest)
	crest.attach(_crest)

func _jaw(side: int) -> void:
	var jaw := _left if side < 0 else _right
	_head.add_child(jaw)
	var tusk := Tissue.new()
	tusk.grow([Vector4(4 * side, 14, -8, 0.4), Vector4(3 * side, 10, -2, 3.7),
		Vector4(3 * side, 3, 1, 3.3), Vector4(3 * side, -6, 3, 3.6),
		Vector4(2 * side, -14, 6, 2.4), Vector4(6 * side, -21, 4, 1.6),
		Vector4(9 * side, -25, -2, 0.03)], CARAPACE, BONE, 1.57, 16, 0.44)
	for i in 15:
		var y := -11 + i * 1.46
		var z := 4.8 - y * 0.3
		tusk.grow([Vector4(3 * side, y, z - 2, 1.2), Vector4(2 * side, y, z + 1.8, 0.8),
			Vector4(-side * (0.7 + 0.47 * cos(i * PI)), y - 2.2, z + 3.7, 0.01)],
			Color("a3454c"), Color("ffe5c5"), 0.78, 8, 0.74)
	tusk.attach(jaw)

func _spine(t: float) -> Vector3:
	return Vector3((36 + 12 * t) * sin(t), 7 * t - 47 * sin(1.6 * t), -16 - 8 * t)

func _coils() -> void:
	var tissue := Tissue.new()
	var cord: Array[Vector4] = []
	for i in 181:
		var t := i * 0.04
		var p := _spine(t)
		var r := (12.4 - t * 1.71) * (1 + 0.09 * cos(i * PI))
		cord.append(Vector4(p.x, p.y, p.z, r))
		if i % 2 == 0:
			continue
		var forward := _spine(t - 0.01).direction_to(_spine(t + 0.01))
		var normal := forward.cross(Vector3.BACK).normalized()
		for side: int in [-1, 1]:
			var arc := normal * side * r
			var root := p + Vector3.BACK * (0.64 * r)
			var ridge := root + arc * 0.8
			var hook := p + arc * 1.24 + forward * 2
			var tip := hook + arc * (0.91 + 0.53 * sin(i * 1.52)) + forward * r * 0.85 - Vector3.BACK * r
			tissue.grow([Vector4(root.x, root.y, root.z, r * 0.16),
				Vector4(ridge.x, ridge.y, ridge.z, r * 0.27), Vector4(hook.x, hook.y, hook.z, r * 0.19),
				Vector4(tip.x, tip.y, tip.z, 0.02)], CARAPACE, BONE, 0.83, 10, 0.46)
			var lamp := ridge + Vector3.BACK * (0.3 * r)
			tissue.grow([Vector4(ridge.x, ridge.y, ridge.z, r * 0.11),
				Vector4(lamp.x, lamp.y, lamp.z, r * 0.09), Vector4(lamp.x, lamp.y, lamp.z + 0.5, 0.01)],
				CARAPACE, TEAL, 0.78, 8, 1.0)
	tissue.grow(cord, CARAPACE, Color("386678"), 0.83, 32, 0.12)
	var tail := MeshInstance3D.new()
	tail.mesh = tissue.finish()
	tail.material_override = _fin
	tail.extra_cull_margin = 64.0
	_head.add_child(tail)

func _swim(charge: float, gape: float) -> Vector3:
	var approach := 1.0 - smoothstep(0.0, 1.95, _age)
	_left.position.x = -gape * 7.6
	_right.position.x = gape * 7.6
	_crest.rotation.x = 0.11 * sin(3.2 * _age) + 0.54 * _recoil - 0.72 * charge
	_crest.rotation.z = 0.16 * sin(2.2 * _age)
	return Vector3(15 * sin(_age * 1.04), 4 + 8 * sin(1.21 * _age) - 30 * approach,
		-63 - 39 * approach - 9 * _recoil + 17 * charge + 6 * cos(1.72 * _age))
