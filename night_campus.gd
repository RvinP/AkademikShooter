extends "res://campus.gd"

var _city := Node3D.new()

func _ready() -> void:
	super()
	for mesh: MultiMeshInstance3D in _city.get_children():
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _daylight() -> void:
	super()
	var env: Environment = find_children("*", "WorldEnvironment", false, false)[0].environment
	var sky: ProceduralSkyMaterial = env.sky.sky_material
	sky.sky_top_color = Color("101332")
	sky.sky_horizon_color = Color("ed784c")
	sky.sky_curve = 0.18
	env.ambient_light_color = Color("9bb9eb")
	env.ambient_light_energy = 0.39
	env.fog_light_color = Color("886887")
	env.fog_density = 0.016
	env.fog_light_energy = 0.45
	var sun: DirectionalLight3D = find_children("*", "DirectionalLight3D", false, false)[0]
	sun.rotation_degrees = Vector3(-18, 147, 0)
	sun.light_color = Color("ff9965")
	sun.light_energy = 0.76

func _forecourt(facade: Frontage) -> void:
	_solid(Vector3(0, -0.1, 11.5), Vector3(48, 0.2, 55))
	facade.build(m, true)
	for side: int in [-1, 1]:
		var end := Vector3(side * 24, 5.3, 6.5)
		var size := Vector3(1.6, 10.6, 1)
		_solid(end, size)
		m.at(self)
		m.put(end, size, M.RED, M.BRICK)
		_solid(Vector3(side * 21.1, 5.3, 7.26), Vector3(4.2, 10.6, 0.52))
		_wall(Vector3(side * 24.4, 0, 23), -side * PI / 2, 32)
		for point in [Vector3(side * 13, 5, 3.2), Vector3(side * 21, 4, 22)]:
			var light := OmniLight3D.new()
			light.position = point
			light.light_color = Color("ffa56a") if point.z < 10 else Color("94b9ef")
			light.light_energy = 4.0
			light.omni_range = 12.5
			facade.add_child(light)
	_wall(Vector3(0, 0, 39.4), PI, 49.6)
	_monument(Vector3(-16.8, 0, 17), 3.2, 0x53ffed, true)
	_monument(Vector3(16.4, 0, 23), 5.6, 0xffb444, false)
	_solid(Vector3(0, 12, 6.87), Vector3(49.6, 2.8, 1.74))
	_solid(Vector3(0, 12, -16.5), Vector3(22, 2.8, 1))
	for side: int in [-1, 1]:
		var roof := _solid(Vector3(side * 5.01, 12.27, -5), Vector3(10.54, 0.1, 22.12))
		roof.rotation.z = -side * atan(0.32)
	_skyline()

func _skyline() -> void:
	add_child(_city)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1904
	var center := Vector3(0, 0, 12)
	m.at(_city, center)
	m.put(Vector3.DOWN, Vector3(180, 1.8, 180), 0x191925)
	var plumes := MultiMesh.new()
	plumes.transform_format = MultiMesh.TRANSFORM_3D
	plumes.mesh = QuadMesh.new()
	plumes.instance_count = 8
	for i in 32:
		var yaw := TAU * i / 32
		var radial := Vector3.BACK.rotated(Vector3.UP, yaw)
		var rear := center + radial * 75
		var height := rng.randf_range(24, 54)
		m.at(_city, rear, yaw + PI)
		m.put(Vector3.UP * height * 0.5, Vector3(14, height, 12), 0x191824)
		m.put(Vector3(2, height, 0), Vector3(6, 8, 6), 0x272434)
		m.put(Vector3(2, height + 6, 0), Vector3(0.2, 6, 0.2), M.IRON)
		m.put(Vector3(2, height + 9, 0), Vector3.ONE * 0.55, 0xf02a21, M.GLOW)
		var base := center + radial * rng.randf_range(46, 60)
		m.at(_city, base, yaw + PI)
		var floors := rng.randi_range(5, 12)
		var ruin := rng.randi_range(0, 3)
		for bay in 4:
			var x := (bay - 1.5) * 2.4
			var levels := floors - (3 if bay == ruin else rng.randi_range(0, 1))
			var top := Vector3(x, levels * 3, 0)
			m.put(top * Vector3(1, 0.5, 1), Vector3(2.4, top.y, 8), 0x383440 if i % 2 else 0x252739)
			for j in levels:
				var lit := rng.randf() < 0.2
				var tint := (0xffb463 if j % 3 else 0xef5923) if lit else 0x0d111b
				m.put(Vector3(x, 1.6 + j * 3, 4), Vector3(1.45, 1.65, 0.12), tint, M.GLOW if lit else M.STONE)
			var break_at := top + Vector3(0, 0, 3.5)
			m.put(break_at, Vector3(2.8, 0.4, 3), 0x584e51, M.STONE, M.BOX, Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5)))
			for s in [-1, 1]:
				m.beam(break_at + Vector3.RIGHT * s, break_at + Vector3(s * 1.23, rng.randf_range(1, 4), 0), 0.13, M.IRON)
			if bay == ruin and i % 4 == 0:
				m.put(break_at, Vector3(2.4, 1.4, 1.6), 0xff5517, M.GLOW, M.BALL)
				var fire := base + break_at.rotated(Vector3.UP, yaw + PI)
				var plume := Transform3D(Basis(Vector3.UP, yaw + PI), fire + Vector3.UP * 13)
				plumes.set_instance_transform(i >> 2, plume.scaled_local(Vector3(20, 26, 1)))
	var smoke := MultiMeshInstance3D.new()
	smoke.multimesh = plumes
	var haze := ShaderMaterial.new()
	haze.shader = Shader.new()
	haze.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
	float h = 1.0 - UV.y;
	float x = UV.x - 0.5 - h * 0.23 + h * 0.065 * sin(h * 23.0);
	float width = 0.04 + h * (0.32 + 0.05 * sin(h * 51.0));
	float cloud = 1.0 - smoothstep(0.0, width, abs(x));
	ALBEDO = mix(vec3(1.0, 0.14, 0.02), vec3(0.065, 0.052, 0.092), smoothstep(0.0, 0.21, h));
	ALPHA = cloud * (1.0 - h * h);
}
"""
	smoke.material_override = haze
	_city.add_child(smoke)

func _wall(foot: Vector3, yaw: float, length: float) -> void:
	_solid(foot + Vector3.UP * 9, Vector3(length, 18, 0.8), yaw)
	m.at(self, foot, yaw)
	m.put(Vector3(0, 0.9, 0), Vector3(length, 1.8, 0.68), M.RED, M.BRICK)
	for y in [0.12, 1.68]:
		m.put(Vector3(0, y, 0), Vector3(length, 0.24, 0.8), M.SAND)
	var bays := roundi(length / 8)
	for i in bays + 1:
		var x := length * (float(i) / bays - 0.5)
		m.put(Vector3(x, 9.9, 0), Vector3(0.23, 16.2, 0.23), M.IRON, M.COPPER)
		if i < bays:
			for j in 3:
				var anchor := Vector3(x, 1.8 + j * 5.4, 0)
				m.beam(anchor, anchor + Vector3(length / bays, 5.4, 0), 0.055, M.IRON)
				m.beam(anchor + Vector3.UP * 5.4, anchor + Vector3.RIGHT * length / bays, 0.055, M.IRON)
	for i in range(1, 19):
		m.put(Vector3(0, 1.8 + i * 0.9, 0), Vector3(length, 0.038, 0.038), M.IRON)
	for i in bays:
		var post := Vector3(i * 8 + 4 - bays * 4, 0, 0)
		m.put(post + Vector3.UP, Vector3(0.76, 2, 0.76), M.CREAM)
		m.put(post + Vector3.UP * 2, Vector3(0.94, 0.15, 0.8), M.PATINA, M.COPPER)
		m.put(post + Vector3.UP * 2.38, Vector3.ONE * 0.64, M.LAMP, M.GLOW, M.BALL)
		m.put(post + Vector3.UP * 2.71, Vector3(0.84, 0.32, 0.84), M.IRON, M.COPPER, M.SPIRE)

func _monument(foot: Vector3, depth: float, glow: int, planet: bool) -> void:
	var plinth := _solid(foot + Vector3.UP * 1.4, Vector3(3.2, 2.8, depth))
	m.at(self, foot)
	m.put(Vector3.UP * 1.4, Vector3(3.1, 2.8, depth - 0.1), M.RED, M.BRICK)
	for y in [0.17, 2.63]:
		m.put(Vector3.UP * y, Vector3(3.2, 0.34, depth), M.SAND)
		m.put(Vector3.UP * y, Vector3(3.22, 0.054, depth + 0.02), glow, M.GLOW)
	m.put(Vector3.UP * 3, Vector3(2.6, 0.4, 2.6), M.PATINA, M.COPPER, M.DRUM)
	var hub := Vector3.UP * 4.65
	if planet:
		_solid(foot + hub, Vector3.ONE * 1.48)
		m.put(hub, Vector3.ONE * 1.48, glow, M.GLOW, M.BALL)
		for i in 3:
			var orbit := Basis(Vector3.UP, i * PI / 3) * Basis(Vector3.RIGHT, 0.6)
			for half in 2:
				m.put(hub, Vector3(1.7, 1.7, 0.1), M.GOLD, M.COPPER, M.ARCH, orbit * Basis(Vector3.BACK, half * PI))
	else:
		_solid(foot + Vector3.UP * 5.23, Vector3(1.38, 4.86, 1.38))
		for side: int in [-1, 1]:
			_solid(foot + Vector3(0, 4.14, side * 1.67), Vector3(1, 2.68, 1))
			m.put(Vector3(0, 4.5, side * 1.67), Vector3(1.78, 3.4, 1.78), M.PATINA, M.COPPER, M.SPIRE)
		m.put(hub, Vector3(1.38, 2.9, 1.38), glow, M.GLOW, M.DRUM)
		m.put(Vector3.UP * 6.1, Vector3(1.8, 0.32, 1.8), M.GOLD, M.COPPER, M.DRUM)
		m.put(Vector3.UP * 7.35, Vector3(1.8, 2.2, 1.8), M.PATINA, M.COPPER, M.SPIRE)
	var light := OmniLight3D.new()
	light.position.y = hub.y - plinth.position.y
	light.light_color = Color.hex((glow << 8) | 255)
	light.light_energy = 4.2
	light.omni_range = 10.5
	plinth.add_child(light)
