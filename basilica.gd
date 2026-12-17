extends Node3D

const Cathedral = preload("res://cathedral.gd")
const RuinedCity = preload("res://ruined_city.gd")
const Paving = preload("res://plaza_paving.gd")

var skyline := preload("res://plaza_skyline.gd").new()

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
	add_child(skyline)
	var stone := ShaderMaterial.new()
	stone.shader = preload("res://plaza_travertine.gdshader")
	stone.set_shader_parameter("clouds", _clouds)
	var church := Cathedral.new()
	church.build(skyline, stone)
	church.free()
	_windows.shader = preload("res://plaza_windows.gdshader")
	_windows.set_shader_parameter("clouds", _clouds)
	_windows.set_shader_parameter("city_scale", 1.0)
	_blaze.shader = preload("res://plaza_blaze.gdshader")
	_blaze.set_shader_parameter("clouds", _clouds)
	var city := RuinedCity.new()
	city.build(skyline, stone, _windows, _blaze)
	city.free()
	skyline.prepare()
	var earth := PlaneMesh.new()
	earth.size = Vector2(2200,1100-Paving.LIMIT)
	var soot := StandardMaterial3D.new()
	soot.albedo_color = Color("302325")
	earth.material = soot
	for side in 4:
		var district := MeshInstance3D.new()
		district.mesh = earth
		district.rotation.y = side*PI/2
		district.position = district.basis.z*(Paving.LIMIT+earth.size.y/2) - Vector3.UP*(2+side*0.1)
		add_child(district)
	_storm()
	_cinders()
	var sea := PlaneMesh.new()
	sea.size = Vector2(760, 1)
	sea.subdivide_width = 511
	sea.subdivide_depth = 55
	_breaker = _surface(sea, _water, preload("res://plaza_breaker.gdshader"))
	_breaker.scale = Vector3.ONE * Paving.MAP_SCALE
	_breaker.custom_aabb = AABB(Vector3(-380, -5, -11), Vector3(760, 124, 26))
	_veil = _surface(QuadMesh.new(), _spray, preload("res://plaza_spray.gdshader"))
	_veil.extra_cull_margin = Paving.LIMIT + 160.0
	_spray.set_shader_parameter("map_scale", Paving.MAP_SCALE)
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
	sky.set_shader_parameter("map_scale", Paving.MAP_SCALE)
	_env.background_mode = Environment.BG_SKY
	_env.sky = Sky.new()
	_env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	_env.sky.sky_material = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color("a8b4c6")
	_env.ambient_light_energy = 0.51
	_env.fog_enabled = true
	_env.fog_light_color = Color("806255")
	_env.fog_density = 0.00142
	_env.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = _env
	add_child(world)
	_sun.rotation_degrees = Vector3(-28, -132, 0)
	_sun.light_color = Color("ffcd96")
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 106
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(_sun)
	for side: int in [-1, 1]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(88 * side, 22, -290)
		lamp.light_color = Color("ff7326")
		lamp.light_energy = 168.0
		lamp.omni_range = 103.0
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
	arcs.custom_aabb = AABB(Vector3(-160, -10, -160) * Paving.MAP_SCALE, Vector3(320, 275, 320) * Paving.MAP_SCALE)
	_lightning.shader = preload("res://plaza_lightning.gdshader")
	_lightning.set_shader_parameter("map_scale", Paving.MAP_SCALE)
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
	var extent := Paving.RADIUS + 30.0
	field.custom_aabb = AABB(Vector3(-extent, -2, -extent), Vector3(2 * extent, 20, 2 * extent))
	_fire.shader = preload("res://plaza_cinders.gdshader")
	_fire.set_shader_parameter("clouds", _clouds)
	_embers.multimesh = field
	_embers.material_override = _fire
	_embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_embers)

func advance(elapsed: float, surge: float, flood: float, eclipse: float) -> void:
	var impact := surge * surge * surge
	_sun.light_energy = 1.53 - 1.46*eclipse + 3.1*impact
	_env.ambient_light_energy = 0.51 - 0.37*eclipse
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
		_breaker.position.z = lerpf(-Paving.LIMIT-40, Paving.LIMIT+80, flood)
		_water.set_shader_parameter("age", elapsed)
		_water.set_shader_parameter("flood", flood)
		_spray.set_shader_parameter("age", elapsed)
		_spray.set_shader_parameter("front", _breaker.position.z)
