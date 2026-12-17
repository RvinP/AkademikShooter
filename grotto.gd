extends Node3D

const BOUNDS := Rect2(-24, -36, 48, 72)
const START := Vector3(0, 0, 29)
const GATE := Vector3(0, 0, -31)
const ARCH_STEPS := 48
const TORCH_HEIGHT := 2.15

enum { LIMESTONE, FLOOR, ROOT, IRON, IVORY, SKY }
enum { MOTE, FLAME, SHAFT }

var _rng := RandomNumberGenerator.new()
var _fold := FastNoiseLite.new()
var _stone := ShaderMaterial.new()
var _sunrise := OmniLight3D.new()
var _st := SurfaceTool.new()
var _vertices := 0
var _glints: Array[Transform3D] = []
var _glow := PackedColorArray()
var _fires := PackedVector3Array()
var _seal: StaticBody3D
var _teeth: MeshInstance3D

func _ready() -> void:
	_rng.seed = 4193
	_fold.seed = 731
	_lighting()
	var image := preload("res://siege_patina.png").get_image()
	image.generate_mipmaps()
	_stone.shader = preload("res://grotto_limestone.gdshader")
	_stone.set_shader_parameter("patina", ImageTexture.create_from_image(image))
	_fold.frequency = 0.037
	var silt := _fold.get_seamless_image(512, 512)
	silt.generate_mipmaps()
	_fold.frequency = 0.18
	var flow := ImageTexture.create_from_image(silt)
	_stone.set_shader_parameter("flow", flow)
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_enclosure()
	_finish(false)
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_outcrops()
	_finish(true)
	_seal = _box(GATE + Vector3(0,3,2),Vector3(7,6,0.64))
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(-9,10):
		var base := GATE + Vector3(i*0.4,6.6,2)
		_spike(base, base + Vector3(_rng.randf_range(-0.2, 0.2), -7, 0), 0.32, IVORY)
	_teeth = _finish(true)
	_st.clear()
	_stone.set_shader_parameter("fires", _fires)
	preload("res://abattoir_husk.gd").new().grow(self, _fires, flow)
	_drift(flow)

func open_gate() -> void:
	_stone.set_shader_parameter("daybreak", 1.0)
	_sunrise.light_energy = 8.0
	_seal.queue_free()
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(_teeth,"position:y",7.0,0.84)

func _lighting() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0d0a16")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a8bad7")
	env.ambient_light_energy = 0.49
	env.fog_enabled = true
	env.fog_light_color = Color("344259")
	env.fog_light_energy = 0.65
	env.fog_density = 0.015
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-47, -54, 0)
	rim.light_color = Color("a6e2ff")
	rim.light_energy = 1.05
	rim.shadow_enabled = true
	rim.directional_shadow_max_distance = 42
	rim.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	rim.shadow_normal_bias = 0.52
	add_child(rim)
	_sunrise.position = GATE + Vector3(0, 2.8, 1.6)
	_sunrise.light_color = Color("ffce76")
	_sunrise.light_energy = 0.9
	_sunrise.omni_range = 17.0
	_sunrise.omni_attenuation = 0.65
	add_child(_sunrise)

func _box(center: Vector3, size: Vector3) -> StaticBody3D:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	var body := StaticBody3D.new()
	body.position = center
	body.add_child(shape)
	add_child(body)
	return body

func _vertex(p: Vector3, kind: int, shade := 1.0) -> void:
	_st.set_uv(Vector2(shade, kind))
	_st.add_vertex(p)
	_vertices += 1

func _join(width: int, closed := true) -> void:
	var start := _vertices - width * 2
	for i in (width if closed else width - 1):
		var a := start + i
		var b := start + (i + 1) % width
		_st.add_index(a)
		_st.add_index(b)
		_st.add_index(a + width)
		_st.add_index(a + width)
		_st.add_index(b)
		_st.add_index(b + width)

func _finish(shadows: bool) -> MeshInstance3D:
	_st.generate_normals()
	var surface := MeshInstance3D.new()
	surface.mesh = _st.commit()
	surface.material_override = _stone
	if not shadows:
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	_vertices = 0
	return surface

func _enclosure() -> void:
	_box(Vector3(0, -0.5, 0), Vector3(48, 1, 72))
	_box(Vector3(0, 16.5, 0), Vector3(48, 1, 72))
	for side: int in [-1, 1]:
		_box(Vector3(side * 25, 8, 0), Vector3(2, 16, 72))
		_box(Vector3(0, 8, side * 37), Vector3(52, 16, 2))
		_box(Vector3(side * 15.75, 8, 31.5), Vector3(16.5, 16, 9))
		_box(Vector3(side * 13.75, 8, -30.5), Vector3(20.5, 16, 11))
	_box(Vector3(0, 12, 31.5), Vector3(15, 8, 9))
	_box(Vector3(0, 11, -30.5), Vector3(7, 10, 11))
	for z in [-38, 38]:
		for x in [-26, 26]:
			_vertex(Vector3(x, 0, z), FLOOR)
	_join(2, false)
	var anchors := PackedVector3Array()
	for z in range(37, -38, -1):
		if z >= 27:
			_arch(z, 7.5, 8.0, anchors)
		if z <= 27 and z >= -25:
			_arch(z, 24.0, 15.8, anchors)
		if z <= -25:
			_arch(z, 3.5, 6.3, anchors)
	for p in anchors:
		_dripstone(p)
	_shaft(Vector3(-5, 0, 13), Vector3(-9, 17, 10))
	_shaft(Vector3(7, 0, -1), Vector3(3, 18, -5))
	_shaft(Vector3(-4, 0, -16), Vector3(-8, 17, -19))

func _arch(z: int, radius: float, crown: float, anchors: PackedVector3Array) -> void:
	const WIDTH := ARCH_STEPS + 5
	var ring := PackedVector3Array()
	for i in range(-2, ARCH_STEPS + 3):
		var angle := PI * clampi(i, 0, ARCH_STEPS) / ARCH_STEPS
		var y := 2.8 + (crown - 2.8) * sin(angle)
		if i < 0 or i > ARCH_STEPS:
			y += 1.7 * mini(i, ARCH_STEPS - i)
		var x := -radius * cos(angle)
		var fold := _fold.get_noise_3d(x, y, z)
		var flute := _fold.get_noise_2d(x * 1.8 + y * 0.28, z * 2.4)
		var rise := smoothstep(2.4, 7.0, y) * minf(radius / 10.0, 1.0)
		var p := Vector3(x, y, z)
		p.x += (fold + flute) * (0.13 + rise * 2.0)
		p.z += flute * (0.16 + rise * 0.58)
		p.y += (fold * 3.2 + flute) * rise
		if abs(z) == 37:
			ring.append(p)
		if z != 37:
			_vertex(p, LIMESTONE, 0.74 + fold * 0.36 + flute * 0.21)
		if p.y > 5.2 and _rng.randf() < 0.079:
			anchors.append(p)
	if z != 37:
		_join(WIDTH, false)
	if abs(z) == 37:
		var kind := SKY if z < 0 else LIMESTONE
		var center := _vertices
		_vertex(Vector3(0, -0.6, z), kind)
		for p in ring:
			_vertex(p, kind)
		for i in WIDTH - 1:
			_st.add_index(center)
			_st.add_index(center + (1 if z < 0 else 2) + i)
			_st.add_index(center + (2 if z < 0 else 1) + i)

func _dripstone(p: Vector3) -> void:
	var length := minf(p.y - 3.6, _rng.randf_range(1.0, 6.2))
	if _rng.randf() < 0.19:
		for i in _rng.randi_range(3, 7):
			var tip := p + Vector3(_rng.randf_range(-0.74, 0.74), -length * _rng.randf_range(0.45, 1.0), _rng.randf_range(-0.65, 0.65))
			_spike(p + Vector3.UP, tip, _rng.randf_range(0.032, 0.13), ROOT)
	else:
		_spike(p + Vector3.UP * 0.8, p + Vector3.DOWN * length, length * _rng.randf_range(0.09, 0.29), LIMESTONE)
		for i in 3:
			var base := p + Vector3(_rng.randf_range(-0.42, 0.42), 0.7, _rng.randf_range(-0.42, 0.42))
			_spike(base, base + Vector3.DOWN * length * 0.71, length * 0.073, LIMESTONE)

func _spike(base: Vector3, tip: Vector3, radius: float, kind: int) -> void:
	var phase := _rng.randf() * TAU
	var steps := 10 if kind == ROOT else 4
	for j in steps + 1:
		var t := float(j) / steps
		var p := base.lerp(tip, t)
		if kind == ROOT:
			p += Vector3(sin(phase + 10 * t), 0, cos(phase + 7 * t)) * 0.14
		var taper := 1.0 - t if kind != IVORY else minf(1.0, (1.0 - t) * 4.0)
		var width := radius * maxf(0.012, taper) * _rng.randf_range(0.83, 1.16)
		for i in 6:
			var angle := phase + TAU * i / 6.0 * signf(tip.y - base.y)
			_vertex(p + Vector3(cos(angle), 0, sin(angle)) * width, kind, 0.44 + t * 0.65)
		if j > 0:
			_join(6)

func _outcrops() -> void:
	for side: int in [-1, 1]:
		_crag(Vector3(side * 15.5, 0, -3 * side), Vector3(5, 18, 5.8), true)
		_crag(Vector3(side * 10, 0, 19 + side), Vector3(4.2, 9.0 if side < 0 else 17.0, 4.6), true)
		_crag(Vector3(side * 11, 0, -17 + side), Vector3(4.8, 18.0 if side < 0 else 5.4, 5.4), true)
		for z in [-21, -10, 8, 21]:
			_crag(Vector3(side * 22, 0, z), Vector3(4, _rng.randf_range(6, 14), 5.2), false)
		_crag(Vector3(side * 5.5, 0, -26), Vector3(4, 10, 2.8), false)
		for z in range(-33, -24, 2):
			_spike(Vector3(side * 3.48, -0.1, z), Vector3(side * 3.32, _rng.randf_range(0.4, 2.5), z), 0.25, IVORY)
	for i in 570:
		var z := _rng.randf_range(-24.6, 26.4)
		var x := _rng.randf_range(-23.9, 23.9)
		var size := _rng.randf_range(0.035, 0.19) * (0.5 if absf(x) < 7 else 1.0)
		_spike(Vector3(x, -0.04, z), Vector3(x + size * 0.4, size * 0.56, z), size * 1.6, LIMESTONE)

func _crag(base: Vector3, size: Vector3, torch: bool) -> void:
	_box(base + Vector3.UP * size.y * 0.5, size)
	var steps := ceili(size.y / 0.86)
	var tilt := Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1))
	for j in steps + 1:
		var t := float(j) / steps
		var y := lerpf(-0.3, size.y, t)
		var high := smoothstep(2.3, 5.2, y)
		var flare := 0.97 + high * (0.21 * sin(y * 1.8) + 0.65 * smoothstep(8.0, 14.0, y))
		if size.y < 12.0:
			flare *= 1.0 - 0.99 * smoothstep(0.56, 1.0, t)
		for i in 20:
			var angle := TAU * i / 20.0
			var offset := Vector3(cos(angle), 0, sin(angle))
			offset = offset.sign() * Vector3(pow(absf(offset.x), 0.44), 0, pow(absf(offset.z), 0.44)) * size * 0.5
			var cut := _fold.get_noise_3d(base.x + offset.x, y * 2.1, base.z + offset.z)
			var p := base + offset * (flare + cut * (0.12 + high * 0.36))
			p += tilt * (high * t)
			p.y = y + cut * 0.61
			_vertex(p, LIMESTONE, 0.92 + cut * 0.55)
		if j > 0:
			_join(20)
	for i in 18:
		var angle := _rng.randf() * TAU
		var ray := Vector3(cos(angle), 0, sin(angle))
		var foot := base + ray * size * 0.48
		var tip := foot + ray * _rng.randf_range(0.08, 0.26) + Vector3.UP * _rng.randf_range(0.23, 1.83)
		_spike(foot + Vector3.DOWN * 0.1, tip, _rng.randf_range(0.09, 0.42), IVORY if i < 6 else LIMESTONE)
	if torch:
		_torch(base + Vector3(-signf(base.x) * (size.x * 0.5 + 0.27), TORCH_HEIGHT, 0))

func _torch(p: Vector3) -> void:
	_fires.append(p)
	var lamp := OmniLight3D.new()
	lamp.position = p + Vector3(-signf(p.x) * 0.37, 0, 0)
	lamp.light_color = Color("ff6134")
	lamp.light_energy = 6.8
	lamp.omni_range = 11.5
	lamp.omni_attenuation = 0.72
	add_child(lamp)
	for profile: Vector2 in [Vector2(-1.3, 0.13), Vector2(-0.59, 0.092), Vector2(-0.53, 0.23), Vector2(-0.29, 0.32), Vector2(-0.23, 0.32), Vector2(-0.22, 0.26)]:
		var center := p + Vector3(0.55 * signf(p.x) * smoothstep(0.59, 1.3, -profile.x), profile.x, 0)
		for i in 10:
			var angle := TAU * i / 10.0
			_vertex(center + Vector3(cos(angle), 0, sin(angle)) * profile.y, IRON)
		if profile.x > -1.29:
			_join(10)
	_glint(p, Vector2(3.4, 3.4), FLAME)

func _shaft(foot: Vector3, source: Vector3) -> void:
	var light := SpotLight3D.new()
	light.position = source
	light.basis = Basis.looking_at(foot - source)
	light.light_color = Color("79dcff")
	light.light_energy = 17.0
	light.spot_range = 25.0
	light.spot_attenuation = 0.48
	light.spot_angle = 23.0
	light.spot_angle_attenuation = 1.55
	add_child(light)
	_glint((source + foot) * 0.5, Vector2(10, source.y), SHAFT, source - foot)

func _glint(center: Vector3, size: Vector2, kind: int, slope := Vector3.ZERO) -> void:
	_glints.append(Transform3D(Basis.from_scale(Vector3(size.x, size.y, 1)), center))
	_glow.append(Color(kind, _rng.randf(), slope.x, slope.z))

func _drift(flow: Texture2D) -> void:
	for i in 95:
		var p := Vector3(_rng.randf_range(-20, 20), _rng.randf_range(0.62, 9), _rng.randf_range(-24, 26))
		_glint(p, Vector2.ONE * _rng.randf_range(0.16, 0.48), MOTE)
	var glimmers := MultiMesh.new()
	glimmers.transform_format = MultiMesh.TRANSFORM_3D
	glimmers.use_custom_data = true
	glimmers.mesh = QuadMesh.new()
	glimmers.instance_count = _glints.size()
	for i in _glints.size():
		glimmers.set_instance_transform(i, _glints[i])
		glimmers.set_instance_custom_data(i, _glow[i])
	_glints.clear()
	_glow.clear()
	var air := ShaderMaterial.new()
	air.shader = preload("res://grotto_light.gdshader")
	air.set_shader_parameter("flow", flow)
	var dust := MultiMeshInstance3D.new()
	dust.multimesh = glimmers
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.material_override = air
	dust.extra_cull_margin = 6.0
	add_child(dust)
