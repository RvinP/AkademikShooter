extends Node3D

const Cathedral = preload("res://cathedral.gd")
const RuinedCity = preload("res://ruined_city.gd")
const CITY_SCALE := 4.4

var _env := Environment.new()
var _sun := DirectionalLight3D.new()
var _clouds: ImageTexture
var _windows := ShaderMaterial.new()
var _blaze := ShaderMaterial.new()
var _bolt := MultiMeshInstance3D.new()
var _lightning := ShaderMaterial.new()
var _flash := OmniLight3D.new()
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
	var skyline := Node3D.new()
	skyline.scale = Vector3.ONE * CITY_SCALE
	add_child(skyline)
	var hill := Node3D.new()
	hill.scale = Vector3.ONE * 0.52
	hill.position.z = -29.0
	skyline.add_child(hill)
	var church := Cathedral.new()
	church.build(hill)
	church.free()
	_windows.shader = preload("res://plaza_windows.gdshader")
	_windows.set_shader_parameter("clouds", _clouds)
	_windows.set_shader_parameter("city_scale", CITY_SCALE)
	_blaze.shader = preload("res://plaza_blaze.gdshader")
	_blaze.set_shader_parameter("clouds", _clouds)
	var city := RuinedCity.new()
	city.build(skyline, _windows, _blaze)
	city.free()
	_storm()
	_cinders()
	var sea := PlaneMesh.new()
	sea.size = Vector2(760, 1)
	sea.subdivide_width = 511
	sea.subdivide_depth = 55
	_breaker = _surface(sea, _water, preload("res://plaza_breaker.gdshader"))
	_breaker.custom_aabb = AABB(Vector3(-380, -5, -11), Vector3(760, 124, 26))
	_veil = _surface(QuadMesh.new(), _spray, preload("res://plaza_spray.gdshader"))
	_veil.extra_cull_margin = 135.0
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
	_env.fog_density = 0.0075 / CITY_SCALE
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
		lamp.position = Vector3(12 * side, 4.5, -23) * CITY_SCALE
		lamp.light_color = Color("ff7326")
		lamp.light_energy = 8.0 * CITY_SCALE
		lamp.omni_range = 16.0 * CITY_SCALE
		add_child(lamp)

func _storm() -> void:
	var ribbon := PlaneMesh.new()
	ribbon.subdivide_depth = 127
	var arcs := MultiMesh.new()
	arcs.transform_format = MultiMesh.TRANSFORM_3D
	arcs.mesh = ribbon
	arcs.instance_count = 18
	for i in arcs.instance_count:
		arcs.set_instance_transform(i, Transform3D.IDENTITY)
	arcs.custom_aabb = AABB(Vector3(-160, -10, -160), Vector3(320, 275, 320))
	_lightning.shader = preload("res://plaza_lightning.gdshader")
	_lightning.render_priority = 4
	_bolt.multimesh = arcs
	_bolt.material_override = _lightning
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.hide()
	add_child(_bolt)
	_flash.position.y = 2.1
	_flash.light_color = Color("ffcf87")
	_flash.omni_range = 18.0
	_bolt.add_child(_flash)

func smite(point: Vector3) -> void:
	_bolt.position = point
	_bolt.show()

func _cinders() -> void:
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = QuadMesh.new()
	field.instance_count = 256
	var rng := RandomNumberGenerator.new()
	rng.seed = 466
	for i in field.instance_count:
		var offset := Vector3(rng.randf_range(-27, 27), 0, rng.randf_range(-27, 27))
		field.set_instance_transform(i, Transform3D(Basis.IDENTITY, offset))
	field.custom_aabb = AABB(Vector3(-130, -2, -130), Vector3(260, 20, 260))
	_fire.shader = preload("res://plaza_cinders.gdshader")
	_fire.set_shader_parameter("clouds", _clouds)
	_embers.multimesh = field
	_embers.material_override = _fire
	_embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_embers)

func advance(elapsed: float, surge: float, flood: float, eclipse: float) -> void:
	var impact := surge * surge * surge
	_sun.light_energy = 1.28 - 1.21*eclipse + 3.4*impact
	_env.ambient_light_energy = 0.46 - 0.33*eclipse
	_env.background_energy_multiplier = 0.93 - 0.85*eclipse + 1.62*impact
	_windows.set_shader_parameter("age", elapsed)
	_blaze.set_shader_parameter("age", elapsed)
	if _bolt.visible:
		_bolt.visible = surge > 0.48
		_lightning.set_shader_parameter("surge", surge)
		_flash.light_energy = 48.0 * impact
	_embers.visible = flood < 0.18
	if _embers.visible:
		_fire.set_shader_parameter("age", elapsed)
	_breaker.visible = flood > 0.0
	_veil.visible = flood > 0.0
	if flood > 0.0:
		_breaker.position.z = lerpf(-135, 130, flood)
		_water.set_shader_parameter("age", elapsed)
		_water.set_shader_parameter("flood", flood)
		_spray.set_shader_parameter("age", elapsed)
		_spray.set_shader_parameter("front", _breaker.position.z)
