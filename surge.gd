extends MeshInstance3D

const LEVEL := 24.0

var _sea := ShaderMaterial.new()
var _sun := DirectionalLight3D.new()
var _env := Environment.new()

func _ready() -> void:
	_storm()
	var noise := FastNoiseLite.new()
	noise.frequency = 0.06
	noise.fractal_octaves = 4
	var image := noise.get_seamless_image(256, 256)
	image.generate_mipmaps()
	_sea.shader = preload("res://surge_sea.gdshader")
	_sea.set_shader_parameter("turbulence", ImageTexture.create_from_image(image))
	var ocean := PlaneMesh.new()
	ocean.size = Vector2(260, 288)
	ocean.subdivide_width = 259
	ocean.subdivide_depth = 287
	ocean.material = _sea
	mesh = ocean
	position.y = LEVEL
	custom_aabb = AABB(Vector3(-600, -2, -620), Vector3(1200, 4, 1240))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _storm() -> void:
	_sun.rotation_degrees = Vector3(-18, 176, 0)
	_sun.light_color = Color("d6f4ff")
	add_child(_sun)
	var dawn := ShaderMaterial.new()
	dawn.shader = preload("res://surge_sky.gdshader")
	dawn.set_shader_parameter("harbor", preload("res://art/eclipse.png"))
	dawn.set_shader_parameter("sun", _sun.basis.z)
	_env.background_mode = Environment.BG_SKY
	_env.sky = Sky.new()
	_env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	_env.sky.sky_material = dawn
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color("90b3bf")
	_env.ambient_light_energy = 0.42
	_env.fog_enabled = true
	_env.fog_density = 0.0058
	_env.fog_sky_affect = 0.62
	_env.fog_light_color = Color("91b2bb")
	_env.fog_light_energy = 0.88
	var world := WorldEnvironment.new()
	world.environment = _env
	add_child(world)

func mark(point: Vector3, radius: float) -> void:
	_sea.set_shader_parameter("target", Vector2(point.x, point.z))
	_sea.set_shader_parameter("radius", radius)

func pose(t: float, monster: Vector3, danger: float, splash: float) -> void:
	_sea.set_shader_parameter("age", t)
	_sea.set_shader_parameter("monster", Vector2(monster.x, monster.z))
	_sea.set_shader_parameter("danger", danger)
	_sea.set_shader_parameter("splash", splash)
	var flash := splash * splash * splash
	_env.background_energy_multiplier = 0.48 + 0.64 * flash
	_sun.light_energy = 1.34 + 2.3 * flash

func height_at(point: Vector3, t: float) -> float:
	var swell := 0.79 * sin(0.083 * point.x + 0.235 * point.z - 1.52 * t)
	swell += 0.46 * sin(-0.26 * point.x + 0.32 * point.z - 1.97 * t)
	swell += 0.24 * sin(0.48 * point.x + 0.62 * point.z - 2.76 * t)
	return LEVEL + swell
