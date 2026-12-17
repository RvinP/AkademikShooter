extends Node3D

const Sprays = preload("res://primeval_sprays.gd")
const SUN := Vector3(-0.34, 0.285, -1.0)
const EDGE := 80
const EXTENT := 112
const ROW := EXTENT * 2 + 1
const Elders = preload("res://forest_elders.gd")
const Mouth = preload("res://forest_mouth.gd")
const WAKE := Vector2(0, 5)
const CLIFF := Rect2(-21, Mouth.EXIT.z - 17, 42, 24)

var trunks := PackedVector4Array()
var _shade := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()
var _land := FastNoiseLite.new()
var _patina: ImageTexture
var _vertices := 0

func _ready() -> void:
	_rng.seed = 48577
	_land.seed = 139
	_land.frequency = 0.12
	var image := preload("res://siege_patina.png").get_image()
	image.generate_mipmaps()
	_patina = ImageTexture.create_from_image(image)
	_dawn()
	_shade.resize(ROW * ROW)
	var mouth := Mouth.new()
	mouth.material_override = _material(preload("res://forest_mouth.gdshader"))
	add_child(mouth)
	for z in range(int(Mouth.EXIT.z) - 12, int(Mouth.EXIT.z) + 9):
		for x in range(-6, 7):
			_shade[(z + EXTENT) * ROW + x + EXTENT] = 1.0 - smoothstep(-3, 8, z - Mouth.EXIT.z)
	_woodland()
	_valley()
	_shade.clear()
	_mist()

func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("patina", _patina)
	return material

func _dawn() -> void:
	var clouds := _material(preload("res://primeval_sky.gdshader"))
	clouds.set_shader_parameter("sun", SUN.normalized())
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = clouds
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b8ced5")
	env.ambient_light_energy = 0.42
	env.fog_enabled = true
	env.fog_light_color = Color("788d93")
	env.fog_light_energy = 0.71
	env.fog_sky_affect = 0.14
	env.fog_density = 0.014
	env.fog_height = 1.5
	env.fog_height_density = 0.006
	env.fog_sun_scatter = 0.09
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(-SUN)
	sun.light_color = Color("ffe5c2")
	sun.light_energy = 1.27
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 46
	sun.shadow_normal_bias = 0.55
	add_child(sun)

func _start() -> SurfaceTool:
	_vertices = 0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _join(st: SurfaceTool, width: int, closed := true) -> void:
	var start := _vertices - width * 2
	for i in (width if closed else width - 1):
		var a := start + i
		var b := start + (i + 1) % width
		st.add_index(a)
		st.add_index(b)
		st.add_index(a + width)
		st.add_index(a + width)
		st.add_index(b)
		st.add_index(b + width)

func _height(p: Vector3) -> float:
	var edge := maxf(absf(p.x), absf(p.z)) - EDGE
	if edge <= 0.0:
		return 0.0
	return minf(edge * 0.69, 16.0) * (0.95 + _land.get_noise_2d(p.x, p.z))

func _valley() -> void:
	var earth := _start()
	for z in range(-EXTENT, EXTENT + 1):
		for x in range(-EXTENT, EXTENT + 1):
			var p := Vector3(x, 0, z)
			var stretch := (p.abs() - Vector3.ONE * 100.0).max(Vector3.ZERO)
			p += p.sign() * stretch * stretch * 0.63
			p.y = _height(p)
			earth.set_uv(Vector2(0, _shade[_vertices]))
			earth.add_vertex(p)
			_vertices += 1
		if z > -EXTENT:
			_join(earth, ROW, false)
	earth.set_uv(Vector2.RIGHT)
	_crags(earth, 154.0, 35.0)
	_crags(earth, 200.0, 73.0)
	earth.generate_normals()
	var valley := MeshInstance3D.new()
	valley.mesh = earth.commit()
	valley.material_override = _material(preload("res://primeval_earth.gdshader"))
	valley.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(valley)

func _crags(st: SurfaceTool, distance: float, height: float) -> void:
	const STEPS := 720
	for j in 10:
		var t := j / 9.0
		for i in STEPS:
			var ray := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / STEPS)
			var p := ray * distance
			var cut := _land.get_noise_2d(p.x * 0.31, p.z * 0.31)
			var fissure := _land.get_noise_2d(p.x - t, p.z + t * 1.7)
			var crest := 0.89 + cut * 0.85 + fissure * 0.45 + _rng.randf_range(-0.046, 0.046)
			crest *= 0.44 + smoothstep(0.0, 0.74, ray.distance_to(SUN.normalized())) * 0.56
			p += ray * height * (fissure * 0.29 - 0.73 * pow(1.0 - t, 3.0))
			p.y = lerpf(-3.0, height * crest, t)
			st.add_vertex(p)
		_vertices += STEPS
		if j > 0:
			_join(st, STEPS)

func _mist() -> void:
	var st := _start()
	for radius: float in [62.0, 34.0, 17.0]:
		for y: float in [-1.0, 9.0]:
			for i in 48:
				var p := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 48) * radius
				st.add_vertex(p + Vector3.UP * y)
			_vertices += 48
		_join(st, 48)
	var banks := MeshInstance3D.new()
	banks.mesh = st.commit()
	banks.extra_cull_margin = EDGE
	banks.material_override = _material(preload("res://primeval_mist.gdshader"))
	banks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(banks)

func _batch(mesh: Mesh, poses: Array[Transform3D], distance: float, shadows := false) -> void:
	if poses.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = poses.size()
	for i in poses.size():
		batch.set_instance_transform(i, poses[i])
	var group := MultiMeshInstance3D.new()
	group.multimesh = batch
	group.visibility_range_end = distance
	if not shadows:
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(group)

func _place(p: Vector3, size: Vector3) -> Transform3D:
	p.y += _height(p)
	return Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), p).scaled_local(size)

func _ray() -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, TAU * _rng.randf())

func _glade(p: Vector3) -> float:
	var north := absf(p.x - 12.0 * sin(p.z * 0.116) - 0.28 * p.z)
	var east := absf(p.z - 9.0 * sin(p.x * 0.149) + 0.19 * p.x)
	var glade := minf(north, east) + 2.8 * _land.get_noise_2d(p.x * 0.42, p.z * 0.42)
	if p.z < WAKE.y and p.z > Mouth.EXIT.z:
		glade = minf(glade, absf(p.x))
	return glade

func _reserved(p: Vector3, radius: float) -> bool:
	var point := Vector2(p.x, p.z)
	if CLIFF.has_point(point) or point.length() < 9.0 + radius or _glade(p) < 3.0 + radius:
		return true
	for base: Vector3 in Elders.POSITIONS:
		var giant := Vector2(base.x,base.z)
		var closest := Geometry2D.get_closest_point_to_segment(point, WAKE, giant)
		if point.distance_to(closest) < 5.0 + radius + 0.065*point.length():
			return true
	return false

func _woodland() -> void:
	var sprays := Sprays.new()
	var bark := _material(preload("res://primeval_bark.gdshader"))
	var trees := [_tree(bark, sprays, 4), _tree(bark, sprays, 7)]
	var stone := _material(preload("res://primeval_earth.gdshader"))
	stone.set_shader_parameter("stone", true)
	var rock := _rock(stone)
	var tuft := _sedges()
	var fern := sprays.fern()
	for x in range(-112, 112, 32):
		for z in range(-112, 112, 32):
			var corner := Vector3(x, 0, z)
			_grove(corner, trees)
			_scree(corner, rock)
			if x >= -EDGE and z >= -EDGE and x < EDGE and z < EDGE:
				for dx in [0, 16]:
					for dz in [0, 16]:
						_meadow(corner + Vector3(dx, 0, dz), tuft, fern)

	var near: Array[Transform3D] = []
	for p: Vector3 in [Vector3(-3.1,0,-5),Vector3(3.35,0,-4),Vector3(-6,0,1.5),Vector3(6,0,2.1),Vector3(-4.3,0,6.1),Vector3(4.5,0,6.3)]:
		_trunk(p,0.64)
		near.append(_place(p,Vector3(1.14,0.92,1.14)))
	_batch(trees[1],near,108,true)

func _grove(corner: Vector3, trees: Array) -> void:
	var old: Array[Transform3D] = []
	var young: Array[Transform3D] = []
	for x in 8:
		for z in 8:
			var height := _rng.randf_range(0.64, 1.39)
			var span := height * _rng.randf_range(0.75, 1.1)
			var radius := span * 0.56
			var inset := radius + 0.52
			var p := corner + Vector3(x * 4, 0, z * 4)
			p.x += _rng.randf_range(inset, 4.0 - inset)
			p.z += _rng.randf_range(inset, 4.0 - inset)
			if maxf(absf(p.x), absf(p.z)) < EDGE:
				if _reserved(p, radius) or _rng.randf() < 0.13:
					continue
				_trunk(p, radius)
			else:
				p.y -= 2.0
			var poses := old if height > 1.0 else young
			poses.append(_place(p, Vector3(span, height, span)))
	_batch(trees[0], old, 108, true)
	_batch(trees[1], young, 108, true)

func _trunk(p: Vector3, radius: float) -> void:
	trunks.append(Vector4(p.x,0,p.z,radius))
	var body := StaticBody3D.new()
	body.position = p + Vector3.UP * 3.0
	var box := BoxShape3D.new()
	box.size = Vector3(radius * 1.7, 6.0, radius * 1.7)
	var collider := CollisionShape3D.new()
	collider.shape = box
	body.add_child(collider)
	add_child(body)
	for z in range(roundi(p.z) - 2, roundi(p.z) + 3):
		for x in range(roundi(p.x) - 2, roundi(p.x) + 3):
			var i := (z + EXTENT) * ROW + x + EXTENT
			var distance := Vector2(x - p.x, z - p.z).length()
			_shade[i] = maxf(_shade[i], 1.0 - smoothstep(radius, radius + 1.75, distance))

func _tree(bark: Material, sprays: Sprays, crown_start: int) -> ArrayMesh:
	var st := _start()
	sprays.begin()
	var p := Vector3.ZERO
	var lean := _ray() * 0.127
	var knots := PackedVector3Array()
	var phase := _rng.randf() * TAU
	for y: float in [-0.38, 0.08, 0.48, 1.24]:
		_bole(st, Vector3.UP * y, 0.55, phase)
	for j in 14:
		p.y = 2.85 + j * 2.4
		knots.append(p)
		var t := j / 13.0
		_bole(st, p, 0.015 + 0.5 * pow(1.0 - t, 0.8), phase)
		phase += _rng.randf_range(1.3, 2.8)
		if j >= crown_start:
			sprays.crown(p, (1.0 - t) * 13.0 / (14 - crown_start), phase)
		p += lean + _ray() * (0.09 + t * 0.21)
	for i in 14:
		var j := _rng.randi_range(0, 4)
		var root := knots[j].lerp(knots[j + 1], _rng.randf_range(0.35, 1.0))
		var axis := _ray() * _rng.randf_range(0.95, 3.48)
		axis.y = _rng.randf_range(-0.58, 1.48)
		_limb(st, root, axis, 0.121)
		_limb(st, root + axis * 0.52, (axis + _ray() * 1.57) * 0.41, 0.054)
	st.set_material(bark)
	return sprays.finish(st.commit())

func _bole(st: SurfaceTool, p: Vector3, radius: float, phase: float) -> void:
	const SIDES := 16
	var flare := 1.0 - smoothstep(-0.44, 1.05, p.y)
	for i in SIDES + 1:
		var angle := TAU * i / SIDES
		var n := Vector3.RIGHT.rotated(Vector3.UP, -angle)
		var ridge := sin(angle * 5.0 + phase) * 0.5 + 0.5
		var foot := flare * (0.1 + 1.26 * ridge * ridge)
		st.set_normal((n + Vector3.UP * foot).normalized())
		st.set_uv(Vector2(float(i) / SIDES, p.y))
		st.add_vertex(p + n * radius * (0.92 + 0.12 * ridge + foot))
	_vertices += SIDES + 1
	if _vertices > SIDES + 1:
		_join(st, SIDES + 1, false)

func _limb(st: SurfaceTool, root: Vector3, axis: Vector3, radius: float) -> void:
	var frame := Basis(Quaternion(Vector3.UP, axis.normalized()))
	for j in 3:
		var p := root + axis * (j * 0.5)
		if j == 2:
			p += _ray() * 0.28 + Vector3.UP * _rng.randf_range(-0.2, 0.41)
		for i in 4:
			var n := frame * Vector3.RIGHT.rotated(Vector3.UP, -TAU * i / 4)
			st.set_normal(n)
			st.set_uv(Vector2(i * 0.25, p.y))
			st.add_vertex(p + n * radius * (1.0 - j * 0.46))
		_vertices += 4
		if j > 0:
			_join(st, 4)

func _scree(corner: Vector3, rock: Mesh) -> void:
	var poses: Array[Transform3D] = []
	for i in 64:
		var center := corner + Vector3(_rng.randf() * 32, 0, _rng.randf() * 32)
		if absf(center.x) < 5 and CLIFF.has_point(Vector2(center.x, center.z)):
			continue
		var edge := maxf(absf(center.x), absf(center.z)) - EDGE
		var width := _rng.randf_range(0.067, 0.39)
		if edge > 1.0:
			width = minf(edge * 0.74, _rng.randf_range(1.5, 6.4))
		for j in 4:
			var size := Vector3(1.0, _rng.randf_range(0.34, 0.74), _rng.randf_range(0.47, 1.09))
			poses.append(_place(center + _ray() * j * minf(width, 0.44), size * width / (j + 1)))
	_batch(rock, poses, 72)

func _rock(stone: Material) -> ArrayMesh:
	var st := _start()
	for j in 3:
		var radius: float = [0.83, 1.0, 0.72][j]
		for i in 8:
			var p := Vector3.RIGHT.rotated(Vector3.UP, -i * PI / 4) * radius * _rng.randf_range(0.74, 1.24)
			p.y = j * 0.59 - 0.48 + _rng.randf_range(-0.21, 0.21)
			st.add_vertex(p)
		_vertices += 8
		if j > 0:
			_join(st, 8)
	st.add_vertex(Vector3.UP * 0.95)
	for i in 8:
		st.add_index(16 + i)
		st.add_index(16 + (i + 1) % 8)
		st.add_index(24)
	st.generate_normals()
	st.set_material(stone)
	return st.commit()

func _meadow(corner: Vector3, tuft: Mesh, fern: Mesh) -> void:
	var sedges: Array[Transform3D] = []
	var ferns: Array[Transform3D] = []
	for i in 640:
		var p := corner + Vector3(_rng.randf() * 16, -0.024, _rng.randf() * 16)
		if absf(p.x) < 5 and CLIFF.has_point(Vector2(p.x, p.z)):
			continue
		var edge := smoothstep(7.0, 12.0, p.length()) * smoothstep(1.2, 4.1, _glade(p))
		var growth := _land.get_noise_2d(p.x * 2.4, p.z * 2.4) + edge * 0.49
		if growth < _rng.randf() * 0.73 - 0.1:
			continue
		var h := (0.13 + growth * 0.53) * _rng.randf_range(0.57, 1.31) * (0.37 + edge * 0.63)
		if h > 0.32 and _rng.randf() < 0.17:
			ferns.append(_place(p, Vector3.ONE * h * 1.69))
		else:
			sedges.append(_place(p, Vector3(0.52 + h, h, 0.52 + h)))
	_batch(tuft, sedges, 41)
	_batch(fern, ferns, 49)

func _sedges() -> ArrayMesh:
	var st := _start()
	for i in 14:
		var ray := _ray()
		var foot := ray * _rng.randf_range(0.01, 0.19)
		var width := ray.cross(Vector3.UP) * _rng.randf_range(0.006, 0.015)
		var height := _rng.randf_range(0.18, 0.82)
		var knee := foot + ray * 0.035 + Vector3.UP * height * 0.64
		var tip := foot + ray * _rng.randf_range(0.11, 0.34) + Vector3.UP * height
		var shade := _rng.randf()
		for p: Vector3 in [foot - width, foot + width, knee - width * 0.62, knee + width * 0.62, tip]:
			st.set_uv(Vector2(shade, p.y))
			st.add_vertex(p)
		for index: int in [0, 1, 2, 1, 3, 2, 2, 3, 4]:
			st.add_index(i * 5 + index)
	st.set_material(_material(preload("res://primeval_sedge.gdshader")))
	return st.commit()
