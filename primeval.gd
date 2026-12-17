extends Node3D

const SUN := Vector3(-0.34, 0.285, -1.0)
const SECTORS := 8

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
	_valley()
	_mist()
	_woodland()
	_scree()
	_meadow()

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
	env.ambient_light_color = Color("d6dfe8")
	env.ambient_light_energy = 0.59
	env.fog_enabled = true
	env.fog_light_color = Color("b8bdbe")
	env.fog_light_energy = 0.91
	env.fog_sky_affect = 0.04
	env.fog_density = 0.016
	env.fog_height = 1.5
	env.fog_height_density = 0.022
	env.fog_sun_scatter = 0.16
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(-SUN)
	sun.light_color = Color("fff2dd")
	sun.light_energy = 1.68
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 43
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
	var edge := maxf(absf(p.x), absf(p.z)) - 14.0
	if edge <= 0.0:
		return 0.0
	var bank := 0.48 + _land.get_noise_2d(p.x, p.z)
	return minf(edge * 0.21, 4.7) * bank

func _valley() -> void:
	var earth := _start()
	earth.set_uv(Vector2.ZERO)
	for z in range(-72, 73):
		for x in range(-72, 73):
			var p := Vector3(x, 0, z) * 0.5
			var stretch := (p.abs() - Vector3.ONE * 17.0).max(Vector3.ZERO)
			p += p.sign() * stretch * stretch * 0.13
			p.y = _height(p)
			earth.add_vertex(p)
		_vertices += 145
		if z > -72:
			_join(earth, 145, false)
	earth.set_uv(Vector2.RIGHT)
	_crags(earth, 53.0, 14.0)
	_crags(earth, 83.0, 29.0)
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
	for radius: float in [32.0, 21.0]:
		for y: float in [-1.0, 5.0]:
			for i in 48:
				var p := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 48) * radius
				st.add_vertex(p + Vector3.UP * y)
			_vertices += 48
		_join(st, 48)
	var banks := MeshInstance3D.new()
	banks.mesh = st.commit()
	banks.material_override = _material(preload("res://primeval_mist.gdshader"))
	banks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(banks)

func _batch(mesh: Mesh, poses: Array[Transform3D], shadows: bool) -> void:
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
	if not shadows:
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(group)

func _place(p: Vector3, size: Vector3) -> Transform3D:
	p.y += _height(p)
	return Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), p).scaled_local(size)

func _ray() -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, TAU * _rng.randf())

func _woodland() -> void:
	var bark := _material(preload("res://primeval_bark.gdshader"))
	for kind in 6:
		var shrub := kind >= 4
		var mesh := _tree(bark, shrub)
		for sector in SECTORS:
			var poses: Array[Transform3D] = []
			for i in (9 if shrub else 6):
				var ray := Vector3.FORWARD.rotated(Vector3.UP, TAU * (sector + _rng.randf()) / SECTORS)
				var edge := 14.7 / maxf(absf(ray.x), absf(ray.z))
				var p := ray * (edge + pow(_rng.randf(), 1.6) * (9.0 if shrub else 29.0))
				if p.z < 0 and absf(p.x / p.z - 0.14) < 0.39 and _rng.randf() < 0.88:
					continue
				var height := _rng.randf_range(0.55, 1.32)
				var span := height * _rng.randf_range(0.71, 1.39)
				poses.append(_place(p, Vector3(span, height, span)))
			_batch(mesh, poses, true)

func _tree(bark: Material, shrub: bool) -> ArrayMesh:
	var st := _start()
	var p := Vector3.DOWN * 0.32
	if shrub:
		for i in 7:
			_limb(st, p, (_ray() * 0.77 + Vector3.UP) * _rng.randf_range(0.18, 0.49), 0.033, 1)
	else:
		var lean := _ray() * _rng.randf_range(0.04, 0.17)
		var angle := _rng.randf() * TAU
		var knots := PackedVector3Array()
		for j in 15:
			knots.append(p)
			var radius := 0.018 + 0.205 * pow(1.0 - j / 14.0, 0.78)
			_ring(st, p, Vector3.UP, radius * (1.86 if j == 0 else 1.0), 10)
			if j > 0:
				_join(st, 10)
			p += Vector3.UP + lean + _ray() * (0.075 + j * 0.012)
			lean = lean.lerp(_ray() * 0.32, 0.18)
		for j in range(3, 15):
			var origin := knots[j]
			angle += _rng.randf_range(1.7, 3.05)
			var axis := Vector3.RIGHT.rotated(Vector3.UP, angle) * (1.0 - j * 0.037)
			axis.y = _rng.randf_range(0.24, 0.77)
			_limb(st, origin, axis * _rng.randf_range(0.62, 1.09), 0.083 - j * 0.004, 2)
	st.set_material(bark)
	return st.commit()

func _ring(st: SurfaceTool, p: Vector3, axis: Vector3, radius: float, sides: int) -> void:
	var frame := Basis(Quaternion(Vector3.UP, axis.normalized()))
	st.set_uv(Vector2(radius, p.y))
	for i in sides:
		var n := frame * Vector3.RIGHT.rotated(Vector3.UP, -TAU * i / sides)
		st.set_normal(n)
		st.add_vertex(p + n * radius)
	_vertices += sides

func _limb(st: SurfaceTool, root: Vector3, step: Vector3, radius: float, depth: int) -> void:
	var count := 3 + depth
	var sides := 5 if depth == 2 else 3
	var p := root
	var forks := PackedVector3Array()
	for i in count + 1:
		if i >= 2 and depth > 0:
			forks.append(p)
		_ring(st, p, step, lerpf(radius, radius * 0.14, float(i) / count), sides)
		if i > 0:
			_join(st, sides)
		step += (_ray() * 0.34 + Vector3.UP * _rng.randf_range(-0.28, 0.33)) * step.length()
		p += step
	if depth == 0:
		return
	for fork in forks:
		var shoot := (step.normalized() * 0.69 + _ray() * 0.61 + Vector3.UP * _rng.randf_range(-0.51, 0.62)).normalized()
		_limb(st, fork, shoot * step.length() * _rng.randf_range(0.37, 0.63), radius * 0.37, depth - 1)

func _scree() -> void:
	var stone := _material(preload("res://primeval_earth.gdshader"))
	stone.set_shader_parameter("stone", true)
	for kind in 3:
		var mesh := _rock(stone)
		for sector in SECTORS:
			var poses: Array[Transform3D] = []
			for i in 25:
				var ray := Vector3.FORWARD.rotated(Vector3.UP, TAU * (sector + _rng.randf()) / SECTORS)
				var center := ray * _rng.randf_range(1.5, 28.0)
				var outside := maxf(absf(center.x), absf(center.z)) > 16.3
				var width := _rng.randf_range(0.32, 1.92) if outside else _rng.randf_range(0.035, 0.16)
				for j in 5:
					var size := Vector3(1.0, _rng.randf_range(0.37, 0.91), _rng.randf_range(0.47, 1.09))
					poses.append(_place(center + _ray() * j * minf(width, 0.44), size * width / (j + 1)))
			_batch(mesh, poses, true)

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

func _meadow() -> void:
	var tuft := _sedges()
	for x in range(-24, 24, 8):
		for z in range(-24, 24, 8):
			var poses: Array[Transform3D] = []
			for i in 510:
				var p := Vector3(x + _rng.randf() * 8, -0.024, z + _rng.randf() * 8)
				var edge := smoothstep(7.0, 17.0, p.length())
				var growth := _land.get_noise_2d(p.x * 2.4, p.z * 2.4) + edge * 0.55
				if growth < _rng.randf() * 0.68 - 0.14:
					continue
				var h := (0.16 + growth * 0.55) * _rng.randf_range(0.57, 1.31)
				poses.append(_place(p, Vector3(0.52 + h, h, 0.52 + h)))
			_batch(tuft, poses, false)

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
