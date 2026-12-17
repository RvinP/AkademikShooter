extends Node3D

const M = preload("res://masonry.gd")
const START := Vector3(0, 0, 45)
const BOUNDS := Rect2(-54, -54, 108, 108)
const CEILING := 220.0
const STEEL := 0x343b3c
const RUST := 0x863e26
const ASH := 0x746e64
const SIGNAL := 0xff4c20
const SUN := Vector3(-18, 176, 0)

var m: M
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 1980
	m = M.new()
	_dawn()
	_quay()
	var city := Node3D.new()
	add_child(city)
	for i in 4:
		var yaw := i * PI / 2
		_fence(yaw, i == 0)
		if i != 0:
			_cargo(yaw)
		_ruins(city, yaw, i == 0)
	_crane(city, Vector3(-60, 0, -67), -0.22, RUST, 27)
	_crane(city, Vector3(62, 0, -71), PI - 0.37, 0xbf792d, 34)
	_crane(city, Vector3(-79, 0, 27), 1.24, 0x557672, 30)
	_wreck(city)
	_gantry()
	m.finish()
	m.free()
	for mesh: MultiMeshInstance3D in city.find_children("*", "MultiMeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _dawn() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = SUN
	sun.light_color = Color("ffc083")
	sun.light_energy = 1.65
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 300
	sun.shadow_normal_bias = 0.72
	add_child(sun)
	var dawn := ShaderMaterial.new()
	dawn.shader = preload("res://titan_dawn.gdshader")
	dawn.set_shader_parameter("harbor", preload("res://art/eclipse.png"))
	dawn.set_shader_parameter("sun", sun.basis.z)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky.sky_material = dawn
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("aec7dc")
	env.ambient_light_energy = 0.34
	env.fog_enabled = true
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.0
	env.fog_light_color = Color("bcb0a0")
	env.fog_light_energy = 0.61
	env.fog_sun_scatter = 0.36
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var soot := ParticleProcessMaterial.new()
	soot.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	soot.emission_box_extents = Vector3(66, 10, 58)
	soot.direction = Vector3(1, -0.6, 0)
	soot.spread = 24
	soot.initial_velocity_min = 1.5
	soot.initial_velocity_max = 3.2
	soot.gravity = Vector3(0, -0.24, 0)
	soot.scale_min = 0.4
	soot.scale_max = 1.6
	var flakes := BoxMesh.new()
	flakes.size = Vector3(0.062, 0.025, 0.048)
	var ash := GPUParticles3D.new()
	ash.process_material = soot
	ash.draw_pass_1 = flakes
	ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ash.position = Vector3(-9, 15, 0)
	ash.visibility_aabb = AABB(Vector3(-66, -16, -66), Vector3(150, 28, 132))
	ash.amount = 1400
	ash.lifetime = 9
	ash.preprocess = 7
	ash.fixed_fps = 20
	add_child(ash)

func _solid(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.position = center
	collision.shape = box
	body.add_child(collision)

func _quay() -> void:
	var body := StaticBody3D.new()
	add_child(body)
	_solid(body, Vector3.DOWN * 0.5, Vector3(108, 1, 108))
	var height := CEILING + 1.8
	_solid(body, Vector3.UP * (height + 0.5), Vector3(108, 1, 108))
	for side: int in [-1, 1]:
		_solid(body, Vector3(55 * side, height / 2, 0), Vector3(2, height, 112))
		_solid(body, Vector3(0, height / 2, 55 * side), Vector3(108, height, 2))
	var noise := FastNoiseLite.new()
	noise.frequency = 0.025
	var image := noise.get_seamless_image(512, 512)
	image.generate_mipmaps()
	var patina := ImageTexture.create_from_image(image)
	for water in [false, true]:
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://titan_quay.gdshader")
		surface.set_shader_parameter("patina", patina)
		surface.set_shader_parameter("water", water)
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * (3600 if water else 108)
		plane.material = surface
		var mesh := MeshInstance3D.new()
		mesh.mesh = plane
		mesh.position.y = -0.6 if water else 0.0
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh)
	m.at(self)
	for i in 86:
		var center := Vector3(_rng.randf_range(-51, 51), 0, _rng.randf_range(-51, 51))
		for j in 9:
			var chip := center + Vector3(_rng.randfn(), 0, _rng.randfn())
			var size := Vector3(_rng.randf_range(0.08, 0.56), _rng.randf_range(0.02, 0.08), 0.14)
			var turn := Basis(Vector3.UP, _rng.randf() * PI) * Basis(Vector3.RIGHT, _rng.randf_range(-0.2, 0.2))
			m.put(chip, size, [ASH, STEEL, 0x544e45, RUST][j % 4], M.STONE, M.BOX, turn)

func _fence(yaw: float, seaward: bool) -> void:
	m.at(self, Vector3.FORWARD.rotated(Vector3.UP, yaw) * 54, yaw)
	var curb := 0.58 if seaward else 1.7
	m.put(Vector3(0, curb * 0.5 - 0.5, -0.61), Vector3(108, curb + 1, 1.12), 0x4d5150)
	for i in 36:
		var x := i * 3.0 - 52.5
		var h := curb + _rng.randf_range(0.0, 0.18 if seaward else 0.92)
		m.put(Vector3(x, h * 0.5, -0.52), Vector3(2.94, h, 1.03), ASH if i % 3 else 0x625e56)
		m.put(Vector3(x, h + 0.02, -0.49), Vector3(2.91, 0.15, 1.08), STEEL, M.COPPER, M.BOX, Basis(Vector3.BACK, _rng.randf_range(-0.048, 0.048)))
		if not seaward and i % 3 == 0:
			for j in 4:
				var rebar := Vector3(x - 0.6 + j * 0.4, h, -0.46)
				m.beam(rebar, rebar + Vector3(_rng.randf_range(-0.42, 0.42), _rng.randf_range(0.4, 1.9), 0), 0.054, RUST)
	for i in 10:
		var foot := Vector3(i * 12 - 54, 0, -0.4)
		m.put(foot + Vector3.UP * 11, Vector3(0.55, 22, 0.55), STEEL, M.COPPER)
		for y in [2.4, 21.8]:
			m.put(foot + Vector3.UP * y, Vector3(0.7, 0.72, 0.7), RUST, M.COPPER)
			m.put(foot + Vector3.UP * (y + 0.41), Vector3(0.46, 0.17, 0.47), SIGNAL, M.GLOW)
		if i < 9:
			for s: int in [-1, 1]:
				var anchor := foot + Vector3(6 + 6 * s, 21.9, 0)
				m.beam(anchor, anchor - Vector3(s * 6, 1.7, 0), 0.105, STEEL)
				m.beam(anchor, anchor - Vector3(s * 12, 20.7, 0), 0.047, STEEL)
	for i in 14:
		m.put(Vector3(0, 1.1 + i * 1.6, -0.36), Vector3(108, 0.045, 0.045), STEEL, M.COPPER)

func _cargo(yaw: float) -> void:
	m.at(self, Vector3.FORWARD.rotated(Vector3.UP, yaw) * 58, yaw)
	m.put(Vector3(0, -0.58, 0), Vector3(110, 1, 7), ASH)
	for bay in 9:
		for layer in _rng.randi_range(1, 4):
			var paint: int = [0x345054, RUST, 0x8e7448, 0x47535d][_rng.randi() % 4]
			var center := Vector3(12 * bay - 48, 1.24 + 2.61 * layer, _rng.randf_range(-0.36, 0.36))
			m.put(center, Vector3(11.9, 2.6, 2.5), paint, M.COPPER)
			for i in 23:
				m.put(center + Vector3(i * 0.5 - 5.5, 0, 1.27), Vector3(0.23, 2.29, 0.085), paint, M.COPPER)
			for s: int in [-1, 1]:
				m.put(center + Vector3(5.78 * s, 0, 1.29), Vector3(0.18, 2.58, 0.16), STEEL)

func _crane(city: Node3D, base: Vector3, yaw: float, paint: int, height: float) -> void:
	m.at(city, base, yaw)
	var pivot := Vector3.UP * height
	m.put(Vector3.ZERO, Vector3(19, 2, 15), ASH)
	m.put(pivot, Vector3(16, 2.2, 8), STEEL, M.COPPER)
	m.put(pivot - Vector3.UP * 2, Vector3(7, 3, 7), paint, M.COPPER, M.DRUM)
	m.put(pivot + Vector3(-5, 3, 0), Vector3(9, 5, 6), paint, M.COPPER)
	m.put(pivot + Vector3(5, 3, 0), Vector3(4, 5, 5), 0xbdac85)
	m.put(pivot + Vector3(5, 3.8, 0), Vector3(4.2, 1.8, 5.18), 0x273337, M.GLASS)
	var head := pivot + Vector3(-3, 15, 0)
	var tip := pivot + Vector3(35, 18, 0)
	var hook := tip - Vector3.UP * (height * 0.78)
	for s: int in [-1, 1]:
		var foot := Vector3(7 * s, 0, 0)
		var shoulder := pivot + Vector3(2.7 * s, -3, 0)
		for z: int in [-3, 3]:
			var side := Vector3.BACK * z
			m.beam(foot + side, shoulder + side, 1.6, paint)
			m.beam(foot + side, pivot - Vector3(2.7 * s, 3, 0) + side, 0.52, STEEL)
			m.beam(pivot + Vector3(7 * s, 1, z), head + side * 0.6, 0.74, paint)
		m.beam(foot + Vector3.BACK * 3, shoulder - Vector3.BACK * 3, 0.5, STEEL)
		var edge := Vector3.BACK * s * 1.42
		var start := pivot + Vector3(3, 1, 0) + edge
		var end := tip + edge
		m.beam(head + edge, end, 0.16, STEEL)
		m.beam(end, hook + edge * 0.33, 0.095, STEEL)
		m.beam(start, end, 0.52, paint)
		m.beam(start + Vector3.UP * 4, end + Vector3.UP, 0.42, paint)
		var prev := start
		for i in range(1, 15):
			var t := i / 14.0
			var point := start.lerp(end, t) + Vector3.UP * (4 - 3 * t) * (i % 2)
			m.beam(prev, point, 0.27, paint)
			prev = point
	m.put(tip, Vector3(1.7, 2.3, 3.7), paint)
	m.put(tip + Vector3.UP * 1.46, Vector3.ONE * 0.67, SIGNAL, M.GLOW)
	m.put(hook, Vector3(1.5, 1.9, 1.5), STEEL)
	m.put(hook - Vector3.UP * 1.93, Vector3(1, 1, 0.55), RUST, M.COPPER, M.ARCH, Basis(Vector3.BACK, PI))
	m.beam(hook, hook + Vector3(-0.88, -2, 0), 0.37, STEEL)

func _wreck(city: Node3D) -> void:
	var stern := Node3D.new()
	stern.position = Vector3(-18, 0, -75)
	stern.rotation = Vector3(0.25, -0.19, -0.24)
	city.add_child(stern)
	m.at(stern)
	m.put(Vector3(4, -2, 0), Vector3(49, 11, 12), STEEL, M.COPPER)
	m.put(Vector3(4, -6, 0), Vector3(49.2, 5, 12.2), RUST)
	m.put(Vector3(-10, 6, 0), Vector3(12, 6, 10), 0xb4a690)
	m.put(Vector3(-8, 10, 0), Vector3(15, 3, 12), 0xb4a690)
	m.put(Vector3(-8, 10, 0), Vector3(15.2, 1.6, 12.2), 0x13181a)
	for i in 9:
		m.put(Vector3(-15 + 1.73 * i, 10, 6.1), Vector3(0.19, 2, 0.16), ASH)
	for i in 12:
		m.disc(Vector3(-18 + 2.45 * i, 2, 6), 0.82, 0.2, 0x090d11)
	var mast := Vector3(-12, 21, 0)
	m.beam(Vector3(-12, 11, 0), mast, 0.46, STEEL)
	m.beam(mast, Vector3(14, 3, 0), 0.09, STEEL)
	m.beam(mast - Vector3(3, 3, 0), mast + Vector3(3, -3, 0), 0.29, STEEL)
	m.put(mast, Vector3.ONE * 0.47, SIGNAL, M.GLOW)

func _gantry() -> void:
	m.at(self, Vector3(0, 0, 62), PI)
	for s: int in [-1, 1]:
		for z: int in [-3, 3]:
			m.beam(Vector3(41 * s, -1, z), Vector3(30 * s, 24, z), 2.4, RUST)
			m.beam(Vector3(35 * s, -1, z), Vector3(30 * s, 24, z), 1.6, RUST)
		m.put(Vector3(s * 38, 0, 0), Vector3(12, 3, 11), STEEL)
	m.put(Vector3(0, 24, 0), Vector3(89, 5, 9), RUST, M.COPPER)
	for y in [21.5, 26.5]:
		m.put(Vector3(0, y, 0), Vector3(90, 0.6, 10), STEEL)
	var sign := Label3D.new()
	sign.text = "STOCZNIA   PÓŁNOCNA     /     DOK   04"
	sign.modulate = Color("f6d69d")
	sign.position = Vector3(0, 24, 57.4)
	sign.rotation.y = PI
	sign.font_size = 128
	sign.pixel_size = 0.029
	sign.double_sided = false
	sign.outline_size = 0
	add_child(sign)

func _ruins(city: Node3D, yaw: float, seaward: bool) -> void:
	var distance := 570 if seaward else 88
	m.at(city, Vector3.FORWARD.rotated(Vector3.UP, yaw) * distance, yaw)
	for block in range(-5, 6):
		var x := block * (47 if seaward else 15)
		var z := _rng.randf_range(-33, 0)
		var floors := _rng.randi_range(4, 11)
		if block % 4 == 1:
			var chimney := Vector3(x + 9, 26, z - 7)
			m.put(chimney, Vector3(4, 58, 4), RUST, M.STONE, M.DRUM)
			for y in [12, 18, 24]:
				m.put(chimney + Vector3.UP * y, Vector3(4.1, 3, 4.1), ASH, M.STONE, M.DRUM)
			m.put(chimney + Vector3.UP * 29, Vector3(1, 1, 1), SIGNAL, M.GLOW)
		for bay in 4:
			var height := (floors - _rng.randi_range(0, 3)) * 3.6
			var foot := Vector3(x + 3.55 * bay, 0, z)
			m.put(foot + Vector3.UP * (height * 0.5 - 1), Vector3(3.55, height + 2, 12), 0x494848 if block % 2 else 0x605850)
			for level in range(1, ceili(height / 3.6)):
				var fire := _rng.randf() < 0.061
				m.put(foot + Vector3(0, level * 3.6 - 1.6, 6), Vector3(2.6, 2.2, 0.2), 0xff701d if fire else 0x11151a, M.GLOW if fire else M.STONE)
			var roof := foot + Vector3.UP * height
			m.put(roof, Vector3(4, 0.65, 12.5), ASH, M.STONE, M.BOX, Basis(Vector3.BACK, _rng.randf_range(-0.46, 0.46)))
			for s: int in [-1, 1]:
				m.beam(roof + Vector3(s, -0.8, 5), roof + Vector3(s * 1.45, _rng.randf_range(1, 5), 5), 0.22, STEEL)
