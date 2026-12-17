extends Node3D

const Tissue = preload("res://worm_tissue.gd")
const INK := Color("0a131a")
const HIDE := Color("283e42")
const RIDGE := Color("4d5e59")
const BONE := Color("aea787")
const GUM := Color("54383a")
const EYE := Color("fff7b2")
const GILL := Color("50c7b9")
const SIDES := 112
const LIP := Vector4(15, 14, 0, 20)

var _tissue := Tissue.new()
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 4791
	var grain: Texture2D = _tissue.material.get_shader_parameter("grain")
	_tissue.material.shader = preload("res://abyss_hide.gdshader")
	_tissue.material.set_shader_parameter("grain", grain)
	_mantle()
	_dentition()
	for side: int in [-1, 1]:
		_orbits(side)
		_fins(side)
		_barbels(side)
		_limbs(side)
	_tissue.attach(self)
	advance(0.0)

func advance(t: float) -> void:
	visible = t >= 8.5
	if not visible:
		return
	var rise := smoothstep(8.5, 15.6, t)
	var roar := smoothstep(16.55, 17.55, t) - smoothstep(18.15, 18.7, t)
	var lunge := smoothstep(17.65, 18.65, t)
	position = Vector3(1.7 * sin(t * 0.63), -30.0 + 79.0 * rise + 1.4 * cos(t * 1.2) - 4.0 * lunge, -106.0 + 11.0 * rise + 6.0 * lunge)
	rotation = Vector3(0.18 + 0.21 * (1.0 - rise) - 0.12 * roar + 0.09 * lunge, 0.11 * sin(0.8 * t), 0.085 * sin(t * 0.93))
	_tissue.material.set_shader_parameter("age", t)
	_tissue.material.set_shader_parameter("gape", 0.09 + 0.085 * sin(3.0 * t) + 0.86 * roar)

func _contour(ring: Vector4, a: float) -> Vector3:
	var x := cos(a)
	var y := sin(a)
	var crease := 1.0 + 0.034 * sin(13.0 * a + ring.w * 0.12) + 0.018 * sin(27.0 * a - ring.w * 0.13)
	var snout := smoothstep(3.0, 20.0, ring.w)
	return Vector3(ring.x * x * crease * (1.0 - 0.16 * y), ring.z + ring.y * y * crease, ring.w + snout * (3.4 * y - 4.8 * x * x))

func _mantle() -> void:
	var rings := [
		Vector4(22, 23, -67, -42), Vector4(30, 36, -34, -35), Vector4(32, 40, -18, -21),
		Vector4(31, 36, -9, -10), Vector4(29, 34, -6, -2), Vector4(27, 30, -4, 5),
		Vector4(24, 26, -3, 10), Vector4(23, 24, -2, 12), Vector4(21, 21, -1, 14),
		Vector4(19, 19, 0, 17), Vector4(17, 16, 0, 19.5), LIP,
		Vector4(14, 13, 0, 19), Vector4(13, 13, 0, 15), Vector4(11, 10, 0, 12),
		Vector4(10, 10, 1, 10), Vector4(7, 7, 1, 5), Vector4(0, 0, 1, 1)]
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rings.size():
		var dye := HIDE.lerp(RIDGE, 0.34 if j % 2 else 0.0)
		if j >= 11:
			dye = GUM.lerp(Color("030308"), smoothstep(11, 15, j))
		for i in SIDES:
			var a := TAU * i / SIDES
			skin.set_color(Color(dye * (0.85 + 0.19 * cos(13.0 * a)), 0.0))
			skin.add_vertex(_contour(rings[j], a))
			if j == 0:
				continue
			var p := j * SIDES + i
			var q := j * SIDES + (i + 1) % SIDES
			skin.add_index(p - SIDES)
			skin.add_index(p)
			skin.add_index(q - SIDES)
			skin.add_index(q - SIDES)
			skin.add_index(p)
			skin.add_index(q)
	skin.generate_normals()
	skin.set_material(_tissue.material)
	_tissue.attach(self, skin.commit())

func _dentition() -> void:
	for row in 2:
		var count := 66 + 17 * row
		for i in count:
			var a := TAU * (i + _rng.randf_range(-0.2, 0.2)) / count
			var root := _contour(LIP, a) - Vector3.BACK * (2.9 * row)
			var size := _rng.randf_range(3.3, 7.6) * (1.0 - 0.34 * row)
			var fang := Vector3(-cos(a) * 0.7, -sin(a), 0) * size
			var width := 0.09 * size
			_tissue.grow([
				Vector4(root.x - fang.x * 0.2, root.y - fang.y * 0.2, root.z - 1.1, width * 1.5),
				Vector4(root.x, root.y, root.z + 0.5, width),
				Vector4(root.x + fang.x * 0.4, root.y + fang.y * 0.4, root.z + 1.1, width * 0.62),
				Vector4(root.x + fang.x, root.y + fang.y, root.z - 0.9, 0.015)], GUM, BONE, 0.83, 7)

func _orbits(s: int) -> void:
	_tissue.grow([Vector4(2*s,16,19,1), Vector4(8*s,19,19,3.8), Vector4(15*s,18,14,4.2), Vector4(22*s,15,7,3.5), Vector4(29*s,19,-1,0.12)], INK, RIDGE, 0.78, 14)
	for eye: Vector4 in [Vector4(8,15.3,21,1.52), Vector4(11.6,15,19.5,0.9), Vector4(14,13.2,18.3,1.2), Vector4(13.9,16.3,16.8,0.59), Vector4(16.7,11,15,0.72)]:
		var x := eye.x * s
		var y := eye.y + _rng.randf_range(-0.3, 0.3)
		var z := eye.z
		var r := eye.w
		_tissue.grow([Vector4(x,y,z-6,2.4*r), Vector4(x,y,z-1,2.2*r), Vector4(x,y,z,1.35*r), Vector4(x,y,z+0.12,r)], RIDGE, INK, 0.76, 16)
		_tissue.grow([Vector4(x,y,z,r), Vector4(x,y,z+0.55*r,0.84*r), Vector4(x,y,z+0.8*r,0.02)], GILL, EYE, 0.79, 16)
		_tissue.grow([Vector4(x,y-0.56*r,z+0.6*r,0.02), Vector4(x,y,z+0.83*r,0.18*r), Vector4(x,y+0.56*r,z+0.6*r,0.02)], INK, INK, 1, 8)

func _fins(s: int) -> void:
	for i in 12:
		var a := 0.12 + i * 0.13
		var x := s * cos(a)
		var y := sin(a)
		var length := _rng.randf_range(31, 44) - 3.0 * y
		var lean := _rng.randf_range(-22, -9)
		_tissue.grow([Vector4(x*20,y*20-5,6,5), Vector4(x*28,y*27-3,1,3.9), Vector4(x*31,y*30-1,-3,2.2), Vector4(x*length,y*length,lean*0.68,0.76), Vector4(x*(length+2),y*length-1,lean,0.035)], HIDE, BONE, 0.58, 10, 0.26)
	for j in 6:
		var x := s * (18.0 + j * 1.7)
		var z := 13.0 - j * 3.45
		_tissue.grow([Vector4(x*0.39,17,z,1), Vector4(x*0.83,14,z+1,2.2), Vector4(x,5,z,2.7), Vector4(x*1.12,-6,z-1,2.1), Vector4(x*1.05,-22,z-5,0.17)], RIDGE, INK, 0.66, 12)
		_tissue.grow([Vector4(x*0.89,12,z+2,0.04), Vector4(x*1.04,5,z+2,0.44), Vector4(x*1.16,-5,z+1,0.31), Vector4(x*1.09,-17,z-3,0.03)], GILL, INK, 0.85, 7)

func _barbels(s: int) -> void:
	for i in 17:
		var a := -1.5 + 0.111 * i
		var start := _contour(LIP, a)
		var length := _rng.randf_range(10, 30) + i * 0.42
		var path: Array[Vector4] = []
		var width := _rng.randf_range(0.36, 1.36)
		for j in 14:
			var u := j / 13.0
			var x := start.x * (1.08 + 0.24 * u) + u * sin(9.0 * u + i) * 2.3
			var z := start.z - 1.4 + 4.5 * sin(u * 3.8) + u * 2.5 * cos(i)
			path.append(Vector4(s*x, start.y - length*u, z, width * (1.03 - u)))
		_tissue.grow(path, HIDE, RIDGE, 0.87, 8, 1.0)

func _limbs(s: int) -> void:
	for i in 3:
		var path: Array[Vector4] = []
		var reach := _rng.randf_range(22, 31)
		for j in 25:
			var u := j / 24.0
			var x := 18.0 + reach * sin(2.4 * u) + 2.0 * cos(i + 8.0 * u)
			var y := -19.0 - 6.0 * i + (23.0 + 8.0 * s) * sin(5.15 * u + 0.28 * i) - 4.0 * u
			var z := -13.0 + 14.0 * i + 19.0 * u
			if i == 2:
				x = 20.0 + 34.0 * sin(2.15 * u) - 9.0 * pow(u, 4)
				y = -36.0 + (48.0 - 8.0 * s) * smoothstep(0.19, 0.87, u) - 8.0 * smoothstep(0.87, 1.0, u)
				z = 3.0 + 10.0 * sin(u * 3.1)
			var radius := (7.2 - i) * (1.01 - u) * (1.0 + 0.09 * sin(u * 42.0))
			path.append(Vector4(x*s, y, z, radius))
		_tissue.grow(path, HIDE, INK, 0.83, 16, 1.0)
