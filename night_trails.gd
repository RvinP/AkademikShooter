extends MeshInstance3D

const Props = preload("res://night_props.gd")
const BLOOD := Color("b4112b")
const STEEL := Color("c4e7fc")
const FIRE := Color("ff6828")
const GOLD := Color("ffe5a0")
const ARC := Color("56dfff")
const FADE := [6.5, 5.5, 2.8, 15.0, 5.2, 3.8, 7.5, 9.0]
var ribbon := ImmediateMesh.new()
var glow := StandardMaterial3D.new()
var life := 0.0
var slot: int
var level: int
var frame: Transform3D
var start: Vector3
var previous_tip: Vector3
var hits := 0
var tracing := false
var ballistic := false
var _end: Vector3
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	mesh = ribbon
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.vertex_color_use_as_albedo = true
	glow.vertex_color_is_srgb = true

func begin(tool: int, camera: Camera3D, rank: int) -> void:
	level = rank
	transform = Transform3D.IDENTITY
	slot = tool
	ballistic = slot == Props.PISTOLS or slot == Props.STAKE
	tracing = true
	frame = camera.global_transform
	start = frame * Vector3(0.26, -0.17, -0.68)
	_end = frame.origin
	hits = 0
	life = 1.0
	visible = true
	glow.albedo_color = Color.WHITE
	ribbon.clear_surfaces()
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES, glow)

func impact(_index: int, _part: String, point: Vector3, _direction: Vector3, dead: bool) -> void:
	if not tracing:
		return
	hits += 1
	match slot:
		Props.CLAWS:
			var mid := point.lerp(start, 0.5) + frame.basis.y * 0.18
			_strip(point, mid, frame.basis.x * 0.016, BLOOD)
			_strip(mid, start, frame.basis.x * 0.009, BLOOD)
		Props.COIL:
			_bolt(start if hits == 1 else _end, point)
			_end = point
		Props.PISTOLS, Props.HARPOON:
			if hits == 1:
				_end = point
			elif slot == Props.PISTOLS:
				_strip(_end,point,frame.basis.y*0.012,GOLD)
			else:
				_strip(start,point,frame.basis.y*0.025,STEEL)
		Props.STAKE:
			if level == 0 and frame.origin.distance_squared_to(point) > frame.origin.distance_squared_to(_end):
				_end = point
		Props.BELLOWS:
			_strip(start, point, frame.basis.y * 0.056, Color(FIRE, 0.48))
		_:
			_end = point
	var color := BLOOD
	if slot == Props.BELLOWS:
		color = FIRE
	elif slot == Props.COIL:
		color = ARC
	_sparks(point, color, 9 if dead else 5)

func _contact(end: Vector3, mask: int) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(frame.origin, end, mask)
	var contact := get_world_3d().direct_space_state.intersect_ray(query)
	if contact.is_empty():
		return end
	return contact.position + contact.normal * 0.03

func miss(end: Vector3, mask: int) -> void:
	_end = _contact(end, mask)
	if _end != end:
		_sparks(_end, GOLD, 7)

func finish() -> void:
	match slot:
		Props.CLAWS, Props.SWORD:
			_slash()
		Props.BELLOWS:
			_flames()
		Props.FLAIL:
			_whirl()
		_:
			if _end == frame.origin:
				miss(frame.origin - frame.basis.z * Props.reach(slot,level), 1)
			match slot:
				Props.PISTOLS:
					_strip(start, _end, frame.basis.y * 0.0025, GOLD)
				Props.STAKE:
					if level > 0:
						for side in [-1,1]:
							var fork := -frame.basis.z.rotated(Vector3.UP,side*Props.spread(level))
							var tip := _contact(frame.origin+fork*Props.reach(slot),1)
							_strip(start,tip,frame.basis.y*0.01,Color(GOLD,0.7))
					_strip(start, _end, frame.basis.y * 0.005, Color(GOLD, 0.45))
					_strip(_end, _end.move_toward(start, 0.65), frame.basis.y * 0.024, Color("a96a41"))
				Props.HARPOON:
					_cable()
				Props.COIL:
					if not hits:
						_bolt(start, _end)
	ribbon.surface_end()
	tracing = false

func _slash() -> void:
	var claws := slot == Props.CLAWS
	var color := BLOOD if claws else STEEL
	var edge := frame.basis.z.cross(start-previous_tip).normalized() * 0.0015
	for line in (3 if claws else 1):
		var offset := frame.basis.y * (line * 0.014)
		_strip(previous_tip+offset, start+offset, edge*4, Color(color,0.12))
		_strip(previous_tip+offset, start+offset, edge, Color(color,0.55))

func _cable() -> void:
	_strip(start, _end, frame.basis.y * 0.016, Color("5c4942"))
	_strip(start, _end, frame.basis.y * 0.005, GOLD)
	var back := _end.move_toward(start, 0.26)
	for side in [-1, 1]:
		_strip(_end, back + frame.basis.x * side * 0.09, frame.basis.y * 0.02, STEEL)

func _whirl() -> void:
	var radius := Props.reach(slot,level)
	var center := frame.origin + Vector3.DOWN * 0.48
	var last := center + Vector3.RIGHT * radius
	for i in range(1, 57):
		var p := center + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 56) * radius
		p.y += sin(i * TAU / 28) * 0.14
		_strip(last, p, Vector3.UP * 0.042, Color(BLOOD, 0.52))
		_strip(last, p, Vector3.UP * 0.009, STEEL)
		if i % 2 == 0:
			_strip(last, p + Vector3.UP * 0.16, Vector3.UP * 0.017, GOLD)
		last = p

func _flames() -> void:
	var step := tan(acos(Props.flame_edge(level))) / 5
	for i in range(-5, 6):
		var ray := frame.basis * Vector3(i * step, _rng.randf_range(-0.15, 0.12), -1).normalized()
		var tip := _contact(frame.origin + ray * Props.reach(slot,level), 1)
		var last := start
		for j in range(1, 9):
			var t := j / 8.0
			var p := start.lerp(tip, t) + frame.basis.y * _rng.randf_range(-0.11, 0.22) * t
			var size := sin(t * PI) * 0.13 + 0.015
			_strip(last, p, frame.basis.y * size, Color(FIRE, 0.55 - 0.38 * t))
			_strip(last, p, frame.basis.y * size * 0.24, Color(GOLD, 0.85 - 0.72 * t))
			_strip(p, p + Vector3.UP * size * 1.8, frame.basis.x * size * 0.16, FIRE)
			last = p

func _bolt(a: Vector3, b: Vector3) -> void:
	var steps := clampi(ceili(a.distance_to(b) * 4), 5, 42)
	var last := a
	for i in range(1, steps + 1):
		var p := a.lerp(b, float(i) / steps)
		if i < steps:
			p += frame.basis * Vector3(_rng.randf_range(-0.11, 0.11), _rng.randf_range(-0.14, 0.14), 0)
		var width := frame.basis.z.cross(p - last).normalized()
		_strip(last, p, width * 0.045, Color(ARC, 0.32))
		_strip(last, p, width * 0.014, Color.WHITE)
		if i % 4 == 2:
			_strip(last, p + frame.basis.y * _rng.randf_range(-0.33, 0.33), width * 0.008, ARC)
		last = p

func _sparks(point: Vector3, color: Color, count: int) -> void:
	for i in count:
		var ray := frame.basis * Vector3.RIGHT.rotated(Vector3.BACK, _rng.randf_range(0, TAU))
		_strip(point + ray * 0.05, point + ray * _rng.randf_range(0.11, 0.35), ray.cross(frame.basis.z) * 0.013, color)

func _strip(a: Vector3, b: Vector3, width: Vector3, color: Color) -> void:
	ribbon.surface_set_color(color)
	ribbon.surface_add_vertex(a - width)
	ribbon.surface_add_vertex(a + width)
	ribbon.surface_add_vertex(b + width)
	ribbon.surface_add_vertex(a - width)
	ribbon.surface_add_vertex(b + width)
	ribbon.surface_add_vertex(b - width)

func advance(delta: float) -> void:
	if life <= 0:
		return
	life = maxf(0, life - delta * FADE[slot])
	var age := 1.0 - life
	if slot == Props.HARPOON or slot == Props.CLAWS:
		scale = Vector3.ONE * maxf(0.01, 1.0 - age * age)
		position = start - start * scale
	elif slot == Props.FLAIL:
		rotation.y = age * 2.2
		position = frame.origin - basis * frame.origin
	elif slot == Props.BELLOWS:
		scale = Vector3.ONE * (1.0 - 0.3 * life * life)
		position = start - start * scale + Vector3.UP * 0.28 * age
	glow.albedo_color = Color(Color.WHITE, life)
	visible = life > 0
