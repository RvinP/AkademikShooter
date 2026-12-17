extends Node3D

const M = preload("res://masonry.gd")
const SEA := -18.0
const CENTER := Vector3(0, 0, -40)

var _rng := RandomNumberGenerator.new()
var _fleece: ImageTexture
var _flock := MeshInstance3D.new()

func _ready() -> void:
	_rng.seed = 6042
	var noise := FastNoiseLite.new()
	noise.frequency = 0.031
	var image := noise.get_seamless_image(384, 384)
	image.generate_mipmaps()
	_fleece = ImageTexture.create_from_image(image)
	_dawn()
	_clouds()
	_archipelago()
	_swifts()

func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("fleece", _fleece)
	return material

func _dawn() -> void:
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(Vector3(0.82, -0.78, -0.64))
	sun.light_color = Color("ffe5bd")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 115
	sun.shadow_normal_bias = 0.58
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky.sky_material = _material(preload("res://cloud_dawn.gdshader"))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c4dafc")
	env.ambient_light_energy = 0.62
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.fog_density = 0.0028
	env.fog_light_color = Color("d0e2f6")
	env.fog_light_energy = 0.94
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

func _clouds() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE * 1536
	sheet.subdivide_depth = 192
	sheet.subdivide_width = 192
	sheet.material = _material(preload("res://cloud_carpet.gdshader"))
	var carpet := MeshInstance3D.new()
	carpet.mesh = sheet
	carpet.position = CENTER + Vector3.UP * SEA
	carpet.extra_cull_margin = 8.0
	carpet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(carpet)
	var puffs := MultiMesh.new()
	puffs.transform_format = MultiMesh.TRANSFORM_3D
	puffs.mesh = QuadMesh.new()
	const BANKS := 38
	const LOBES := 9
	puffs.instance_count = BANKS * LOBES
	for i in BANKS:
		var ray := Vector3.FORWARD.rotated(Vector3.UP, i * 2.4)
		var distance := 535.0 - i * 9.0
		var center := CENTER + ray * distance
		var width := distance * _rng.randf_range(0.19, 0.32)
		var height := width * _rng.randf_range(0.28, 1.6) * (1.0 if ray.z > -0.59 else 0.29)
		height *= smoothstep(188.0, 318.0, distance)
		for j in LOBES:
			var t := (j - 4) * 0.24
			var pos := center + ray.cross(Vector3.UP) * t * width
			pos.y = (1.0 - t * t) * height * _rng.randf_range(0.17, 1.0) - 7.0
			var size := width * _rng.randf_range(0.78, 1.63)
			var scale_y := size * _rng.randf_range(0.4, 0.87)
			puffs.set_instance_transform(i * LOBES + j, Transform3D(Basis.from_scale(Vector3(size, scale_y, 1)), pos))
	var banks := MultiMeshInstance3D.new()
	banks.multimesh = puffs
	banks.material_override = _material(preload("res://cloud_banks.gdshader"))
	banks.material_override.render_priority = Material.RENDER_PRIORITY_MIN
	banks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(banks)

func _archipelago() -> void:
	var stone := M.new()
	var cliffs := Node3D.new()
	add_child(cliffs)
	var falls := QuadMesh.new()
	falls.subdivide_depth = 36
	falls.material = _material(preload("res://cloud_falls.gdshader"))
	for island: Vector4 in [Vector4(-172, 37, -158, 27), Vector4(134, 53, -144, 25),
			Vector4(101, 23, -246, 14), Vector4(-223, 96, -95, 15), Vector4(222, 94, -37, 37),
			Vector4(-154, 58, 102, 22), Vector4(97, 44, 138, 21), Vector4(-78, 103, 238, 39)]:
		var center := Vector3(island.x, island.y, island.z)
		var radius := island.w
		var yaw := atan2(CENTER.x - center.x, CENTER.z - center.z) + _rng.randf_range(-0.56, 0.56)
		stone.at(cliffs, center, yaw)
		_island(stone, radius)
		var curtain := MeshInstance3D.new()
		curtain.mesh = falls
		curtain.rotation.y = yaw
		curtain.scale = Vector3(radius * 0.54, center.y - SEA, 1)
		curtain.position = center + curtain.basis.z * radius * 0.78 + Vector3.DOWN * curtain.scale.y * 0.5
		curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(curtain)
	stone.finish()
	stone.free()
	for mesh: MultiMeshInstance3D in cliffs.get_children():
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _island(m: M, r: float) -> void:
	var inverted := Basis(Vector3.RIGHT, PI)
	m.put(Vector3.DOWN * 0.8 * r, Vector3(1.95, 1.54, 1.65) * r, 0x58526a, M.STONE, M.SPIRE, inverted)
	m.put(Vector3.DOWN * 0.08 * r, Vector3(2.06, 0.35, 1.73) * r, 0x85b44f, M.STONE, M.BALL)
	for i in 16:
		var rim := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 16) * Vector3(0.77, 0, 0.61) * r
		var drop := r * _rng.randf_range(0.29, 1.05)
		var width := r * _rng.randf_range(0.29, 0.56)
		var rock: int = [0x514562, 0x706075, 0x956f69][i % 3]
		m.put(rim + Vector3.DOWN * (drop * 0.5 + 0.06 * r), Vector3(width, drop, width), rock, M.STONE, M.SPIRE, inverted)
		m.put(rim + Vector3.DOWN * 0.06 * r, Vector3(width, width * 0.57, width), 0x658e4a, M.STONE, M.BALL)
		if rim.z > r * 0.4:
			continue
		var h := _rng.randf_range(0.12, 0.46) * r
		var tip := rim * 0.82 + Vector3.UP * h
		m.beam(rim * 0.89, tip, 0.036 * r, 0x68434a, M.STONE)
		m.put(tip, Vector3(0.42, 1.29, 0.42) * h, 0x216d59 if i % 2 else 0x3d8861, M.STONE, M.BALL)
	var crown := Vector3(_rng.randf_range(-0.43, 0.43), 0.5, -0.14) * r
	m.beam(crown * 0.29 - Vector3.UP * r * 0.11, crown, 0.105 * r, 0x72424b, M.STONE)
	var blossom := 0xffb345 if _rng.randf() > 0.5 else 0xe87d88
	for i in 11:
		var bough := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * _rng.randf_range(0.06, 0.34)
		bough.y = 0.27 - bough.length() * 0.76 + _rng.randf_range(-0.09, 0.09)
		var size := Vector3(0.43, 0.32, 0.42) * r * _rng.randf_range(0.72, 1.2)
		m.put(crown + bough * r, size, blossom, M.STONE, M.BALL)

func _swifts() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wing := PackedVector3Array([Vector3(0, 0, -1.6), Vector3(0, 0, 1.18),
		Vector3(1.46, 0.53, 0.67), Vector3(1.46, 0.53, 0.67), Vector3(0, 0, -0.44), Vector3(3.43, 0, -0.67)])
	for i in 13:
		var side := 1 if i % 2 else -1
		var pos := Vector3(38 + side * i * 2.45 + _rng.randfn(), _rng.randfn() * 2, -i * 2.2)
		var phase := _rng.randf() * TAU
		for sign_x: int in [-1, 1]:
			for p in wing:
				st.set_uv(Vector2(p.x / 3.43, phase))
				st.add_vertex(pos + p * Vector3(sign_x, 1, 1))
	var feathers := ShaderMaterial.new()
	feathers.shader = preload("res://cloud_swifts.gdshader")
	_flock.material_override = feathers
	_flock.mesh = st.commit()
	_flock.position = Vector3(-120, 75, -217)
	_flock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flock.extra_cull_margin = 3.0
	add_child(_flock)

func _process(delta: float) -> void:
	_flock.rotate_y(-0.21 * delta)
