extends Node3D

const WATER := [
	{fog = Color("072532"), light = Color("82d5e0"), day = 0.64, flow = 0.0},
	{fog = Color("052e2e"), light = Color("75e3bd"), day = 0.36, flow = -0.49},
	{fog = Color("101e35"), light = Color("89b5fc"), day = 0.17, flow = 0.81},
	{fog = Color("23171c"), light = Color("ff926b"), day = 0.04, flow = -1.05},
	{fog = Color("161229"), light = Color("bd8ce0"), day = 0.0, flow = 0.32},
	{fog = Color("04151b"), light = Color("70a1b5"), day = 0.0, flow = -0.18},
]
const LAMP := Vector3(-0.21, 0.13, 0)
const PATINA = preload("res://siege_patina.png")
const Tissue = preload("res://worm_tissue.gd")

var descending := false
var _level: int
var _sea := ShaderMaterial.new()
var _snow := ShaderMaterial.new()
var _lamp := SpotLight3D.new()
var _scatter := ShaderMaterial.new()
var _reef: ShaderMaterial
var _age := 0.0

func _init(index: int) -> void:
	_level = index

func _ready() -> void:
	var profile: Dictionary = WATER[_level - 1]
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5b8892")
	env.ambient_light_energy = 0.24 + 0.28 * profile.day
	env.fog_enabled = true
	env.fog_light_color = profile.fog
	env.fog_density = 0.0065 - 0.0025 * profile.day
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	var slope := Vector3(0.5, -1, -0.3) if _level < 4 else Vector3(-0.74, -0.54, 0.61)
	sun.basis = Basis.looking_at(slope)
	sun.light_color = profile.light
	sun.light_energy = 0.4 + 0.42 * profile.day
	add_child(sun)
	var rock := Tissue.new()
	var grain: Texture2D = rock.material.get_shader_parameter("grain")
	_lantern(grain)
	_sea.shader = preload("res://hadal_water.gdshader")
	_sea.set_shader_parameter("grain", grain)
	_sea.set_shader_parameter("daylight", profile.day)
	_sea.set_shader_parameter("abyss", profile.fog)
	var vault := MeshInstance3D.new()
	vault.mesh = SphereMesh.new()
	vault.scale = Vector3.ONE * 800
	vault.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vault.material_override = _sea
	add_child(vault)
	_snow.shader = preload("res://hadal_snow.gdshader")
	_snow.set_shader_parameter("current", profile.flow)
	_snow.set_shader_parameter("daylight", profile.day)
	_snow.set_shader_parameter("lamp", Vector3(LAMP.x, LAMP.y, tan(deg_to_rad(_lamp.spot_angle))))
	var dust := MultiMesh.new()
	dust.transform_format = MultiMesh.TRANSFORM_3D
	dust.mesh = QuadMesh.new()
	dust.instance_count = 3600
	var rng := RandomNumberGenerator.new()
	rng.seed = 4791
	for i in dust.instance_count:
		var pos := Vector3(rng.randf(), rng.randf(), rng.randf()) * 100.0 - Vector3.ONE * 50.0
		dust.set_instance_transform(i, Transform3D(Basis.IDENTITY, pos))
	var motes := MultiMeshInstance3D.new()
	motes.multimesh = dust
	motes.extra_cull_margin = 80.0
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.material_override = _snow
	add_child(motes)
	if descending or _level > 1:
		_terrain(rng, rock)

func _lantern(grain: Texture2D) -> void:
	_lamp.light_color = Color("c7f1ee")
	_lamp.light_energy = 4.0
	_lamp.light_cull_mask = 1
	_lamp.spot_range = 118.0
	_lamp.spot_attenuation = 0.35
	_lamp.spot_angle = 23.0
	_lamp.spot_angle_attenuation = 1.6
	_lamp.shadow_enabled = true
	add_child(_lamp)
	_scatter.shader = preload("res://hadal_beam.gdshader")
	_scatter.set_shader_parameter("grain", grain)
	_scatter.set_shader_parameter("spread", tan(deg_to_rad(_lamp.spot_angle)))
	var haze := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(2.6, 2.6)
	haze.mesh = plane
	haze.position.z = -1.85
	haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	haze.material_override = _scatter
	_lamp.add_child(haze)

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		_lamp.global_transform = camera.get_camera_transform().translated_local(LAMP)

func advance(delta: float) -> void:
	_age += delta
	_sea.set_shader_parameter("age", _age)
	_snow.set_shader_parameter("age", _age)
	_scatter.set_shader_parameter("age", _age)
	if _reef:
		_reef.set_shader_parameter("age", _age)

func _terrain(rng: RandomNumberGenerator, rock: Tissue) -> void:
	var profile: Dictionary = WATER[_level - 1]
	_reef = ShaderMaterial.new()
	_reef.shader = preload("res://brine_reef.gdshader")
	_reef.set_shader_parameter("patina", PATINA)
	_reef.set_shader_parameter("daylight", profile.day)
	_reef.set_shader_parameter("bloom", profile.light)
	var far := 38.0 if descending else 120.0
	for side: int in [-1, 1]:
		for i in 23:
			var x := side * rng.randf_range(54, 91)
			var z := lerpf(62, -far - 66, i / 22.0)
			var height := rng.randf_range(-74, 92)
			var radius := rng.randf_range(10, 23)
			var path: Array[Vector4] = []
			for j in 17:
				var t := j / 16.0
				var bend := sin(i * 5 + t * 7) * 7.0
				var r := radius * (1.0 - pow(t, 6)) * rng.randf_range(0.77, 1.1)
				path.append(Vector4(x + bend, lerpf(-170, height, t), z + 4 * cos(i + t * 12), r))
			rock.grow(path, Color("0b111c"), Color("55726e"), 0.87, 9)
		for i in 27:
			var rear := i > 18
			var x := side * (rng.randf_range(1, 57) if rear else rng.randf_range(49, 65))
			var z := -far - rng.randf_range(18, 67) if rear else rng.randf_range(-far, 38)
			if _level == 6 and rear:
				continue
			_formation(rock, rng, x, z, side)
	var surface := rock.finish()
	surface.surface_set_material(0, _reef)
	rock.attach(self, surface)

func _formation(rock: Tissue, rng: RandomNumberGenerator, x: float, z: float, side: int) -> void:
	var path: Array[Vector4] = []
	var root := rng.randf_range(-139, -88) if descending else rng.randf_range(-100, -61)
	var length := rng.randf_range(68, 208)
	var phase := rng.randf() * TAU
	var width := rng.randf_range(0.65, 1.3)
	var tip := Color("8ecec0")
	var glow := 0.47
	match _level:
		1:
			for j in 10:
				var f := j / 9.0
				path.append(Vector4(x - side * 12 * f, root + f * length * 0.63, z - 11 * f, (1.0 - pow(f, 9)) * 8 * width))
			glow = 0.0
		2:
			for j in 31:
				var a := phase + j * 0.49
				var p := Vector4(x + 5 * sin(a), root + length * j / 30.0, z + 8 * cos(a), width)
				path.append(p)
				if j % 2:
					var leaf := Vector4(5 * cos(a), 4, 5 * sin(a), 0)
					rock.grow([p, p + leaf, p + leaf * 2.2 + Vector4(0, 7, 0, -width)], Color("173733"), Color("8ac873"), 0.27, 6, 0.65)
		3:
			for j in 27:
				var a := j * (1.55 + phase * 0.17) / 26.0
				path.append(Vector4(x + side * (13 * sin(a) - 7 * a), root + length * 0.85 * sin(a * 0.67), z - 17 * a, width * (7.2 - j * 0.276)))
			tip = Color("daeced")
		4:
			for j in 18:
				var f := j / 17.0
				var r := width * (7.3 - f * 5.2 + sin(j * 2.5))
				path.append(Vector4(x + 4 * f * cos(phase), root + f * length * 0.74, z + 3 * f, r))
			path.append(path[-1] + Vector4(0, 0.5, 0, -width))
			path.append(path[-1] + Vector4(0, -9, 0, 0))
			tip = Color("ff5c24")
			glow = 1.38
		5, 6:
			var reach := 14.0 if _level == 5 else 6.0
			for j in 39:
				var f := j / 38.0
				var a := phase + f * 12
				var r := width * (1 - f) * (4 + 0.8 * cos(a * 5))
				path.append(Vector4(x + reach * cos(a), root + length * f, z + reach * sin(a), r))
			tip = Color("b47eda") if _level == 5 else Color("45728c")
	rock.grow(path, Color("121c23"), tip, 0.8, 8, glow)
