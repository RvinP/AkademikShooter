extends Node3D

const Tissue = preload("res://worm_tissue.gd")
const RADIUS := 4.5
const HIDE := Color("1f3031")
const SCUTE := Color("45514b")
const BRUISE := Color("492c2a")
const HOLE := Color("07070a")
const LIP := Vector4(30, 16, 21, 25)
const INNER := Vector4(28, 16, 21, 20)
const SKULL := [
	Vector4(62,49,56,-146), Vector4(70,56,52,-78), Vector4(65,57,51,-41),
	Vector4(60,52,46,-19), Vector4(55,48,43,-5), Vector4(49,43,41,4),
	Vector4(44,37,38,11), Vector4(41,32,36,15), Vector4(40,29,34,18),
	Vector4(38,28,32,17), Vector4(37,25,30,21), Vector4(36,23,29,20),
	Vector4(35,22,27,24), Vector4(34,20,25,26), Vector4(32,18,23,26.5),
	Vector4(31,17,22,25), LIP, Vector4(29,15.7,20.4,23.3), INNER,
	Vector4(26,17,22,17), Vector4(25,16,20,15), Vector4(24,16,21,12),
	Vector4(21,14,18,8), Vector4(20,14,18,6), Vector4(16,12,16,1),
	Vector4(14,11,14,-3), Vector4(9,8,10,-10), Vector4(0,0,0,-16)]

var target := Node3D.new()
var _tissue := Tissue.new()
var _face: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _surface := SurfaceTool.new()
var _start := 0

func _ready() -> void:
	_rng.seed = 61209
	var grain: Texture2D = _tissue.material.get_shader_parameter("grain")
	_tissue.material.shader = preload("res://abyss_maw.gdshader")
	_tissue.material.set_shader_parameter("grain", grain)
	_tissue.material.set_shader_parameter("patina", preload("res://siege_patina.png"))
	_face = _tissue.material.duplicate() as ShaderMaterial
	_face.set_shader_parameter("lure", true)
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface.set_uv2(Vector2.ZERO)
	_cranium()
	_orbit()
	_encrust()
	for side: int in [-1, 1]:
		_brow(side)
		_dentition(side, 24 if side > 0 else 27, false)
		_dentition(side, 33, true)
	_attach(self, _tissue.material)
	_tissue.attach(self)
	add_child(target)
	_mask()
	_attach(target, _face)
	pose(0.0, 0.0, 0.0, 0.0)

func pose(age: float, gape: float, strain: float, sink: float) -> void:
	var breath := sin(1.57 * age + 0.38 * sin(age * 2.71))
	var pulse := Vector4(age, gape, strain, sink)
	_tissue.material.set_shader_parameter("pulse", pulse)
	_face.set_shader_parameter("pulse", pulse)
	target.position = Vector3(1.3 * sin(age * 0.81) + 0.26 * strain * sin(age * 9.0),
		0.49 * breath - 0.8 * gape - 4.5 * sink, 15.0 + 6.0 * gape - 9.0 * sink)
	target.rotation = Vector3(-0.13 + 0.16 * gape + 0.038 * breath + 0.45 * sink,
		0.17 * cos(age * 0.94), -0.15 + 0.085 * sin(age * 1.16) + 0.62 * sink)

func _ring(sides: int, join: bool) -> void:
	if join:
		for i in sides:
			var p := _start + i
			var q := _start + (i + 1) % sides
			_surface.add_index(p - sides)
			_surface.add_index(p)
			_surface.add_index(q - sides)
			_surface.add_index(q - sides)
			_surface.add_index(p)
			_surface.add_index(q)
	_start += sides

func _attach(host: Node3D, material: ShaderMaterial) -> void:
	_surface.generate_normals()
	_surface.set_material(material)
	_tissue.attach(host, _surface.commit())
	_surface.clear()
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_start = 0

func _contour(section: Vector4, a: float) -> Vector3:
	var c := cos(a)
	var s := sin(a)
	var crest := 0.51 * sin(11.0 * a + section.w * 0.08) + 0.22 * cos(23.0 * a - section.w * 0.11)
	var r := smoothstep(0.0, 12.0, section.x)
	var snout := smoothstep(-8.0, 24.0, section.w)
	var warp := c - 3.4 * c * c + 0.48 * sin(5.0 * c + 1.0)
	var height := section.y if s > 0 else section.z
	var x := c * (section.x + r * crest * (2.5 - snout * 2.0))
	var y := signf(s) * pow(absf(s), 0.79) * height + r * (warp + crest)
	var z := section.w + r * (crest + snout * (1.52 * s - 14.0 * pow(absf(c), 1.67)))
	return Vector3(x, y, z)

func _hinge(a: float) -> float:
	var s := sin(a)
	return (8.65 if s > 0.0 else -14.1) * pow(absf(s), 0.81)

func _cranium() -> void:
	const SIDES := 192
	for j in SKULL.size():
		var section: Vector4 = SKULL[j]
		var pigment := HIDE.lerp(SCUTE, 0.37 if j % 2 == 0 else 0.04)
		if j >= 13:
			pigment = HIDE.lerp(BRUISE, smoothstep(13.0, 16.0, j)).lerp(HOLE, smoothstep(16.0, 22.0, j))
		var flex := smoothstep(8.0, 15.0, j) * (1.0 - smoothstep(19.0, 25.0, j))
		for i in SIDES:
			var a := TAU * i / SIDES
			var p := _contour(section, a)
			var furrow := cos(37.0 * a - section.w * 0.21 + 1.6 * sin(13.0 * a))
			var fold := 0.58 * sin(17.0 * a + j * 0.24) + 0.32 * furrow
			var sockets := sin(a * (48.0 if sin(a) > 0.0 else 54.0) + 0.37)
			p.z += fold * smoothstep(13.0, 35.0, section.x) + 0.31 * sockets * flex
			p.y += 0.41 * sockets * flex
			_surface.set_color(pigment * (0.93 + 0.29 * fold + 0.14 * furrow))
			_surface.set_uv(Vector2(_hinge(a) * flex, 0.0))
			_surface.add_vertex(p)
		_ring(SIDES, j > 0)

func _dentition(side: int, count: int, inner: bool) -> void:
	var socket := INNER if inner else LIP
	for i in count:
		var u := (i + _rng.randf_range(0.31, 0.69)) / count
		var a := side * (0.13 + (PI - 0.26) * u)
		var root := _contour(socket, a)
		var canine := absf(absf(cos(a)) - 0.44) < 0.08
		var long := _rng.randf_range(6.6, 8.7) if side > 0 else _rng.randf_range(5.3, 7.6)
		long *= (1.39 if canine else 1.0) * (0.56 + 0.44 * absf(sin(a)))
		if i % 11 == 3 or (inner and i % 6 == 2):
			long *= 0.48
		var width := (0.87 + 0.61 * absf(sin(a))) * socket.x / count * _rng.randf_range(0.82, 1.07)
		var jut := _rng.randf_range(0.6, 3.15) - (2.1 if inner else 0.0)
		var slant := _rng.randf_range(-1.3, 1.3) - 2.5 * cos(a)
		var tip := Vector3(slant, -side * long * (0.76 if inner else 1.0), jut)
		var twist := cos(a) * 0.72 + _rng.randf_range(-0.47, 0.47)
		var ivory := Color("d5c596").lerp(Color("857453"), _rng.randf() * 0.82)
		if inner:
			ivory = ivory.darkened(0.35)
		_tooth(root, tip, width, twist, _hinge(a), ivory, canine)

func _tooth(root: Vector3, tip: Vector3, width: float, twist: float, hinge: float, ivory: Color, canine: bool) -> void:
	const SECTION := [Vector3(-0.35,0.64,0.73),Vector3(-0.06,0.84,0.95),Vector3(0.13,0.83,0.91),
		Vector3(0.41,0.96,0.82),Vector3(0.73,1,0.66),Vector3(0.91,0.94,0.55),
		Vector3(0.98,0.82,0.4),Vector3(1,0.59,0.19),Vector3(1,0,0)]
	var chip := _rng.randf_range(-0.58, 0.58)
	var bend := _rng.randf_range(0.44, 1.19)
	for j in SECTION.size():
		var band: Vector3 = SECTION[j]
		var t := band.x
		var taper := 1.0 - smoothstep(0.28, 1.12, t) * (0.87 if canine else absf(chip) * 0.47)
		var mid := root + tip * t + Vector3(0.26 * chip, 0, bend) * sin(t * PI)
		var axis := Basis(Vector3.UP, twist * (0.53 + 0.47 * t))
		var dye := Color("573927").lerp(ivory, smoothstep(-0.12, 0.58, t))
		for i in 16:
			var a := TAU * i / 16.0
			var x := signf(cos(a)) * pow(absf(cos(a)), 0.69)
			var z := -signf(tip.y) * signf(sin(a)) * pow(absf(sin(a)), 0.7)
			var split := (chip * x + 0.12 * sin(x * 8.2 + twist) - 0.27 * smoothstep(0.6, 1.0, x)) * band.y
			var spoke := Vector3(x * band.y, split * smoothstep(0.73, 1.0, t), z * band.z)
			spoke.z *= 0.86 + 0.065 * cos(4.0 * a + t)
			_surface.set_color(dye * (0.82 + 0.18 * z))
			_surface.set_uv(Vector2(hinge, 1.0 + t))
			_surface.add_vertex(mid + axis * spoke * width * taper)
		_ring(16, j > 0)

func _orbit() -> void:
	const SOCKET := [Vector3(12,9,10),Vector3(10,6,16),Vector3(8.7,5.2,19),Vector3(7.7,4.2,19.5),
		Vector3(7.3,3.8,18.9),Vector3(6.9,3.3,20.4),Vector3(6.4,2.9,21.1),Vector3(6.0,2.6,20.8),
		Vector3(5.8,2.45,20.7),Vector3(4.6,2.0,21.6),Vector3(3.2,1.5,22.2),Vector3(1.6,0.8,22.6),Vector3(0,0,22.7)]
	for j in SOCKET.size():
		var rim: Vector3 = SOCKET[j]
		var dye := HIDE.lerp(SCUTE, 0.66 if j % 2 else 0.0).lerp(HOLE, smoothstep(5.0, 8.0, j))
		for i in 80:
			var a := TAU * i / 80.0
			var x := rim.x * cos(a)
			var y := rim.y * sin(a) * (1.0 - 0.12 * absf(x))
			var z := rim.z + x * 0.24 + 0.12 * y
			_surface.set_color(dye)
			_surface.set_uv(Vector2(0, -1 if j >= 8 else 0))
			_surface.set_uv2(Vector2(x, y))
			_surface.add_vertex(Vector3(-17.5 + x, 21.3 + y - x * 0.18, z))
		_ring(80, j > 0)
	_surface.set_uv2(Vector2.ZERO)

func _brow(side: int) -> void:
	for j in 5:
		var h := 3.15 * j - (2.8 if side > 0 else 0.0)
		var d := 2.64 * j
		var r := 4.3 / (1.0 + 0.36 * j)
		_tissue.grow([Vector4(1,20+h,21-d,0.14), Vector4(8*side,22+h,22-d,r*0.66),
			Vector4(16*side,25.9+h,19.5-d,r), Vector4(24*side,27+h,15-d,r*1.14),
			Vector4(31*side,24+h,9-d,r), Vector4(40*side,18+h,1-d,r*0.62),
			Vector4(51*side,8+h,-14-d,0.2)], SCUTE, HIDE, 0.82, 16)
	for j in 9:
		var x := side * (29 + 2.65 * j)
		var z := 12.0 - 2.94 * j
		_tissue.grow([Vector4(x*0.72,26,z,0.1),Vector4(x*0.94,17,z+1,3.1),
			Vector4(x*1.1,6,z,3.5),Vector4(x*1.12,-6,z-1,2.6),Vector4(x*1.03,-19,z-4,2.1),
			Vector4(x*0.81,-33,z-9,0.12)], SCUTE, HIDE, 0.64, 13)
	for j in 12:
		var a := side * (0.29 + j * 0.063)
		var x := 25.0 * cos(a) * side
		var y := 16.0 * sin(a) - 1.0
		_tissue.grow([Vector4(x,y,13,1.3),Vector4(x*0.85,y*0.83,10,1.1),
			Vector4(x*0.61,y*0.65,6,0.52),Vector4(x*0.29,y*0.24,2,0.06)], BRUISE, HOLE, 0.68, 8)

func _encrust() -> void:
	const SHELL := [Vector3(1.35,-1,0.08),Vector3(1,0.22,0.48),Vector3(0.69,0.84,0.81),
		Vector3(0.49,0.93,1),Vector3(0.32,0.58,0.07),Vector3(0,0.2,0)]
	for cluster in 16:
		var a := _rng.randf_range(0.0, TAU)
		for n in _rng.randi_range(5, 16):
			var j := _rng.randi_range(8, 14)
			var b := TAU * roundf((a + _rng.randf_range(-0.13, 0.13)) * 192.0 / TAU) / 192.0
			var center := _contour(SKULL[j], b)
			var flex := smoothstep(8.0, 15.0, j) * _hinge(b)
			var size := _rng.randf_range(0.24, 1.09)
			var shell := HIDE.lerp(Color("90816a"), _rng.randf_range(0.25, 0.82))
			for k in SHELL.size():
				var ridge: Vector3 = SHELL[k]
				for i in 10:
					var t := TAU * i / 10.0
					var r := ridge.x * (0.94 + 0.16 * sin(5.0 * t + a))
					var p := Vector3(cos(t) * r, sin(t) * r + 0.25 * ridge.y, ridge.y)
					_surface.set_color(HOLE.lerp(shell, ridge.z))
					_surface.set_uv(Vector2(flex, 0))
					_surface.add_vertex(center + p * size + Vector3.FORWARD * (1.3 if k == 0 else 0.0))
				_ring(10, k > 0)

func _mask() -> void:
	for j in 85:
		var t := j / 84.0
		var y := 12.4 * t - 6.2
		var jaw := smoothstep(-5.4, -0.67, y)
		var r := pow(maxf(0.0, 1.0 - pow(y / 6.2, 2)), 0.43)
		var width := r * (3.17 + 1.19 * jaw + 0.19 * sin(1.61 * y))
		for i in 120:
			var a := TAU * i / 120.0
			var x := width * sin(a) + 0.084 * sin(y * 1.4)
			var z := r * 4.1 * cos(a) - 3.88 - 0.17 * y
			_surface.set_color(Color("ab9980"))
			_surface.add_vertex(Vector3(x, y, z))
		_ring(120, j > 0)
	_tissue.grow([Vector4(0,-3,-30,10),Vector4(-1,-2,-21,7),Vector4(1,-2,-14,5.6),
		Vector4(0,0,-8,4.3),Vector4(0,0,-4,3.2)], HOLE, BRUISE, 1.21, 28)
	for i in 31:
		var a := TAU * i / 31.0
		var x := cos(a)
		var y := sin(a)
		var r := _rng.randf_range(0.19, 0.78)
		_tissue.grow([Vector4(3*x,4*y,-3,0.16),Vector4(4.2*x,5.7*y,-4,r),
			Vector4(5.1*x,6.6*y,-7,r*0.71),Vector4(6.7*x,7.3*y,-13,r*0.9),
			Vector4(13*x,13*y,-19,0.17)], Color("79644e"), BRUISE, 0.79, 7, 0.42)
	_tissue.attach(target)
