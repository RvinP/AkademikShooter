extends Node3D

const Cathedral = preload("res://cathedral.gd")
const RuinedCity = preload("res://ruined_city.gd")
const HALO = preload("res://plaza_halo.gdshader")

var _env := Environment.new()
var _sun := DirectionalLight3D.new()
var _clouds: ImageTexture
var _paving := ShaderMaterial.new()
var _windows := ShaderMaterial.new()
var _blaze := ShaderMaterial.new()
var _beacon: MeshInstance3D
var _boundary: MeshInstance3D
var _wave: MeshInstance3D
var _embers := MultiMeshInstance3D.new()
var _fire := ShaderMaterial.new()
var _breaker: MeshInstance3D
var _water := ShaderMaterial.new()
var _veil: MeshInstance3D
var _spray := ShaderMaterial.new()

func _ready() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.045
	noise.fractal_octaves = 5
	var image := noise.get_seamless_image(256, 256)
	image.generate_mipmaps()
	_clouds = ImageTexture.create_from_image(image)
	_evening()
	var hill := Node3D.new()
	hill.scale = Vector3.ONE * 0.52
	hill.position.z = -29.0
	add_child(hill)
	var church := Cathedral.new()
	church.build(hill)
	church.free()
	_windows.shader = preload("res://plaza_windows.gdshader")
	_windows.set_shader_parameter("clouds", _clouds)
	_blaze.shader = preload("res://plaza_blaze.gdshader")
	_blaze.set_shader_parameter("clouds", _clouds)
	var city := RuinedCity.new()
	city.build(self, _windows, _blaze)
	city.free()
	var square := PlaneMesh.new()
	square.size = Vector2(144, 144)
	_surface(square, _paving, preload("res://plaza_gold.gdshader"))
	_beacon = _halo(0, 13.0)
	_boundary = _halo(1, 2.45)
	_wave = _halo(2, 2.9)
	_cinders()
	var sea := PlaneMesh.new()
	sea.size = Vector2(190, 1)
	sea.subdivide_width = 255
	sea.subdivide_depth = 55
	_breaker = _surface(sea, _water, preload("res://plaza_breaker.gdshader"))
	_breaker.custom_aabb = AABB(Vector3(-95, -2, -10), Vector3(190, 67, 25))
	_veil = _surface(QuadMesh.new(), _spray, preload("res://plaza_spray.gdshader"))
	_veil.extra_cull_margin = 64.0
	_spray.render_priority = 12

func _surface(shape: PrimitiveMesh, material: ShaderMaterial, shader: Shader) -> MeshInstance3D:
	var body := MeshInstance3D.new()
	material.shader = shader
	material.set_shader_parameter("clouds", _clouds)
	body.material_override = material
	body.mesh = shape
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)
	return body

func _evening() -> void:
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://plaza_sky.gdshader")
	sky.set_shader_parameter("clouds", _clouds)
	_env.background_mode = Environment.BG_SKY
	_env.sky = Sky.new()
	_env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	_env.sky.sky_material = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color("9a9392")
	_env.ambient_light_energy = 0.46
	_env.fog_enabled = true
	_env.fog_light_color = Color("844b36")
	_env.fog_density = 0.0075
	_env.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = _env
	add_child(world)
	_sun.rotation_degrees = Vector3(-36, -44, 0)
	_sun.light_color = Color("ffdaaa")
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 69
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(_sun)
	for side: int in [-1, 1]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(12 * side, 4.5, -23)
		lamp.light_color = Color("ff7326")
		lamp.light_energy = 8.0
		lamp.omni_range = 16.0
		add_child(lamp)

func _halo(kind: int, height: float) -> MeshInstance3D:
	var ring := CylinderMesh.new()
	ring.radial_segments = 112
	ring.rings = 0
	ring.height = height
	ring.top_radius = 1.0
	ring.bottom_radius = 1.0
	ring.cap_top = false
	ring.cap_bottom = false
	var glow := ShaderMaterial.new()
	var body := _surface(ring, glow, HALO)
	body.position.y = height * 0.5
	glow.set_shader_parameter("kind", kind)
	glow.render_priority = 3 - kind
	return body

func _cinders() -> void:
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = QuadMesh.new()
	field.instance_count = 199
	for i in field.instance_count:
		var offset := Vector3.RIGHT.rotated(Vector3.UP, i * 2.399963) * (27.0 * sqrt((i + 0.5) / field.instance_count))
		field.set_instance_transform(i, Transform3D(Basis.IDENTITY, offset))
	field.custom_aabb = AABB(Vector3(-37, -2, -37), Vector3(74, 54, 74))
	_fire.shader = preload("res://plaza_cinders.gdshader")
	_fire.set_shader_parameter("clouds", _clouds)
	_embers.multimesh = field
	_embers.material_override = _fire
	_embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_embers)

func advance(elapsed: float, peal: int, refuge: Vector3, radius: float, warning: float, surge: float, flood: float) -> void:
	var center := Vector2(refuge.x, refuge.z)
	var impact := surge * surge * surge
	_sun.light_energy = 1.28 + 3.4 * impact
	_env.background_energy_multiplier = 0.93 + 0.29 * warning + 1.62 * impact
	_windows.set_shader_parameter("age", elapsed)
	_blaze.set_shader_parameter("age", elapsed)
	if radius <= 0.0:
		warning = 0.0
		surge = 0.0
	_paving.set_shader_parameter("age", elapsed)
	_paving.set_shader_parameter("center", center)
	_paving.set_shader_parameter("radius", radius)
	_paving.set_shader_parameter("peal", peal)
	_paving.set_shader_parameter("warning", warning)
	_paving.set_shader_parameter("surge", surge)
	_paving.set_shader_parameter("flood", flood)
	_wave.visible = warning > 0.0 and (peal == 2 or peal == 5 or peal == 7)
	var reach := radius + (1.0 - warning) * (22.0 + center.length() - radius)
	_paving.set_shader_parameter("reach", reach)
	if _wave.visible:
		_place(_wave, elapsed, center, reach)
	_boundary.visible = radius > 0.0 and flood < 0.14
	_beacon.visible = _boundary.visible
	if _boundary.visible:
		_place(_boundary, elapsed, center, radius)
		_place(_beacon, elapsed, center, 0.63)
	_embers.visible = flood < 0.18
	if _embers.visible:
		_fire.set_shader_parameter("age", elapsed)
		_fire.set_shader_parameter("sanctuary", Vector3(center.x, center.y, radius))
		_fire.set_shader_parameter("warning", warning if peal == 3 or peal == 6 or peal == 7 else 0.0)
		_fire.set_shader_parameter("surge", surge)
	_breaker.visible = flood > 0.0
	_veil.visible = flood > 0.0
	if flood > 0.0:
		_breaker.position.z = lerpf(-61, 43, flood)
		_water.set_shader_parameter("age", elapsed)
		_water.set_shader_parameter("flood", flood)
		_spray.set_shader_parameter("age", elapsed)
		_spray.set_shader_parameter("front", _breaker.position.z)

func _place(halo: MeshInstance3D, age: float, center: Vector2, width: float) -> void:
	halo.position = Vector3(center.x, halo.position.y, center.y)
	halo.scale = Vector3(width, 1.0, width)
	var glow := halo.material_override as ShaderMaterial
	glow.set_shader_parameter("age", age)
