extends Node3D

const Buildings = preload("res://village_buildings.gd")
const BOUNDS := Rect2(-36, -24, 72, 72)
const PATINA := preload("res://siege_patina.png")

var _solids := StaticBody3D.new()
var _street := Node3D.new()
var _m: Buildings

func _ready() -> void:
	add_child(_solids)
	add_child(_street)
	_sky()
	_earth()
	_m = Buildings.new()
	_m.rng.seed = 1328
	_m.palace(_street)
	_houses()
	_horizon()
	for foot: Vector2 in [Vector2(-6.2, 31.7), Vector2(7.5, 33), Vector2(-16, 15), Vector2(14, -3), Vector2(-9, -11), Vector2(28, 4)]:
		var p := Vector3(foot.x, 0, foot.y)
		_box(p + Vector3.UP * 1.8, Vector3(0.65, 3.6, 0.65))
		_m.at(_street, p)
		_branch(Vector3.ZERO, Vector3(_m.rng.randf_range(-0.49, 0.49), 3.1, 0.12), 0.62, 5)
	var haze := QuadMesh.new()
	haze.size = Vector2.ONE * 3.9
	var embers := ShaderMaterial.new()
	embers.shader = preload("res://village_embers.gdshader")
	haze.material = embers
	for foot: Vector2 in [Vector2(-3.3, 32), Vector2(2.6, 26), Vector2(-4.3, 19.5), Vector2(4.6, 11.5), Vector2(-3.2, 3), Vector2(-4.5, -10.6), Vector2(4.5, -10.6)]:
		_torch(Vector3(foot.x, 0, foot.y), haze)
	_m.finish()
	_m.free()
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://village_surface.gdshader")
	surface.set_shader_parameter("patina", PATINA)
	for batch: MultiMeshInstance3D in _street.get_children():
		batch.material_override = surface
	add_child(preload("res://village_field.gd").new())

func _sky() -> void:
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://village_sky.gdshader")
	sky.set_shader_parameter("patina", PATINA)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b7c8fa")
	env.ambient_light_energy = 0.31
	env.fog_enabled = true
	env.fog_density = 0.012
	env.fog_light_color = Color("947985")
	env.fog_light_energy = 0.44
	env.fog_sky_affect = 0.055
	env.fog_height = 0.9
	env.fog_height_density = 0.105
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sunset := DirectionalLight3D.new()
	sunset.rotation_degrees = Vector3(-27, 131, 0)
	sunset.light_color = Color("ff955c")
	sunset.light_energy = 1.13
	sunset.shadow_enabled = true
	sunset.directional_shadow_max_distance = 57
	sunset.shadow_normal_bias = 0.65
	add_child(sunset)

func _box(center: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.position = center
	collider.shape = shape
	_solids.add_child(collider)

func _earth() -> void:
	var center := Vector3(0, 0, 12)
	_box(center + Vector3.DOWN * 0.25, Vector3(72, 0.5, 72))
	for s: int in [-1, 1]:
		_box(center + Vector3(s * 36.5, 3, 0), Vector3(1, 6, 74))
		_box(center + Vector3(0, 3, s * 36.5), Vector3(74, 6, 1))
	var ground := MeshInstance3D.new()
	var earth := PlaneMesh.new()
	earth.size = Vector2(184, 184)
	var mud := ShaderMaterial.new()
	mud.shader = preload("res://village_road.gdshader")
	mud.set_shader_parameter("patina", PATINA)
	earth.material = mud
	ground.mesh = earth
	ground.position = center
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)

func _houses() -> void:
	_house(-10, 22, 7.6, 4.9, 4.3, 0)
	_house(10, 22.7, 6, 7.2, 3.1, -1)
	_house(-10, 9.3, 6.7, 7.8, 3.2, 1)
	_house(10.3, 5.7, 6.1, 6.6, 4.7, 0)
	_house(-13.1, -3.1, 8.3, 6, 3.8, 0)
	_house(-16, -16, 6, 7, 3, 1)
	_house(14, -14.8, 8.4, 6.2, 4.1, 0)
	_house(-26, 22.8, 6.3, 6.5, 3.4, 1)
	_house(-28, 6, 7.6, 7.5, 4.4, 0)
	_house(-26.5, -10.4, 5.5, 7, 3.2, 1)
	_house(-12, 38.6, 7, 6, 4.5, 1)
	_house(12, 40, 6.5, 7.8, 3.3, 2)
	_house(24, 40.1, 6.3, 5.5, 4.1, 2)

func _house(x: float, z: float, width: float, depth: float, height: float, turn: int) -> void:
	var foot := Vector3(x, 0, z)
	var size := Vector3(width, height, depth) if turn % 2 == 0 else Vector3(depth, height, width)
	_box(foot + Vector3.UP * height * 0.5, size + Vector3(0.35, 0, 0.35))
	_m.house(_street, foot, turn * PI / 2, width, depth, height)

func _torch(foot: Vector3, haze: QuadMesh) -> void:
	_box(foot + Vector3.UP * 0.85, Vector3(0.36, 1.7, 0.36))
	_m.at(_street, foot)
	_m.put(Vector3.UP * 0.85, Vector3(0.19, 1.7, 0.19), Buildings.OAK, Buildings.TIMBER)
	_m.put(Vector3.UP * 0.18, Vector3(0.4, 0.36, 0.4), Buildings.ROCK, Buildings.BRICK)
	for y in [1.32, 1.67]:
		_m.put(Vector3.UP * y, Vector3(0.47, 0.1, 0.47), Buildings.ASH, Buildings.STONE, Buildings.DRUM)
	for i in 6:
		var rim := Vector3.RIGHT.rotated(Vector3.UP, i * PI / 3)
		_m.beam(rim * 0.12 + Vector3.UP * 1.24, rim * 0.27 + Vector3.UP * 1.89, 0.043, Buildings.ASH)
		var height := _m.rng.randf_range(0.48, 0.97)
		_m.put(rim * 0.11 + Vector3.UP * (1.55 + height * 0.5), Vector3(0.24, height, 0.24), Buildings.FIRE, Buildings.FLAME, Buildings.SPIRE)
	_m.put(Vector3.UP * 1.78, Vector3(0.39, 0.54, 0.39), 0xffcb65, Buildings.GLOW, Buildings.BALL)
	var fire := OmniLight3D.new()
	fire.position = foot + Vector3.UP * 1.95
	fire.light_color = Color("ff8436")
	fire.light_energy = 5.8
	fire.omni_range = 8.6
	add_child(fire)
	var halo := MeshInstance3D.new()
	halo.position = fire.position + Vector3.UP * 0.78
	halo.mesh = haze
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)

func _branch(start: Vector3, axis: Vector3, width: float, depth: int) -> void:
	var tip := start + axis
	_m.beam(start, tip, width, Buildings.ASH)
	if depth == 0:
		return
	for side: int in [-1, 1]:
		var tilt := _m.rng.randf_range(0.21, 0.83) * side
		var shoot := axis.rotated(Vector3.BACK, tilt).rotated(Vector3.UP, _m.rng.randf_range(-0.76, 0.76))
		_branch(tip, shoot * _m.rng.randf_range(0.56, 0.86), width * 0.6, depth - 1)

func _horizon() -> void:
	var center := Vector3(0, 0, 12)
	for side in 4:
		var yaw := side * PI / 2
		_m.at(_street, center + Vector3.FORWARD.rotated(Vector3.UP, yaw) * 36.25, yaw)
		for i in range(-18, 18):
			if side == 0 and abs(i + 0.5) < 10:
				continue
			var foot := Vector3(2 * i + 1, 0, 0)
			var height := _m.rng.randf_range(0.48, 0.78)
			_m.put(foot + Vector3.UP * height * 0.5, Vector3(2, height, 0.5), Buildings.ROCK, Buildings.BRICK)
			_m.put(foot + Vector3(-1, 0.82, 0), Vector3(0.21, 1.64, 0.2), Buildings.OAK, Buildings.TIMBER)
			for y in [0.85, 1.28]:
				_m.beam(foot + Vector3(-1, y, 0.12), foot + Vector3(1, y + _m.rng.randf_range(-0.22, 0.17), 0.12), 0.12, Buildings.ASH)
	_m.at(_street, center)
	for i in 214:
		var ray := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 214)
		var p := ray * (40.0 / maxf(absf(ray.x), absf(ray.z)) + _m.rng.randf_range(0, 14))
		var height := _m.rng.randf_range(4.9, 16.4)
		for j in 3:
			var width := height * (0.44 - 0.089 * j)
			_m.put(p + Vector3.UP * (0.35 + j * 0.19) * height, Vector3(width, height * 0.54, width), 0x211d27, Buildings.STONE, Buildings.SPIRE)
	for s: int in [-1, 1]:
		for i in 4:
			_m.tower(_street, Vector3(s * (43 + 6 * i), 0, -31 + i * 4), 6.5, _m.rng.randf_range(13, 26))
