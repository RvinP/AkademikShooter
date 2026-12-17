extends Node3D

const M = preload("res://masonry.gd")
const CENTERS := [Vector3(-38, 0, -340), Vector3(40, 0, -1130), Vector3(-36, 0, -1940)]
const CROFTS := [
	[
		Vector4(-11, 29, 59, 0), Vector4(-12, 15, 73, 1), Vector4(-22, 4, 38, 0),
		Vector4(-11, -15, 66, 0), Vector4(-13, -29, 113, 2),
		Vector4(12, 28, -63, 1), Vector4(12, 15, -93, 0), Vector4(22, 6, -33, 2),
		Vector4(12, -4, -58, 2), Vector4(11, -17, -84, 0), Vector4(12, -30, -111, 1)
	], [
		Vector4(-13, 30, 70, 1), Vector4(-11, 16, 84, 0), Vector4(-15, 1, 53, 2),
		Vector4(-12, -13, 77, 1), Vector4(-11, -28, 102, 0), Vector4(-24, -20, 66, 1),
		Vector4(11, 25, -67, 1), Vector4(16, 12, -105, 0), Vector4(12, -18, -71, 2),
		Vector4(14, -31, -95, 1)
	], [
		Vector4(-12, 28, 72, 3), Vector4(-12, 14, 93, 2), Vector4(-11, -20, 61, 3),
		Vector4(-15, -32, 96, 0), Vector4(11, 26, -76, 0), Vector4(14, 13, -52, 3),
		Vector4(20, -3, -93, 2), Vector4(12, -17, -66, 3), Vector4(12, -30, -108, 3)
	]
]
enum { WOOD, STONE, BOARDS, REEDS, SLATE, FIRE, METAL }
const OAK := 0x47312a
const TAR := 0x2b2322
const CUT := 0xad8057
const ROCK := 0x80776a
const COPPER := 0x44655e
const BRASS := 0xcd954a
const WAX := 0xffb04d

var _m := M.new()
var _village: StaticBody3D
var _frame: Transform3D
var _sails := Node3D.new()

func _ready() -> void:
	for i in CENTERS.size():
		_village = StaticBody3D.new()
		_village.position = CENTERS[i]
		add_child(_village)
		for plot: Vector4 in CROFTS[i]:
			_house(Vector3(plot.x, 0, plot.y), deg_to_rad(plot.z), int(plot.w))
		match i:
			0:
				_belfry()
				_well()
				_fence(-5.4, 22, 5)
				_fence(5.6, -11, 6)
				_cart(-6.3, -8, 0.18)
			1:
				_mill()
				_cart(6.7, 11, -0.22)
				_fence(-6.1, 1, 11)
				_fence(5.5, -24, 6)
				for p: Vector2 in [Vector2(-8, 3), Vector2(-9, 0), Vector2(-8, -2), Vector2(8, -11), Vector2(10, -10)]:
					_sheaf(p)
			2:
				_chapel()
				_churchyard()
				_fence(-5.7, 20, 6)
				_fence(-5.4, -14, 5)
		_lantern(-5.2, 32 - i * 4)
		_lantern(5.2, -30 + i * 3)
	_m.finish()
	_m.free()
	var surface: ShaderMaterial
	for visual: MultiMeshInstance3D in find_children("*", "MultiMeshInstance3D", true, false):
		if surface == null:
			var masonry := visual.material_override as ShaderMaterial
			surface = ShaderMaterial.new()
			surface.shader = preload("res://hamlet_weather.gdshader")
			surface.set_shader_parameter("grain", masonry.get_shader_parameter("grain"))
		visual.material_override = surface
		visual.visibility_range_end = 96.0

func _process(delta: float) -> void:
	_sails.rotate_object_local(Vector3.BACK, delta * 0.21)

func _at(foot: Vector3, yaw := 0.0) -> void:
	_frame = Transform3D(Basis(Vector3.UP, yaw), foot)
	_m.at(_village, foot, yaw)

func _solid(center: Vector3, size: Vector3) -> void:
	var bounds := _frame * AABB(center - size * 0.5, size)
	assert(absf(bounds.get_center().x) - bounds.size.x * 0.5 >= 4.0)
	assert(absf(bounds.get_center().x) + bounds.size.x * 0.5 <= 44.0 and absf(bounds.get_center().z) + bounds.size.z * 0.5 <= 39.0)
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.transform = _frame.translated_local(center)
	_village.add_child(collider)

func _light(pos: Vector3, reach: float, power: float) -> void:
	var light := OmniLight3D.new()
	light.position = _frame * pos
	light.light_color = Color("ff9d4e")
	light.light_energy = power
	light.omni_range = reach
	_village.add_child(light)

func _house(foot: Vector3, yaw: float, style: int) -> void:
	_at(foot, yaw)
	var w: float = [2.67, 2.98, 3.42, 2.83][style]
	var d: float = [3.1, 3.6, 3.9, 3.4][style]
	var eave: float = [2.9, 3.2, 5.1, 3.15][style]
	var rise: float = [3.05, 3.94, 3.55, 4.14][style]
	var wall: int = [0x815b40, 0x9e7756, 0xb9a68c, 0x766e67][style]
	var trim: int = [0x954732, 0x42635f, 0x674537, 0x52444a][style]
	var tile: int = [0x957244, 0x775b36, 0x683f33, 0x3c4041][style]
	_solid(Vector3.UP * eave * 0.5, Vector3(w * 2, eave, d * 2))
	_m.put(Vector3.UP * 0.22, Vector3(w * 2 + 0.22, 0.54, d * 2 + 0.22), ROCK, STONE)
	if style < 2:
		var step := (eave - 0.46) / 10.0
		for i in 10:
			var y := 0.46 + (i + 0.5) * step
			for s: int in [-1, 1]:
				_m.put(Vector3(0, y, s * (d - 0.13)), Vector3(w * 2 + 0.42, step, 0.28), wall if i % 2 else 0x785439)
				_m.put(Vector3(s * (w - 0.13), y, 0), Vector3(0.28, step, d * 2 + 0.41), wall if i % 2 == 0 else 0x785439)
	else:
		_m.put(Vector3.UP * eave * 0.5, Vector3(2 * w, eave, 2 * d), wall, STONE)
		for s: int in [-1, 1]:
			for end: int in [-1, 1]:
				_m.put(Vector3(s * w, eave * 0.5, end * d), Vector3(0.28, eave, 0.28), OAK)
				_m.beam(Vector3(s * w, eave - 1.7, end * d), Vector3(s * (w - 1.4), eave, end * d), 0.16, OAK, WOOD)
		if style == 2:
			_m.put(Vector3.UP * 2.8, Vector3(w * 2 + 0.36, 0.26, d * 2 + 0.36), OAK)
			for x in [-2.0, 0.0, 2.0]:
				_window(Vector3(x, 3.9, d), trim, x != 0.0)
	_m.put(Vector3.UP * eave, Vector3(w, rise, d * 2), wall, BOARDS, M.GABLE)
	_roof(w, d, eave, rise, tile, REEDS if style < 2 else SLATE)
	_m.put(Vector3(0, eave + rise - 0.32, -d * 0.46), Vector3(0.64, 2.7, 0.73), ROCK, STONE)
	_m.put(Vector3(0, eave + rise + 0.99, -d * 0.46), Vector3(0.82, 0.19, 0.88), TAR, STONE)
	_door(Vector3(0, 0, d), trim)
	if absf(foot.z) > 22.0 and foot.x * foot.z > 0.0:
		_light(Vector3(w * 0.63, 1.57, d + 0.69), 4.7, 1.6)
	for s: int in [-1, 1]:
		_window(Vector3(s * w * 0.63, 1.58, d), trim, s > 0 or style != 3)
		_at(foot, yaw + s * PI * 0.5)
		for end: int in [-1, 1]:
			_window(Vector3(end * d * 0.46, 1.58, w), trim, end == s)
		_at(foot, yaw)
		_m.beam(Vector3(0, eave + 0.12, d + 0.06), Vector3(s * w * 0.58, eave + rise * 0.41, d + 0.06), 0.14, OAK, WOOD)
	_m.disc(Vector3(0, eave + rise * 0.47, d + 0.05), 0.81, 0.16, TAR, WOOD)
	_m.disc(Vector3(0, eave + rise * 0.47, d + 0.14), 0.53, 0.04, WAX if style != 3 else TAR, FIRE if style != 3 else WOOD)
	_m.put(Vector3(0, eave + rise * 0.47, d + 0.18), Vector3(0.07, 0.68, 0.06), OAK)
	_at(foot, yaw + PI)
	_window(Vector3(0, 1.55, d), trim, false)

func _roof(w: float, d: float, eave: float, rise: float, tint: int, finish: int) -> void:
	var pitch := atan2(rise, w)
	var slope := Vector2(w, rise).length() + 0.72
	var peak := Vector3.UP * (eave + rise)
	for s: int in [-1, 1]:
		var turn := Basis(Vector3.BACK, -s * pitch)
		var edge := turn.x * s * slope
		_m.put(peak + edge * 0.5, Vector3(slope, 0.34, d * 2 + 1.06), tint, finish, M.BOX, turn)
		for end: int in [-1, 1]:
			var ridge := peak + Vector3.BACK * end * (d + 0.55)
			_m.beam(ridge - edge.normalized() * 0.63, ridge + edge, 0.18, CUT, WOOD)
			_m.put(ridge - edge.normalized() * 0.56, Vector3(0.19, 0.34, 0.22), CUT)
		_m.put(Vector3(0, eave, s * d), Vector3(w * 2 + 0.32, 0.26, 0.35), OAK)
	_m.put(peak, Vector3(0.33, 0.32, d * 2 + 1.36), TAR)

func _door(foot: Vector3, trim: int) -> void:
	_m.put(foot + Vector3(0, 1.12, 0.05), Vector3(1.38, 2.24, 0.19), TAR)
	_m.put(foot + Vector3(0, 1.11, 0.16), Vector3(1.07, 2.07, 0.09), 0x704932, BOARDS)
	_m.put(foot + Vector3(0, 2.27, 0.13), Vector3(1.65, 0.21, 0.35), trim)
	for y in [0.46, 1.83]:
		_m.put(foot + Vector3(-0.15, y, 0.23), Vector3(0.83, 0.08, 0.05), TAR, METAL)
	_m.disc(foot + Vector3(0.34, 1.08, 0.24), 0.12, 0.11, BRASS, METAL)
	_m.put(foot + Vector3(0, 0.09, 0.26), Vector3(1.62, 0.18, 0.62), ROCK, STONE)

func _window(p: Vector3, trim: int, lit: bool) -> void:
	_m.put(p + Vector3.BACK * 0.06, Vector3(1.03, 1.23, 0.18), TAR)
	_m.put(p + Vector3.BACK * 0.16, Vector3(0.78, 0.97, 0.04), WAX if lit else 0x242220, FIRE if lit else WOOD)
	_m.put(p + Vector3.BACK * 0.2, Vector3(0.07, 1.04, 0.07), OAK)
	_m.put(p + Vector3(0, 0.09, 0.2), Vector3(0.84, 0.07, 0.07), OAK)
	for s: int in [-1, 1]:
		_m.put(p + Vector3(0, s * 0.6, 0.14), Vector3(1.27, 0.13, 0.27), CUT)
		_m.put(p + Vector3(s * 0.68, 0, 0.1), Vector3(0.3, 1.15, 0.09), trim, BOARDS)

func _lantern(x: float, z: float) -> void:
	_at(Vector3(x, 0, z), -signf(x) * 0.5 * PI)
	_m.put(Vector3.UP * 1.48, Vector3(0.19, 2.96, 0.19), OAK)
	_solid(Vector3.UP * 1.48, Vector3(0.19, 2.96, 0.19))
	_m.put(Vector3(0, 2.7, 0.37), Vector3(0.15, 0.16, 1.16), CUT)
	_m.beam(Vector3(0, 2.1, 0), Vector3(0, 2.72, 0.52), 0.09, OAK, WOOD)
	_m.put(Vector3(0, 2.39, 0.79), Vector3(0.32, 0.49, 0.32), 0xffc15a, FIRE)
	for y in [2.12, 2.63]:
		_m.put(Vector3(0, y, 0.79), Vector3(0.44, 0.09, 0.44), TAR, METAL)
	for s: int in [-1, 1]:
		for edge in [0.63, 0.95]:
			_m.put(Vector3(s * 0.16, 2.39, edge), Vector3(0.038, 0.49, 0.038), TAR, METAL)
	_light(Vector3(0, 2.28, 0.82), 6.8, 2.8)

func _fence(x: float, z: float, span: int) -> void:
	_at(Vector3(x, 0, z), PI * 0.5)
	var count := ceili(span / 1.6)
	for i in count + 1:
		var h := 1.16 + sin(i * 4.8) * 0.13
		var p := Vector3((float(i) / count - 0.5) * span, h * 0.5, 0)
		_m.put(p, Vector3(0.16, h, 0.16), OAK, WOOD, M.BOX, Basis(Vector3.BACK, 0.05 * cos(i)))
		_m.put(p + Vector3.UP * h * 0.5, Vector3(0.21, 0.2, 0.21), CUT, WOOD, M.SPIRE)
	for y in [0.35, 0.83]:
		_m.put(Vector3(0, y, 0.06), Vector3(span + 0.26, 0.12, 0.12), 0x71513a)
	_solid(Vector3(0, 0.48, 0.04), Vector3(span + 0.16, 0.96, 0.17))

func _cart(x: float, z: float, yaw: float) -> void:
	_at(Vector3(x, 0, z), yaw)
	_m.put(Vector3.UP * 0.69, Vector3(1.43, 0.16, 2.45), CUT, BOARDS)
	_solid(Vector3.UP * 0.74, Vector3(1.63, 1.02, 2.45))
	for s: int in [-1, 1]:
		_m.put(Vector3(s * 0.52, 0.57, 0.96), Vector3(0.12, 0.12, 4.48), OAK)
		for y in [0.88, 1.14]:
			_m.put(Vector3(s * 0.72, y, 0), Vector3(0.1, 0.19, 2.42), OAK)
		for end: int in [-1, 1]:
			_m.put(Vector3(s * 0.66, 0.99, end * 1.04), Vector3(0.12, 0.86, 0.13), CUT)
		var hub := Vector3(s * 0.93, 0.62, -0.22)
		for i in 12:
			var a := TAU * i / 12.0
			var rim := hub + Vector3(0, cos(a), sin(a)) * 0.59
			_m.beam(hub, rim, 0.049, CUT, WOOD)
			_m.beam(rim, hub + Vector3(0, cos(a + PI / 6), sin(a + PI / 6)) * 0.59, 0.094, TAR, WOOD)
	_m.put(Vector3(0, 0.62, -0.22), Vector3(2.13, 0.14, 0.14), TAR)
	for z_offset in [-0.56, 0.45]:
		var base := Vector3(0, 1.21, z_offset)
		_m.put(base, Vector3(0.86, 0.89, 0.86), 0x95623c, BOARDS, M.DRUM)
		for h in [-0.31, 0.31]:
			_m.put(base + Vector3.UP * h, Vector3(0.89, 0.09, 0.89), TAR, METAL, M.DRUM)

func _sheaf(p: Vector2) -> void:
	_at(Vector3(p.x, 0, p.y))
	_m.put(Vector3.UP * 0.98, Vector3(1.88, 2.1, 1.88), 0xb99454, REEDS, M.SPIRE)
	_m.put(Vector3.UP * 1.05, Vector3(1.0, 0.13, 1.0), OAK, WOOD, M.DRUM)
	_m.put(Vector3.UP * 1.95, Vector3(0.09, 1.19, 0.09), OAK)
	_solid(Vector3.UP * 0.61, Vector3(1.14, 1.22, 1.14))

func _well() -> void:
	_at(Vector3(6.7, 0, 5), -0.55)
	_m.put(Vector3.UP * 0.44, Vector3(2.31, 0.9, 2.31), ROCK, STONE, M.DRUM)
	_m.put(Vector3.UP * 0.9, Vector3(1.84, 0.02, 1.84), 0x151b1c, METAL, M.DRUM)
	_solid(Vector3.UP * 0.45, Vector3(2.05, 0.9, 2.05))
	for s: int in [-1, 1]:
		_m.put(Vector3(s, 1.75, 0), Vector3(0.19, 1.94, 0.21), OAK)
	_m.put(Vector3(0, 1.77, 0), Vector3(2.65, 0.22, 0.22), CUT)
	_m.put(Vector3(0, 1.38, 0), Vector3(0.048, 0.96, 0.048), TAR)
	_roof(1.02, 0.66, 2.51, 0.95, 0x664a33, SLATE)

func _belfry() -> void:
	_at(Vector3(-8.6, 0, -1), 0.58)
	_solid(Vector3.UP * 2.65, Vector3(4.34, 5.3, 4.34))
	_m.put(Vector3.UP * 2.65, Vector3(4.34, 5.3, 4.34), 0x62554a, STONE)
	_door(Vector3(0, 0, 2.17), 0x963c32)
	for i in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * i)
		var post := turn * Vector3(1.86, 0, 1.86)
		_m.put(post + Vector3.UP * 7.5, Vector3(0.34, 4.2, 0.34), OAK)
		_m.put(post + Vector3.UP * 5.67, Vector3(0.48, 0.31, 0.48), CUT)
		for s: int in [-1, 1]:
			_m.beam(post + Vector3.UP * 8.08, turn * Vector3(1.86 - (1 - s) * 0.74, 9.41, 1.86 - (1 + s) * 0.74), 0.21, CUT, WOOD)
		_m.put(turn * Vector3(0, 3.62, 2.18), Vector3(0.41, 1.31, 0.08), WAX, FIRE, M.BOX, turn)
	for h: float in [4.67, 9.37]:
		var rise := 0.83 if h < 5.0 else 2.02
		_m.put(Vector3.UP * h, Vector3(6.94, 0.23, 6.94), OAK, WOOD, M.DRUM)
		_m.put(Vector3.UP * (h + rise * 0.5), Vector3(7.31, rise, 7.31), 0x513f38, SLATE, M.SPIRE)
	_m.put(Vector3.UP * 5.41, Vector3(4.52, 0.22, 4.52), CUT)
	_m.put(Vector3.UP * 9.35, Vector3(4.61, 0.37, 4.61), CUT)
	_m.put(Vector3.UP * 11.84, Vector3(5.83, 4.63, 5.83), 0x42353a, SLATE, M.SPIRE)
	_m.put(Vector3.UP * 14.19, Vector3.ONE * 0.47, BRASS, METAL, M.BALL)
	_m.put(Vector3.UP * 14.58, Vector3(0.095, 1.81, 0.095), TAR, METAL)
	_m.put(Vector3.UP * 8.89, Vector3(0.31, 1.21, 0.31), TAR, METAL)
	_m.put(Vector3.UP * 8.04, Vector3(1.51, 1.35, 1.51), BRASS, METAL, M.BALL)
	_m.put(Vector3.UP * 7.65, Vector3(1.5, 0.96, 1.5), BRASS, METAL, M.DRUM)
	_m.put(Vector3.UP * 7.56, Vector3(2.21, 1.67, 2.21), BRASS, METAL, M.SPIRE)
	_m.put(Vector3.UP * 6.74, Vector3(2.24, 0.16, 2.24), BRASS, METAL, M.DRUM)
	_m.put(Vector3.UP * 6.47, Vector3.ONE * 0.43, TAR, METAL, M.BALL)
	_light(Vector3(0, 6.3, 1.2), 6.0, 4.0)
	_light(Vector3(0, 3.1, 3.1), 5.0, 2.1)

func _mill() -> void:
	_at(Vector3(11.6, 0, -3), -0.56)
	_solid(Vector3.UP * 4.38, Vector3(4.86, 8.76, 4.86))
	_m.put(Vector3.UP * 1.94, Vector3(4.86, 3.91, 4.86), ROCK, STONE)
	_m.put(Vector3.UP * 6.29, Vector3(5.2, 4.99, 5.2), 0x946843, BOARDS)
	_door(Vector3(0, 0, 2.43), 0x95532f)
	for i in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * i)
		var upper := turn * Vector3(2.56, 6.31, 2.56)
		_m.put(upper, Vector3(0.28, 5.0, 0.28), OAK)
		_m.beam(turn * Vector3(2.3, 2.0, 2.3), turn * Vector3(3.21, 3.82, 3.21), 0.26, OAK, WOOD)
		_m.put(turn * Vector3(0, 4.77, 3.28), Vector3(6.7, 0.13, 0.12), OAK, WOOD, M.BOX, turn)
		for j in range(-3, 4):
			_m.put(turn * Vector3(j, 4.28, 3.28), Vector3(0.12, 1.06, 0.12), OAK)
		for side: int in [-1, 1]:
			_m.beam(turn * Vector3(2.6 * side, 4.0, 2.61), turn * Vector3(-2.6 * side, 8.68, 2.61), 0.18, OAK, WOOD)
			_m.put(turn * Vector3(side * 1.67, 5.76, 2.63), Vector3(0.61, 0.97, 0.13), WAX, FIRE, M.BOX, turn)
	_m.put(Vector3.UP * 3.81, Vector3(6.87, 0.32, 6.87), OAK)
	_m.put(Vector3.UP * 8.74, Vector3(2.61, 2.73, 5.19), 0x855538, BOARDS, M.GABLE)
	_roof(2.61, 2.6, 8.74, 2.73, 0x764331, SLATE)
	_m.disc(Vector3(0, 7.77, 3.42), 0.61, 2.13, TAR, METAL)
	_light(Vector3(-1.27, 5.74, 3.34), 6.4, 3.4)
	_light(Vector3(1.42, 2.57, 2.89), 5.0, 2.0)
	_m.put(Vector3(1.42, 2.57, 2.44), Vector3(0.47, 0.81, 0.12), WAX, FIRE)
	_sails.transform = _frame.translated_local(Vector3(0, 7.77, 4.35))
	_village.add_child(_sails)
	_m.at(_sails)
	for i in 4:
		var turn := Basis(Vector3.BACK, i * PI * 0.5)
		_m.put(turn * Vector3(0, 2.67, 0), Vector3(0.21, 5.36, 0.23), TAR, WOOD, M.BOX, turn)
		_m.put(turn * Vector3(-1.14, 3.53, 0), Vector3(0.07, 3.76, 0.08), OAK, WOOD, M.BOX, turn)
		for rib in 9:
			var y := 1.69 + rib * 0.45
			_m.put(turn * Vector3(-0.49, y, 0.02), Vector3(1.61, 0.069, 0.13), OAK, WOOD, M.BOX, turn)
			if rib < 8 and (rib + 3 * i) % 11 != 0:
				_m.put(turn * Vector3(-0.59, y + 0.22, -0.073), Vector3(1.09, 0.45, 0.04), 0xb69e72, BOARDS, M.BOX, turn)
	_m.disc(Vector3(0, 0, 0.1), 0.94, 0.45, OAK, WOOD)
	_m.disc(Vector3(0, 0, 0.34), 0.45, 0.13, BRASS, METAL)

func _cross(p: Vector3, scale_factor: float, tint: int) -> void:
	_m.put(p + Vector3.UP * scale_factor, Vector3(0.15, 2.0, 0.16) * scale_factor, tint)
	_m.put(p + Vector3.UP * 1.45 * scale_factor, Vector3(1.15, 0.16, 0.19) * scale_factor, tint)
	_m.put(p + Vector3.UP * 0.78 * scale_factor, Vector3(0.74, 0.11, 0.17) * scale_factor, tint, WOOD, M.BOX, Basis(Vector3.BACK, -0.32))

func _chapel() -> void:
	var site := Vector3(-11.4, 0, -5)
	var yaw := 0.57
	_at(site, yaw)
	_solid(Vector3.UP * 2.5, Vector3(6.82, 5.0, 10.1))
	_m.put(Vector3.UP * 2.5, Vector3(6.82, 5.0, 10.1), 0x998e84, STONE)
	_m.put(Vector3.UP * 0.4, Vector3(7.23, 0.89, 10.44), 0x5b5757, STONE)
	_m.put(Vector3.UP * 5, Vector3(3.41, 4.83, 10.1), 0x664a3c, BOARDS, M.GABLE)
	_roof(3.41, 5.05, 5.0, 4.83, 0x314046, SLATE)
	_door(Vector3(0, 0, 5.05), BRASS)
	_m.put(Vector3(0, 2.48, 5.1), Vector3(1.14, 1.14, 0.38), OAK, WOOD, M.ARCH)
	_m.disc(Vector3(0, 6.44, 5.11), 2.13, 0.31, TAR, WOOD)
	_m.disc(Vector3(0, 6.44, 5.29), 1.73, 0.09, 0xff8039, FIRE)
	for i in 4:
		_m.put(Vector3(0, 6.44, 5.37), Vector3(1.86, 0.094, 0.09), OAK, WOOD, M.BOX, Basis(Vector3.BACK, i * PI / 4))
	_m.disc(Vector3(0, 6.44, 5.44), 0.51, 0.15, BRASS, METAL)
	_light(Vector3(0, 5.76, 6.24), 6.84, 3.63)
	_light(Vector3(2.3, 2.12, 5.83), 6.11, 2.35)
	for s: int in [-1, 1]:
		_at(site, yaw)
		_lancet(Vector3(s * 2.19, 2.68, 5.05))
		_at(site, yaw + s * PI * 0.5)
		for x in [-3.1, 0.0, 3.1]:
			_lancet(Vector3(x, 2.68, 3.41))
		for x in [-4.84, -1.55, 1.55, 4.84]:
			_m.put(Vector3(x, 2.28, 3.44), Vector3(0.48, 4.56, 0.57), 0x665f59, STONE)
	_at(site, yaw)
	_cross(Vector3(0, 9.77, 5.18), 0.95, CUT)
	var base := Vector3(0, 7.49, -1.97)
	_m.put(base + Vector3.UP * 1.69, Vector3(3.35, 3.84, 3.35), OAK, BOARDS, M.DRUM)
	for i in 10:
		var turn := Basis(Vector3.UP, TAU * i / 10.0)
		_m.put(base + turn * Vector3(0, 2.83, 1.66), Vector3(0.37, 1.05, 0.09), WAX, FIRE, M.BOX, turn)
	_m.put(base + Vector3.UP * 3.63, Vector3(4.07, 0.31, 4.07), CUT, WOOD, M.DRUM)
	_m.put(base + Vector3.UP * 4.92, Vector3(4.16, 3.34, 4.16), COPPER, METAL, M.BALL)
	_m.put(base + Vector3.UP * 6.55, Vector3(3.58, 2.74, 3.58), COPPER, METAL, M.SPIRE)
	_m.put(base + Vector3.UP * 7.92, Vector3.ONE * 0.56, BRASS, METAL, M.BALL)
	_cross(base + Vector3.UP * 7.98, 1.18, BRASS)

func _lancet(p: Vector3) -> void:
	_m.put(p, Vector3(1.09, 2.21, 0.28), TAR)
	_m.put(p + Vector3.BACK * 0.16, Vector3(0.8, 2.07, 0.06), WAX, FIRE)
	_m.put(p + Vector3(0, 1.03, 0.16), Vector3(0.41, 0.56, 0.06), WAX, FIRE, M.FAN)
	_m.put(p + Vector3(0, 1.04, 0.13), Vector3(0.53, 0.71, 0.24), TAR, WOOD, M.ARCH)
	_m.put(p + Vector3(0, 0.13, 0.22), Vector3(0.08, 2.7, 0.09), OAK)
	for y in [-0.5, 0.3, 1.03]:
		_m.put(p + Vector3(0, y, 0.21), Vector3(0.88, 0.08, 0.09), OAK)

func _churchyard() -> void:
	_fence(5.14, 5, 6)
	_fence(5.14, -6, 8)
	for row in 5:
		for col in 3:
			var i := row * 3 + col
			var foot := Vector3(6.88 + col * 3.12 + 0.23 * sin(i), 0, 6.7 - row * 3.6 + cos(i) * 0.26)
			_at(foot, -0.76 + 0.25 * sin(i))
			_m.put(Vector3(0, 0.089, 0.56), Vector3(0.93, 0.21, 1.99), 0x4d4641, STONE)
			if i % 4 == 0:
				_m.put(Vector3.UP * 0.63, Vector3(0.81, 1.26, 0.37), ROCK, STONE)
				_m.put(Vector3.UP * 1.24, Vector3(0.4, 0.39, 0.37), ROCK, STONE, M.FAN)
				_cross(Vector3(0, 0.43, 0.18), 0.48, TAR)
				_solid(Vector3.UP * 0.71, Vector3(0.81, 1.42, 0.37))
			else:
				var scale_factor := 0.84 + 0.26 * cos(i * 3.1)
				_cross(Vector3.ZERO, scale_factor, OAK)
				_solid(Vector3.UP * scale_factor, Vector3(0.16, 2.0, 0.16) * scale_factor)
			if i % 3 == 0:
				_m.put(Vector3(0.26, 0.34, 0.45), Vector3(0.19, 0.32, 0.19), 0xc13e1e, FIRE, M.DRUM)
				_m.put(Vector3(0.26, 0.54, 0.45), Vector3(0.11, 0.25, 0.11), WAX, FIRE, M.SPIRE)
				if row == 2:
					_light(Vector3(0.26, 0.72, 0.45), 4.46, 1.48)
