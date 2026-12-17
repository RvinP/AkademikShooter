extends "res://ward_gallery.gd"

const Scenery = preload("res://ward_scenery.gd")
const AMBER := 0xf2bc73
const ICE := 0x92c6cb
const EXIT := 0x8cdfb7
const ALARM := 0xff3926
const BOUNDS := Rect2(-55.5, -47.25, 111, 121.5)
const GATE := Vector3(0, 0, -43)
const RUNE := Vector3(0, 0, -17)
const EMBER := 0xff7532
const STOREY := 3.4

class Shard extends Node3D:
	var velocity: Vector3

var layout_seed: int = randi()
var panels: Array[StaticBody3D] = []
var windows: Array[Vector3] = []
var rune: Node3D
var _glyph: Node3D
var _phase := 0.0
var _shards: Array[Shard] = []
var _batch: Node3D
var _copies: Dictionary[Node3D, Array] = {}
var _torch: SpotLight3D
static var _grain: ImageTexture
var _surface := ShaderMaterial.new()
var _emergency: Array[OmniLight3D] = []
var _voltage := 1.0

func _piece(host: Node3D, pos: Vector3, size: Vector3, tint: int, finish: int = PAINT, turn: Basis = Basis.IDENTITY, profile: int = BLOCK) -> void:
	if _batch:
		super(_batch, host.global_transform * pos, size, tint, finish, host.global_basis * turn, profile)
	else:
		super(host, pos, size, tint, finish, turn, profile)

func _finish_meshes() -> void:
	if not _grain:
		var pixels := PackedByteArray()
		pixels.resize(256 * 256)
		for i in pixels.size():
			pixels[i] = _rng.randi() & 255
		var image := Image.create_from_data(256, 256, false, Image.FORMAT_L8, pixels)
		image.generate_mipmaps()
		_grain = ImageTexture.create_from_image(image)
	_surface.shader = preload("res://ward.gdshader")
	_surface.set_shader_parameter("grain", _grain)
	for host in _streams:
		var visual := MeshInstance3D.new()
		visual.mesh = _streams[host].commit()
		visual.material_override = _surface
		host.add_child(visual)
	_streams.clear()
	_shapes.clear()
	for original in _copies:
		var sites := _copies[original]
		original.transform = sites.pop_back()
		for placement in sites:
			var copy := original.duplicate() as Node3D
			copy.transform = placement
			add_child(copy)
	_copies.clear()
	for light: OmniLight3D in find_children("*", "OmniLight3D", true, false):
		light.distance_fade_enabled = true
		light.distance_fade_begin = 20
		light.distance_fade_length = 9
	for label: Label3D in find_children("*", "Label3D", true, false):
		label.visibility_range_end = 34
		label.visibility_range_end_margin = 3

func _layout() -> void:
	_layout_rng.seed = layout_seed
	var bedrooms := [_study, _infirmary, _quarters, _baggage]
	_solid(Vector3(0, -0.1, 13.5), Vector3(110, 0.2, 120))
	_slab(0, -22, 36, 73.5, HEIGHT)
	_partition(0, 73.62, 110, 0.24)
	for side: int in [-1, 1]:
		_slab(side * 36.5, -46.5, 37, -22, 3.32)
		_slab(side * 25.5,-22,15,73.5,HEIGHT-0.2)
		_slab(side * 47,-22,16,73.5,HEIGHT-0.2)
		_slab(side * 36,-22,6,13,HEIGHT)
		_slab(side * 36,13,6,73.5,HEIGHT*2)
		_gallery(side)
		_sign(Vector3(side*34.52,3.25,13),"↑  PIĘTRO",AMBER,PI,2.53)
		_sign(Vector3(side*37.48,3.25,72),"↑  PIĘTRO",AMBER,0,2.53)
		_partition(side * 36.5, -46.62, 37, 0.24)
		_partition(side * 55.12, 13.5, 0.24, 120)
		_wing(side, AMBER if side < 0 else ICE, bedrooms)
		_rod(self, Vector3(side * 2.8, 4.36, -22), Vector3(side * 2.8, 4.36, 73.5), 0.09, BRASS)
		for z in range(-20, 74, 4):
			_piece(self, Vector3(side * 2.8, 4.57, z), Vector3(0.06, 0.46, 0.06), INK, STEEL)
			_rod(self, Vector3(side * 2.8, 4.36, z - 0.04), Vector3(side * 2.8, 4.36, z + 0.04), 0.107, TRIM)
			if z < 17:
				_piece(self, Vector3(side * 0.34, 0.004, z), Vector3(0.84, 0.006, 0.083), 0x397d72, PAINT, Basis(Vector3.UP, -side * 0.6))
		_annex(side)
	_reception()
	_wards()
	for z in [-15, -8, 0, 8, 16, 23, 35, 44, 58, 69]:
		_fluorescent(0, z, ALARM if z in [-8, 8, 23, 44, 69] else 0xc3e6ee)
	_common_room()
	_laundry()
	_entrance()
	_courtyard()
	_ruins()
	preload("res://eclipse.gd").apply_to(self)
	var world: WorldEnvironment = find_children("*", "WorldEnvironment", false, false)[0]
	world.environment.ambient_light_color = Color("96b4c6")
	world.environment.ambient_light_energy = 0.27
	world.environment.fog_light_color = Color("465361")
	world.environment.fog_light_energy = 0.37
	world.environment.fog_density = 0.018

func _slab(x: float, start: float, width: float, end: float, height: float) -> void:
	_solid(Vector3(x, height + 0.1, (start + end) / 2), Vector3(width, 0.2, end - start))
	var cols := ceili(width / 13)
	var rows := ceili((end - start) / 10)
	var size := Vector3(width / cols, 0.2, (end - start) / rows)
	for row in rows:
		for col in cols:
			var bay := _group(self, Vector3(x + (col - (cols - 1) * 0.5) * size.x, 0, start + (row + 0.5) * size.z))
			_piece(bay, Vector3.DOWN * 0.1, size, 0x8a9081, TILE)
			_piece(bay, Vector3.UP * (height + 0.1), size, 0x889390, PLASTER)

func _partition(x: float, z: float, width: float, depth: float, doorway := false, height := HEIGHT) -> void:
	var h := height - 3 if doorway else height
	var size := Vector3(width, h, depth)
	var wall := _solid(Vector3(x, height - h / 2, z), size)
	_piece(wall, Vector3.ZERO, size, 0x636f65 if doorway else 0xbbb5a2, PLASTER)
	if doorway:
		return
	var normal := Vector3.RIGHT if width < depth else Vector3.BACK
	var span := Vector3(width, 0, depth)
	var foot := Vector3.DOWN * h * 0.5
	_piece(wall, foot + Vector3.UP * 0.68, span + normal * 0.012 + Vector3.UP * 1.36, 0x45625a, PLASTER)
	_piece(wall, foot + Vector3.UP * 1.36, span + normal * 0.02 + Vector3.UP * 0.052, TRIM, STEEL)
	_piece(wall, foot + Vector3.UP * 0.09, span + normal * 0.045 + Vector3.UP * 0.18, INK, PAINT)
	_piece(wall, foot + Vector3.UP * 0.86, span + normal * 0.07 + Vector3.UP * 0.123, 0x614d39, WOOD)

func _wing(side: int, tint: int, bedrooms: Array) -> void:
	var x := side * 6.0
	var hall := "ŚWIETLICA" if side < 0 else "PRALNIA"
	_sign(Vector3(x, 2.17, 1.88), "POKOJE  217 – 220", tint, PI)
	_sign(Vector3(x, 3.06, -1.88), hall, tint)
	_sign(Vector3(x, 2.17, -14.12), hall, tint, PI)
	_sign(Vector3(side * 11, 2.1, -22), "WYJŚCIE   →" if side < 0 else "←   WYJŚCIE", EXIT)
	for z in [-16, -8, 0, 8, 16]:
		_fluorescent(side * 11, z, ALARM if z == -8 else tint)
	for z in [-14, -2, 2]:
		_partition(x, z, 5.64, 0.24)
	for z: int in [-8, 8]:
		_partition(side * 18.12, z, 0.24, 12.24)
		for end in [-1, 1]:
			_partition(side * 15.75, z + end * 6, 4.5, 0.24)
			_poster(Vector3(side * 15.75, 1.78, z + end * 6.12), 0.0 if end > 0 else PI, z > 0)
		if side > 0 and z < 0:
			_desk(15.75, -13.44)
			_chair(15.75, -12.68)
			_shelf(Vector3(15.75, 1.58, -13.88), 0)
			_lockers(17.67, -6.5, 6, -PI / 2)
		elif side > 0:
			_sofa(15.75, 13.33, -1)
			_dispatch(15.8, _layout_rng.randf_range(5.2, 8))
		elif z < 0:
			_rack(-15.8, -13.53)
			_screen(-15.4, -7, 3.7, PI / 2)
			_gurney(-16.5, -4.4)
		else:
			_lockers(-17.68, 6, 9, PI / 2)
			_rack(-15.6, 11.6, PI)
			_trail(-15, 8, 0.21)
		_light(Vector3(side * 15.75, 3.25, z), "bcd7ff", 3.5, 7.0)
		if z > 0 or side < 0:
			_piece(self, Vector3(x, 0.003, z), Vector3(5.4, 0.006, 12), 0x946043, PARQUET)
		for edge in [3.3, 8.7]:
			var wall_x: float = side * edge
			var shift := 0.0 if z < 0 else 0.72 * _layout_rng.randi_range(-1, 1)
			var opening := 2.8 if z < 0 else 2.08
			_partition(wall_x, z + shift, 0.24, 6 - opening)
			for end: int in [-1, 1]:
				var door := z + end * 3 + shift
				var length := 2.88 - opening / 2 - shift * end
				_partition(wall_x, z + end * (5.88 - length / 2), 0.24, length)
				_partition(wall_x, door, 0.24, opening, true)
				_jambs(wall_x, door, opening, PI / 2)
				var number := (217 if end > 0 else 219) + int(side > 0)
				var face := -side if edge == 3.3 else side
				_sign(Vector3(wall_x + face * 0.12, 3.38, door), str(number) if z > 0 else hall, tint, face * PI / 2, opening)
	_partition(x, 8, 5.16, 0.24)
	for z in [5, 11]:
		var furnish: Callable = bedrooms.pop_at(_layout_rng.randi_range(0, bedrooms.size() - 1))
		_fit(furnish.bind(side, z), [Transform3D.IDENTITY])
		_rod(self, Vector3(x, HEIGHT, z), Vector3(x, 3, z), 0.016, INK)
		_pendant(x, z)

func _study(side: int, z: float) -> void:
	var x := side * 6.0
	_desk(x, z - 2.45)
	_chair(x - 0.33, z - 1.52)
	_shelf(Vector3(x, 1.6, z - 2.88), 0)
	_bed(side, z + 2.24)
	_piece(self, Vector3(x, 0.014, z), Vector3(3.12, 0.012, 1.8), 0x5c4235, FABRIC)

func _infirmary(side: int, z: float) -> void:
	var x := side * 6.0
	_dispatch(x + 0.9, z - 2.34)
	_gurney(x - 0.76, z + 1.95, true)
	_screen(x + 0.59, z + 1.3, 2.68, PI / 2)
	_trail(x - 0.48, z, 0.23)

func _quarters(side: int, z: float) -> void:
	var x := side * 6.0
	_bed(side, z - 2.21)
	_lockers(x + side * 1.44, z - 2.49, 3)
	_sofa(x + 0.44, z + 2.3, -1)
	_poster(Vector3(x - 0.78, 1.68, z + 2.88), PI, true)
	_chair(x - 1.41, z + 1.47)

func _baggage(side: int, z: float) -> void:
	var x := side * 6.0
	_rack(x + 0.82, z - 2.52)
	_lockers(x - 0.43, z + 2.55, 7, PI)
	_rack(x - 0.59, z - 0.05, PI / 2)
	_trail(x + 0.84, z, 0.44)

func _sign(pos: Vector3, text: String, tint: int, yaw := 0.0, width := 3.72) -> void:
	var signboard := _group(self, pos, yaw)
	_piece(signboard, Vector3(0, 0, 0.04), Vector3(width, 0.66, 0.08), INK, STEEL)
	_piece(signboard, Vector3(0, 0, 0.085), Vector3(width - 0.11, 0.55, 0.012), tint, GLOW)
	_label(signboard, Vector3(0, 0, 0.1), text, 0.34, INK)

func _fluorescent(x: float, z: float, tint: int) -> void:
	var lamp := _group(self, Vector3(x, 3.93, z))
	_piece(lamp, Vector3.ZERO, Vector3(2.42, 0.12, 0.43), TRIM, STEEL)
	var emergency := tint == ALARM
	for side in [-1, 1]:
		_rod(lamp, Vector3(side * 0.86, 0, 0), Vector3(side * 0.86, 0.87, 0), 0.014, INK)
		_piece(lamp, Vector3(side * 1.16, -0.072, 0), Vector3(0.094, 0.14, 0.413), INK, STEEL)
		_rod(lamp, Vector3(-1.16, -0.08, side * 0.11), Vector3(1.16, -0.08, side * 0.11), 0.043, tint, Scenery.EMERGENCY if emergency else GLOW)
	if emergency:
		for i in range(-4, 5):
			_piece(lamp, Vector3(i * 0.242, -0.132, 0), Vector3(0.027, 0.021, 0.41), INK, STEEL)
		_alarm_lamp(lamp, Vector3.DOWN * 0.48, 7.5)
	else:
		_light(Vector3(x, 3.51, z), String.num_int64(tint, 16), 5.6, 7.2, x == 0 and z == 16)

func _alarm_lamp(host: Node3D, pos: Vector3, radius: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = Color("ff2c18")
	light.light_energy = 3.1
	light.omni_range = radius
	light.omni_attenuation = 1.04
	host.add_child(light)
	_emergency.append(light)

func _trail(x: float, z: float, yaw := 0.0) -> void:
	super(x, z, yaw)
	var host := _batch if _batch else self
	Scenery.spill(_streams[host], Vector3(x, 0.008, z), yaw, Vector2(0.42, 0.91))

func _growth(at: Vector3, yaw: float, size: float) -> void:
	var breach := _group(self, at, yaw)
	for i in 9:
		var chip := Vector3(sin(i * 42.0) * 0.71 * size, 0.02 - at.y, 0.23 + 0.21 * sin(i * 14.0))
		_piece(breach, chip, Vector3(0.06 + 0.024 * (i % 4), 0.037, 0.087), 0xa59a86, PLASTER, Basis(Vector3.UP, i))
	Scenery.rupture(_streams[breach], Vector3.ZERO, 0, size)

func _reception() -> void:
	_partition(0, 22.12, 14, 0.24)
	_sign(Vector3(0, 2.43, 22), "DS  2   •   PARTER", AMBER, PI)
	_board(Vector3(0, 1.41, 22), PI)
	_sign(Vector3(0, 2.22, 22.24), "←   DYŻURKA   →", EXIT)
	for side: int in [-1, 1]:
		var x := side * 6.0
		_glazing(x, 14, 5.64, side > 0)
		_sign(Vector3(x - side * 0.74, 2.84, 14.12), "DYŻURKA" if side < 0 else "SALA CHORYCH", AMBER if side < 0 else 0xc98a60, 0, 3.14)
		_piece(self, Vector3(side * 3.18, 1.58, 14.07), Vector3(0.28, 3.16, 0.42), TRIM, STEEL)
		_piece(self, Vector3(side * 3.18, 0.71, 14.288), Vector3(0.22, 1.42, 0.024), INK, STEEL)
		for i in 6:
			_piece(self, Vector3(side * 3.18, 0.16 + 0.22 * i, 14.31), Vector3(0.23, 0.086, 0.012), BRASS, PAINT, Basis(Vector3.BACK, side * 0.45))
		_piece(self, Vector3(side * 2.56, 2.52, 13.45), Vector3(1.26, 0.51, 0.14), INK, STEEL)
		_piece(self, Vector3(side * 2.56, 2.52, 13.53), Vector3(1.04, 0.41, 0.028), AMBER if side < 0 else ICE, GLOW)
		_label(self, Vector3(side * 2.56, 2.52, 13.56), "217" if side < 0 else "218", 0.375, INK)
	_partition(0, 14, 6.36, 0.24, true)
	_sign(Vector3(0, 3.4, 14.12), "↑   PODWÓRZE", EXIT, 0, 3.12)
	_piece(self, Vector3(-5.65, 1.02, 14.31), Vector3(4.44, 0.085, 0.52), OAK, WOOD)
	for size in [Vector3(0.83, 0.25, 0.05), Vector3(0.25, 0.83, 0.06)]:
		_piece(self, Vector3(-4.48, 3.84, 14.16), size, ALARM, Scenery.EMERGENCY)
	for i in 4:
		var turn := Basis(Vector3.BACK, [-0.31, 0.11, 0.35, -0.065][i])
		var plank := Vector3(5.27, 1.32 + i * 0.27, 14.17 + i * 0.06)
		_piece(self, plank, Vector3(3.78, 0.205, 0.06), 0x865531 if i % 2 else 0x694939, WOOD, turn)
		for end in [-1.72, 1.72]:
			_piece(self, plank + turn * Vector3(end, 0.03, 0.035), Vector3.ONE * 0.036, INK, STEEL, turn)
	for i in 5:
		_piece(self, Vector3(-4.3, 1.072 + 0.018 * i, 14.35), Vector3(0.27, 0.018, 0.33), WALL if i % 2 else OAK, FABRIC, Basis(Vector3.UP, 0.28 * i))
	_rod(self, Vector3(-6.48, 2.45, 14.31), Vector3(-3.17, 2.45, 14.31), 0.029, TRIM)
	Scenery.curtain(_streams[self], Vector3(-4.09, 2.46, 14.31), 1.54, 1.28)
	Scenery.curtain(_streams[self], Vector3(-6.03, 2.46, 14.31), 0.66, 1.19)
	_growth(Vector3(4.47, 1.81, 14.29), 0, 0.94)
	_growth(Vector3(-2.56, 3.72, 14.125), 0, 0.71)
	_growth(Vector3(3.17, 1.87, -7.5), -PI / 2, 0.91)
	Scenery.spill(_streams[self], Vector3(2.93, 0.003, 15.21), -0.34, Vector2(1.35, 0.73))
	Scenery.spill(_streams[self], Vector3(-1.16, 0.004, 12.93), 0.21, Vector2(0.74, 1.1))
	_rod(self, Vector3(-3.1, 2.06, 14.32), Vector3(-3.1, 2.71, 14.32), 0.068, ALARM, Scenery.EMERGENCY)
	for band in 6:
		var y := 2.05 + band * 0.131
		_rod(self, Vector3(-3.1, y, 14.32), Vector3(-3.1, y + 0.029, 14.32), 0.091, INK)
	_alarm_lamp(self, Vector3(-3.04, 2.28, 14.91), 5.7)
	_light(Vector3(3.42, 2.18, 15.03), "c1e0e7", 4.1, 4.45)
	_gurney(3.43, 15.18, true)
	_board(Vector3(-3.165, 1.68, 7.94), PI / 2)
	_poster(Vector3(3.165, 1.68, 7.94), -PI / 2, true)
	for i in 15:
		var paper := Vector3(_rng.randf_range(1.1, 3.2) * (-1 if i % 3 else 1), 0.002 + i * 0.0003, _rng.randf_range(14.7, 18.1))
		var turn := Basis(Vector3.UP, _rng.randf_range(-1.5, 1.5))
		_piece(self, paper, Vector3(0.21, 0.001, 0.296), 0xbeb9a3, PAINT, turn)
		for line in 6:
			_piece(self, paper + turn * Vector3(-0.02, 0.001, -0.104 + line * 0.023), Vector3(0.123, 0.0006, 0.008), 0x524e42, PAINT, turn)

func _glazing(x: float, z: float, width: float, barred: bool, height := HEIGHT) -> void:
	var frame := _solid(Vector3(x, height / 2, z), Vector3(width, height, 0.24))
	var foot := Vector3.DOWN * height * 0.5
	_piece(frame, foot + Vector3.UP * 0.5, Vector3(width, 1, 0.24), GREEN, PLASTER)
	_piece(frame, Vector3.UP * 1.2, Vector3(width, height - 2.4, 0.24), 0xadb3a6, PLASTER)
	_piece(frame, foot + Vector3.UP * 1.7, Vector3(width, 1.4, 0.06), 0x476879 if barred else 0xc79055, GLASS)
	for y in [1, 2.09, 2.4]:
		_piece(frame, foot + Vector3.UP * y, Vector3(width, 0.075, 0.31), 0x37423c, STEEL)
	var count := ceili(width / (0.25 if barred else 1.25))
	for i in count + 1:
		_piece(frame, foot + Vector3((i / float(count) - 0.5) * (width - 0.06), 1.7, 0), Vector3(0.052, 1.4, 0.24), INK, STEEL)

func _gurney(x: float, z: float, occupied := false) -> void:
	var bed := _solid(Vector3(x, 0.49, z), Vector3(2.16, 0.98, 0.88))
	_piece(bed, Vector3(0, 0.121, 0), Vector3(2.14, 0.096, 0.86), 0x837e66, STEEL)
	_piece(bed, Vector3(0, 0.235, 0), Vector3(2.04, 0.145, 0.835), 0xb9b59f, FABRIC)
	if occupied:
		var top := Vector3.UP * 0.31
		Scenery.shroud(_streams[_batch if _batch else bed], bed.position + top if _batch else top)
		_rod(bed, Vector3(-1.05, 0.49, 0.26), Vector3(-1.085, 0.27, 0.27), 0.005, IVORY)
		_piece(bed, Vector3(-1.089, 0.193, 0.27), Vector3(0.012, 0.162, 0.106), IVORY, PAINT, Basis(Vector3.RIGHT, 0.12))
		for i in 4:
			_piece(bed, Vector3(-1.096, 0.177 + 0.016 * i, 0.27), Vector3(0.003, 0.005, 0.079), INK)
	else:
		_piece(bed, Vector3(0.71, 0.356, 0), Vector3(0.47, 0.177, 0.71), WALL, FABRIC, Basis(Vector3.UP, 0.14), SOFT)
		_piece(bed, Vector3(-0.32, 0.33, 0), Vector3(1.29, 0.065, 0.895), 0x59726d, FABRIC)
		_piece(bed, Vector3(-0.32, 0.179, 0.432), Vector3(1.29, 0.34, 0.04), 0x59726d, FABRIC)
	for side in [-1, 1]:
		var end: float = side * 1.045
		_rod(bed, Vector3(end, 0.49, -0.395), Vector3(end, 0.49, 0.395), 0.033, WALL)
		for edge in [-0.395, 0.395]:
			_rod(bed, Vector3(end, 0.09, edge), Vector3(end, 0.49, edge), 0.03, WALL)
			var wheel := Vector3(end * 0.82, -0.39, edge)
			_rod(bed, wheel, wheel + Vector3.UP * 0.49, 0.035, TRIM)
			_rod(bed, wheel - Vector3.BACK * 0.04, wheel + Vector3.BACK * 0.04, 0.098, INK)
			_rod(bed, wheel - Vector3.BACK * 0.045, wheel + Vector3.BACK * 0.045, 0.045, WALL)
		_rod(bed, Vector3(-0.85, -0.19, side * 0.395), Vector3(0.85, -0.19, side * 0.395), 0.029, IVORY)
	_rod(bed, Vector3(0.87, 0.1, -0.4), Vector3(0.87, 1.61, -0.4), 0.017, IVORY)
	_rod(bed, Vector3(0.64, 1.61, -0.4), Vector3(0.96, 1.61, -0.4), 0.017, IVORY)
	_piece(bed, Vector3(0.7, 1.44, -0.4), Vector3(0.155, 0.334, 0.071), IVORY, PAINT)
	_piece(bed, Vector3(0.7, 1.39, -0.4), Vector3(0.16, 0.169, 0.074), 0x6a101b, Scenery.BLOOD)
	_piece(bed, Vector3(0.7, 1.426, -0.358), Vector3(0.104, 0.062, 0.008), IVORY)
	for side in [-1, 1]:
		_piece(bed, Vector3(0.7, 1.426, -0.352), Vector3(0.029 + side * 0.016, 0.029 - side * 0.016, 0.006), 0x981e17)
	var tube := Vector3(0.7, 1.275, -0.4)
	for point: Vector3 in [Vector3(0.7, 1.16, -0.4), Vector3(0.59, 0.67, -0.43), Vector3(0.51, 0.37, -0.429), Vector3(0.38, 0.28, -0.435), Vector3(0.18, 0.32, -0.39)]:
		_rod(bed, tube, point, 0.008, 0x872227, Scenery.BLOOD)
		tube = point

func _annex(side: int) -> void:
	var tint := AMBER if side < 0 else ICE
	var title := "MIECZ UBOJOWY" if side < 0 else "PISTOLETY"
	var direction := "←   " + title if side < 0 else title + "   →"
	_sign(Vector3(side * 6, 2.18, -1.88), direction, tint, 0, 4.88)
	_sign(Vector3(side * 1.48, 3.14, 5.9), "←   MIECZ" if side < 0 else "PISTOLETY   →", tint, 0, 2.92)
	for x in [0.42, 2.5]:
		_rod(self, Vector3(side * x, 3.45, 5.9), Vector3(side * x, HEIGHT, 5.9), 0.019, INK)
	for x: int in [18, 32, 40]:
		var gate := side * x
		_partition(gate, 0, 0.32, 5.8, true)
		for edge in [-1, 1]:
			_partition(gate, edge * 2.44, 0.32, 1.08)
		_sign(Vector3(gate - side * 0.16, 3.39, 0), "GWOŹDZIARKA" if x == 32 else ("A   /   OBSERWACJA" if side < 0 else "B   /   IZOLATKI"), tint, -side * PI / 2, 4.65)
		_sign(Vector3(gate + side * 0.16, 3.39, 0), "↑   HOL GŁÓWNY", EXIT, side * PI / 2, 4.2)
	for edge: int in [-1, 1]:
		for offset: float in [33.78, 38.22]:
			_glazing(side * offset, edge * 2.9, 1.56, true)
		_partition(side * 36, edge * 2.9, 2.88, 0.24, true)
		_sign(Vector3(side*36,3.39,edge*2.78),"↑  SCHODY" if edge > 0 else "MAGAZYN",tint,PI if edge > 0 else 0,3.45)
		_lockers(side * (36 + 2.21 * edge), edge * 2.47, 3, PI if edge > 0 else 0.0)
	for x in [18, 26, 36, 45, 52]:
		_fluorescent(side * x, 0, ALARM if x == 26 else tint)
	for z in [-17, -8, 9, 17, 26, 37, 46, 55, 66]:
		if z < 13:
			_fluorescent(side * 36,z,ALARM if z == -8 else 0xb2d9ed)
		_window(Vector3(side * 55, 1.77, z), -side * PI / 2)
	_growth(Vector3(side * 33.71, 1.83, -2.78), 0, 0.71)
	for z in [-12, 22, 52]:
		_growth(Vector3(side * 54.99, 2.17, z), -side * PI / 2, 1.16)
	for x in [23, 36, 48]:
		var pos := Vector3(x * side, 3.25, -34.35)
		_piece(self, pos, Vector3(2.44, 0.14, 0.42), TRIM, STEEL)
		_piece(self, pos + Vector3.DOWN * 0.087, Vector3(2.26, 0.04, 0.31), 0xa2e9ff, GLOW)
		_light(pos + Vector3.DOWN * 0.35, "a2e9ff", 5.1, 8.9)
	_sign(Vector3(side * 18.55, 2.94, -34.35), "PODWÓRZE", EXIT, side * PI / 2, 3.34)
	for z in [27, 45, 63]:
		_partition(side * 17.5, z, 0.85, 0.85)
		_fluorescent(side * 17.5, z - 7.9, tint)
		_sign(Vector3(side * 17.5, 2.2, z + 0.43), "↑  HOL", EXIT, 0, 1.42)
	_window(Vector3(side * 11, 1.77, 73.5), PI)
	_board(Vector3(side * 3, 1.75, 73.5), PI)

func _wards() -> void:
	var main: Array[Vector3] = []
	var annex: Array[Vector3] = []
	for side: int in [-1, 1]:
		for x in [27, 45]:
			for z in [-40.5, -28.3]:
				annex.append(Vector3(side * x, 0, z))
			for z in [-9, 9, 27, 45, 63]:
				main.append(Vector3(side * x, 0, z))
		for z in [31, 47, 63]:
			main.append(Vector3(side * 9, 0, z))
	_distribute(main, 5.8, {
		"OBSERWACJA": _observation, "ARCHIWUM": _archive, "APTEKA": _pharmacy,
		"POCZEKALNIA": _waiting, "SZATNIA": _changing, "IZOLATKA": _isolation,
		"CZYTELNIA": _reading
	})
	_distribute(annex, 3.82, {
		"REJESTRACJA": _intake, "DEPOZYT": _deposit,
		"REHABILITACJA": _recovery, "OPATRUNKI": _dressings
	})

func _distribute(sites: Array[Vector3], depth: float, layouts: Dictionary) -> void:
	var shells := [Vector4(0, 0, INF, 0), Vector4(-2.25, 1.5, 2.25, INF),
			Vector4(-1.5, INF, INF, -1.5), Vector4(0, -1.5, -2.25, 1.5)]
	var placements: Array[Array] = []
	var titles := layouts.keys()
	var rooms := {}
	var available := {}
	for shell in shells:
		placements.append([])
	for i in titles.size():
		var title: String = titles.pop_at(_layout_rng.randi_range(0, titles.size() - i - 1))
		titles.append(title)
		rooms[title] = []
		available[title] = range(shells.size())
	for i in sites.size():
		var title: String = titles[i % titles.size()]
		var options: Array = available[title]
		var plan: int = options.pop_at(_layout_rng.randi_range(0, options.size() - 1))
		var turn := Basis(Vector3.UP, PI) if _layout_rng.randi() % 2 else Basis.IDENTITY
		var placement := Transform3D(turn, sites[i])
		placements[plan].append(placement)
		rooms[title].append(placement)
	for plan in shells.size():
		if not placements[plan].is_empty():
			_fit(_enclosure.bind(depth, shells[plan]), placements[plan])
	for title in rooms:
		_fit(layouts[title], rooms[title], title, depth)

func _fit(build: Callable, sites: Array, title := "", depth := 0.0) -> void:
	_batch = _group(self, Vector3.ZERO)
	_copies[_batch] = sites
	var first := get_child_count()
	build.call()
	if not title.is_empty():
		_sign(Vector3(3.64, 2.76, -depth - 0.12), title, ICE, PI, 3.48)
	while get_child_count() > first:
		get_child(first).reparent(_batch, false)
	_batch = null

func _enclosure(depth: float, doors: Vector4) -> void:
	var low := depth < 4
	var height := 3.32 if low else HEIGHT
	var gap := 2.12 if doors.z == INF else 2.68
	for side in [-1, 1]:
		var entry := doors.x if side < 0 else doors.z
		if entry == INF:
			_partition(0, depth, 11.92, 0.24, false, height)
		else:
			_partition(entry, side * depth, gap, 0.24, true, height)
			_jambs(entry, side * depth, gap)
			for end in [-1, 1]:
				var width: float = 5.96 - gap / 2 - entry * end
				var x: float = end * (5.96 - width / 2)
				if side < 0 and end > 0:
					_glazing(x, -depth, width, doors.w == INF, height)
				else:
					_partition(x, side * depth, width, 0.24, false, height)
		var flank := doors.w if side < 0 else doors.y
		var limit := depth - 0.12
		if flank == INF:
			_partition(side * 5.84, 0, 0.24, limit * 2, false, height)
		else:
			_partition(side * 5.84, flank, 0.24, gap, true, height)
			_jambs(side * 5.84, flank, gap, PI / 2)
			for end in [-1, 1]:
				var length: float = limit - gap / 2 - flank * end
				_partition(side * 5.84, end * (limit - length / 2), 0.24, length, false, height)
		if low:
			_piece(self, Vector3(side * 3, 3.2, 0), Vector3(1.9, 0.24, 0.21), 0xc3e6ee, GLOW)
			_light(Vector3(side * 3, 2.89, 0), "c3e6ee", 3.1, 5.5)
		else:
			_fluorescent(side * 3, side * 1.5, 0xffd69a if doors.y == INF else 0xb2deef)

func _observation() -> void:
	_screen(0.65, -1.08, 5.6, PI / 2)
	_gurney(-2.66, -3.4)
	_gurney(-2.66, -1.35, true)
	_gurney(2.85, 2.72)
	_dispatch(-1.7, 3.25)
	_trail(-2.51, 1.18, 0.16)

func _archive() -> void:
	for offset in [-1.22, 1.22]:
		_rack(-1.22, offset - 1.36, PI / 2)
		_rack(1.22, offset + 1.36, -PI / 2)
	_desk(-2.85, 2.87)
	_chair(-2.3, 3.68)
	_trail(0, 0, 0.07)

func _pharmacy() -> void:
	_dispatch(-1.4, -1.47)
	_dispatch(1.2, -1.47)
	_dispatch(2.02, 0.34, PI / 2)
	_rack(-2.86, 3.47, PI)
	_rack(-0.4, 3.47, PI)
	_lockers(-3.9, -2.47, 5, PI / 2)

func _waiting() -> void:
	_sofa(-2.55, -2.89, 1)
	_sofa(-2.55, 1.73, 1)
	_sofa(2.5, -1.68, -1)
	_screen(0.12, -0.29, 4.13, PI / 2)
	_desk(2.82, 2.66)
	_chair(3.1, 3.43)
	_trail(2.67, 0.66, -0.41)

func _changing() -> void:
	_lockers(-2, -1.48, 9)
	_lockers(2, 1.48, 9, PI)
	_lockers(2.86, -2.88, 5)
	_sofa(-2.43, 3.48, -1)

func _isolation() -> void:
	_screen(-0.61, 0, 7.68, PI / 2)
	_screen(1.4, -1.98, 3.94)
	_gurney(-2.98, 2.41, true)
	_gurney(2.69, -3.32, true)
	Scenery.rupture(_streams[_batch], Vector3(-0.69, 1.11, 0.46), -PI / 2, 0.61)
	_dispatch(1.74, 3.26, PI)
	_trail(0.78, 0.6, 0.12)

func _reading() -> void:
	_desk(-2.73, -3.55, true)
	_desk(0.47, -3.55, true)
	_desk(2.74, 1.79, true)
	_desk(-0.09, 1.79, true)
	_rack(-3.8, 2.04, PI / 2)
	_piece(self, Vector3(0, 0.003, 0), Vector3(11.42, 0.006, 11.34), 0x896348, PARQUET)

func _intake() -> void:
	_dispatch(0.52, -0.68)
	_desk(-2.45, -1.69)
	_chair(-2.45, -0.91)
	_sofa(2.04, 1.92, -1)

func _deposit() -> void:
	_lockers(-1.32, 0.22, 6, PI / 2)
	_rack(1.72, -1.8)
	_rack(2.88, 1.73, PI)

func _recovery() -> void:
	_gurney(2.95, -1.68)
	_gurney(-2.84, 1.81)
	_screen(0, -0.5, 3.21, PI / 2)
	_trail(1.69, 0.74, -0.44)

func _dressings() -> void:
	_dispatch(-2.85, -1.85)
	_dispatch(-0.99, -0.97, PI / 2)
	_gurney(2.49, 1.7, true)
	_lockers(1.6, -1.86, 7)

func _ruins() -> void:
	for i in range(-5, 6):
		var tower := _group(self, Vector3(i * 11.5, 0, -63 - (i % 3) * 4.5), _rng.randf_range(-0.3, 0.3))
		var floors := _rng.randi_range(3, 10)
		var frame := 0x353c3e if i % 2 else 0x413b35
		for row in floors:
			var y := 3.36 * row
			var bays := 4 if row < floors - 2 else floors - row + 1
			var center := (bays - 4) * 1.28
			_piece(tower, Vector3(center, y + 0.12, 0), Vector3(2.56 * bays + 0.4, 0.32, 8), frame, PLASTER)
			for col in bays + 1:
				var x := (col - 2) * 2.56
				var broken := row == floors - 1 or (col == bays and bays < 4)
				var h := _rng.randf_range(0.65, 2.91) if broken else 3.36
				for z in [-3.6, 3.6]:
					_piece(tower, Vector3(x, y + h / 2, z), Vector3(0.42, h, 0.5), frame, PLASTER)
					if broken:
						_piece(tower, Vector3(x, y + h + 0.36, z), Vector3(0.085, 0.92, 0.08), INK, STEEL, Basis(Vector3.BACK, _rng.randf_range(-0.32, 0.32)))
				if col < bays and _rng.randf() < 0.74:
					_piece(tower, Vector3(x + 1.28, y + 0.62, 3.6), Vector3(2.2, 0.92, 0.43), frame, PLASTER)
					if row < floors - 2 and _rng.randf() < 0.24:
						_piece(tower, Vector3(x + 1.28, y + 1.62, -3.4), Vector3(2.23, 2.86, 0.2), 0x963c1b, GLOW)
		_piece(tower, Vector3(1.96, (floors - 1.56) * 3.36, 0), Vector3(5.74, 0.39, 7.7), frame, PLASTER, Basis(Vector3.BACK, -0.55))

func _sofa(x: float, z: float, face: int) -> void:
	var base := _solid(Vector3(x, 0.26, z), Vector3(3, 0.52, 1.04))
	_piece(base, Vector3(0, -0.045, 0), Vector3(3, 0.43, 1.04), 0x713734, FABRIC)
	var back := _solid(Vector3(x, 0.72, z - 0.38 * face), Vector3(3, 0.58, 0.28))
	_piece(back, Vector3.ZERO, Vector3(3, 0.58, 0.28), 0x8e4740, FABRIC)
	for seat in [-1, 0, 1]:
		_piece(base, Vector3(seat * 0.98, 0.21, 0.14 * face), Vector3(0.95, 0.1, 0.76), 0xa15142, FABRIC)

func _common_room() -> void:
	_desk(-6.43, -13.33, true)
	_chair(-4.65, -12.41)
	_sofa(-6, -2.67, -1)
	_poster(Vector3(-6, 1.79, -13.88), 0, false)
	_board(Vector3(-6, 1.79, -2.12), PI)
	_fluorescent(-6, -8, 0xffce88)
	var shift := -1.32 if _layout_rng.randi() % 2 else 1.32
	_trail(-5.22, -8 - shift * 1.78, -0.66)
	var table := _solid(Vector3(-6, 0.38, -8 + shift), Vector3(1.54, 0.76, 2.74))
	_piece(table, Vector3(0, 0.33, 0), Vector3(1.54, 0.1, 2.74), 0x246177)
	for side in [-1, 1]:
		_piece(table, Vector3(0.74 * side, 0.382, 0), Vector3(0.025, 0.004, 2.7), IVORY)
		_piece(table, Vector3(0, 0.382, 1.34 * side), Vector3(1.5, 0.004, 0.025), IVORY)
		for end in [-1, 1]:
			_piece(table, Vector3(0.63 * side, -0.05, 1.2 * end), Vector3(0.085, 0.66, 0.085), INK, STEEL)
	_piece(table, Vector3(0, 0.46, 0), Vector3(1.72, 0.16, 0.02), INK, FABRIC)
	_piece(table, Vector3(0, 0.54, 0), Vector3(1.72, 0.018, 0.023), IVORY)
	_rod(table, Vector3(0.28, 0.385, 0.96), Vector3(0.28, 0.41, 0.96), 0.108, 0xd84028, PAINT)
	_piece(table, Vector3(0.28, 0.397, 1.11), Vector3(0.043, 0.025, 0.15), OAK, WOOD)

func _laundry() -> void:
	_fluorescent(6, -8, 0x91e2fc)
	_linen_cart(-8 + _layout_rng.randf_range(-2.87, 2.87))
	_trail(7.46, -8.73, 0.41)
	for side in [-1, 1]:
		var bank := _solid(Vector3(6, 0.61, -8 + side * 5.35), Vector3(4.48, 1.22, 1))
		var front := _group(bank, Vector3.ZERO, PI if side > 0 else 0.0)
		for i in 4:
			var x := (i - 1.5) * 1.12
			_piece(front, Vector3(x, 0, 0), Vector3(1.11, 1.22, 1), 0xb9c6c5)
			_piece(front, Vector3(x, 0.45, 0.508), Vector3(1.04, 0.214, 0.025), TRIM)
			_piece(front, Vector3(x - 0.24, 0.45, 0.525), Vector3(0.41, 0.06, 0.012), AMBER if i == 2 else ICE, GLOW)
			_rod(front, Vector3(x + 0.34, 0.45, 0.525), Vector3(x + 0.34, 0.45, 0.565), 0.073, IVORY)
			_rod(front, Vector3(x, -0.085, 0.5), Vector3(x, -0.085, 0.56), 0.407, 0x758087)
			_rod(front, Vector3(x, -0.085, 0.56), Vector3(x, -0.085, 0.57), 0.335, 0x152736, PAINT)
		var line_z: float = -8 + side * 1.3
		_rod(self, Vector3(3.42, 3.73, line_z), Vector3(8.58, 3.73, line_z), 0.014, IVORY)
		for i in 5:
			var length := _rng.randf_range(0.45, 0.78)
			Scenery.curtain(_streams[self], Vector3(4.04 + i * 0.97, 3.74, line_z), 0.78, length + (0.63 if i % 2 else 0.19))

func _entrance() -> void:
	for side: int in [-1, 1]:
		_partition(side * 3.25, -22.12, 2.5, 0.24)
		_partition(side * 10.25, -22.12, 5.5, 0.24)
		_partition(side * 17.12, -22.12, 2.24, 0.24)
		_panel(side * 6)
		var frame := _solid(Vector3(side * 14.5, 2.4, -22.12), Vector3(3, HEIGHT, 0.24))
		_piece(frame, Vector3(0, -1.9, 0), Vector3(3, 1, 0.24), GREEN, PLASTER)
		_piece(frame, Vector3(0, 1.8, 0), Vector3(3, 1.2, 0.24), WALL, PLASTER)
		for y in [-1.4, 0.58, 1.2]:
			_piece(frame, Vector3(0, y, 0), Vector3(3, 0.09, 0.31), TRIM, STEEL)
		for x in [-1.46, -0.48, 0.48, 1.46]:
			_piece(frame, Vector3(x, -0.1, 0), Vector3(0.08, 2.6, 0.26), TRIM, STEEL)
		_piece(self, Vector3(side * 2.1, 1.85, -22.12), Vector3(0.2, 3.7, 0.47), INK, STEEL)
		_piece(self, Vector3(side * 2.1, 1.85, -22.12), Vector3(0.075, 3.7, 0.49), EXIT, GLOW)
		_poster(Vector3(side * 3.25, 1.6, -22.24), PI, side < 0)
	var lintel := _solid(Vector3(0, 4.25, -22.12), Vector3(4, 1.1, 0.24))
	_piece(lintel, Vector3.ZERO, Vector3(4, 1.1, 0.24), TRIM, PLASTER)
	_sign(Vector3(0, 4.2, -22), "↑   OSIEDLE", EXIT)
	_piece(self, Vector3(0, 3.81, -23.11), Vector3(5.5, 0.22, 1.8), TRIM, STEEL)
	_sign(Vector3(0, 4.26, -22.24), "DOM STUDENCKI   2", AMBER, PI, 4.9)
	_piece(self, Vector3(0, 3.67, -23.69), Vector3(4.8, 0.07, 0.15), 0xffe6af, GLOW)
	_light(Vector3(0, 3.3, -23.6), "ffe1ac", 6.5, 8.5)
	rune = _group(self, RUNE)
	_glyph = _group(rune, Vector3.UP * 1.2)
	_sigil(_glyph)
	_label(_glyph, Vector3(0, -0.68, 0), "RUNA", 0.18, IVORY)
	var halo := OmniLight3D.new()
	halo.light_color = Color("ff8546")
	halo.light_energy = 2.1
	halo.omni_range = 2.6
	_glyph.add_child(halo)
	for i in 12:
		var turn := Basis(Vector3.UP, i * TAU / 12)
		_piece(rune, turn * Vector3(0, 0.012, 0.63), Vector3(0.24, 0.01, 0.035), EMBER, GLOW, turn)

func _sigil(host: Node3D) -> void:
	for side in [-1, 1]:
		var tip := Vector3(side * 0.39, 0, 0)
		for end in [-1, 1]:
			_rod(host, tip, Vector3(0, end * 0.53, 0), 0.031, EMBER, GLOW)
		_rod(host, Vector3(0, side * 0.32, 0), Vector3(-side * 0.13, -side * 0.035, 0), 0.041, 0xffdc7c, GLOW)
	_rod(host, Vector3(-0.13, -0.035, 0), Vector3(0.13, 0.035, 0), 0.04, 0xffdc7c, GLOW)

func _panel(x: float) -> void:
	var panel := _solid(Vector3(x, HEIGHT / 2, -22.12), Vector3(3, HEIGHT, 0.24))
	panels.append(panel)
	_piece(panel, Vector3.ZERO, Vector3(3, HEIGHT, 0.19), INK, PLASTER)
	for row in 6:
		for col in 3:
			var stone := Shard.new()
			stone.position = Vector3(col - 1, row * 0.8 - 2, 0)
			panel.add_child(stone)
			var split := 0.28 if (col + row) % 2 else -0.21
			for side in [-1, 1]:
				var width: float = 0.5 - split * side
				var tint: int = [0x88564a, 0xad7960, 0xb98c70, 0x966150][_rng.randi_range(0, 3)]
				_piece(stone, Vector3(split + side * width * 0.5, 0, 0), Vector3(width - 0.014, 0.78, 0.24), tint, PLASTER)
	for face in [-1, 1]:
		var mark := _group(panel, Vector3(0, -0.74, face * 0.13), PI if face < 0 else 0.0)
		for end: Vector3 in [Vector3(-1.48, 1.3, 0), Vector3(-0.65, 3.1, 0), Vector3(1.48, 2.4, 0), Vector3(1.48, -0.41, 0), Vector3(0.68, -1.64, 0), Vector3(-1.48, -1.47, 0)]:
			var start := Vector3.ZERO
			for step in range(1, 7):
				var point := end * (step / 6.0)
				if step < 6:
					point.x += _rng.randf_range(-0.16, 0.16)
					point.y += _rng.randf_range(-0.12, 0.12)
				var center := (start + point) * 0.5
				var turn := Basis(Vector3.BACK, Vector3.UP.signed_angle_to(point - start, Vector3.BACK))
				var length := start.distance_to(point) + 0.025
				_piece(mark, center, Vector3(0.11 - step * 0.01, length, 0.015), INK, PAINT, turn)
				_piece(mark, center + Vector3.BACK * 0.012, Vector3(0.044 - step * 0.006, length, 0.014), EMBER, GLOW, turn)
				start = point
		_piece(mark, Vector3(0, 0, 0.065), Vector3(0.8, 0.8, 0.04), INK, STEEL, Basis(Vector3.BACK, PI / 4))
		_sigil(_group(mark, Vector3.BACK * 0.11))
		_piece(mark, Vector3(0, -0.83, 0.07), Vector3(1.98, 0.33, 0.04), INK, STEEL)
		_label(mark, Vector3(0, -0.83, 0.1), "%s   •   ROZBIJ RUNĄ" % preload("res://bindings.gd").label(KEY_E), 0.2, AMBER)

func break_panel(panel: StaticBody3D) -> void:
	if not panels.has(panel):
		return
	panels.erase(panel)
	for stone in panel.get_children():
		if stone is Shard:
			var launch := Vector3(stone.position.x * 1.7, _rng.randf_range(0.7, 3.1), _rng.randf_range(1.6, 4.5))
			if _rng.randf() < 0.5:
				launch.z *= -1
			stone.velocity = launch
			stone.reparent(self)
			_shards.append(stone)
	panel.queue_free()
	remove_child(panel)

func advance(delta: float) -> void:
	if not _torch:
		var camera := get_viewport().get_camera_3d()
		if camera:
			_torch = SpotLight3D.new()
			_torch.position = Vector3(0.16, -0.11, -0.29)
			_torch.light_color = Color("fff1d7")
			_torch.light_energy = 3.4
			_torch.spot_angle = 28
			_torch.spot_angle_attenuation = 1.7
			_torch.spot_range = 23
			_torch.spot_attenuation = 0.65
			_torch.shadow_enabled = true
			_torch.shadow_normal_bias = 0.025
			camera.add_child(_torch)
	_phase += delta
	var dip := fmod(_phase + 2.9, 6.7) - 4.0
	var voltage := 1.0 - 0.84 * (1.0 - smoothstep(0.05, 0.34, absf(dip))) - 0.57 * (1.0 - smoothstep(0.0, 0.12, absf(dip - 0.61)))
	if voltage != _voltage:
		_voltage = voltage
		_surface.set_shader_parameter("voltage", voltage)
		for lamp in _emergency:
			lamp.light_energy = 3.1 * voltage
	if rune.visible:
		_glyph.position.y = 1.2 + sin(_phase * 3) * 0.09
		_glyph.rotation.y = sin(_phase * 2) * 0.52
	for i in range(_shards.size() - 1, -1, -1):
		var stone := _shards[i]
		stone.velocity.y -= delta * 15
		stone.position += stone.velocity * delta
		stone.rotate_x(stone.velocity.z * delta)
		stone.rotate_y(delta * 3)
		var size := stone.scale.x - delta * 0.95
		if size <= 0:
			_shards.remove_at(i)
			stone.queue_free()
			continue
		stone.scale = Vector3.ONE * size
		if stone.position.y < size * 0.3:
			stone.position.y = size * 0.3
			stone.velocity.y *= -0.32

func _courtyard() -> void:
	var ground := _group(self, Vector3(0, -0.1, -34.25))
	_piece(ground, Vector3(0, -0.01, 0), Vector3(36, 0.2, 24.5), 0x292d32, PLASTER)
	_piece(ground, Vector3.ZERO, Vector3(4, 0.2, 24.5), 0xa39c89, TILE)
	for side: int in [-1, 1]:
		for row in 20:
			for col in 8:
				var pos := Vector3(side * (3 + col * 2), 0, 1.225 * (row - 9.5))
				var tone: int = [0x6a6b63, 0x6a716f, 0x747573, 0x787970][_rng.randi_range(0, 3)]
				_piece(ground, pos, Vector3(1.985, 0.2, 1.21), tone, PLASTER)
		for z in range(-24, -42, -4):
			_piece(ground, Vector3(side * 0.34, 0.105, z + 34.25), Vector3(0.84, 0.006, 0.083), 0x397d72, GLOW, Basis(Vector3.UP, -side * 0.6))
		for span in [Vector2(-46.5, -35.65), Vector2(-33.05, -22)]:
			var size := Vector3(0.55, 3.4, span.y - span.x)
			var body := _solid(Vector3(side * 18.275, 1.7, (span.x + span.y) / 2), size)
			_piece(body, Vector3(side * 0.235, 0, 0), Vector3(0.08, size.y, size.z), WALL, PLASTER)
		_solid(Vector3(side * 18.275, 3.15, -34.35), Vector3(0.55, 0.5, 2.6))
		_solid(Vector3(side * 18.275, 10.7, -34.25), Vector3(0.55, 14.6, 24.5))
		_residence(side)
		_planter(side * 10.5)
	_residence(0)
	_passage()

func _residence(side: int) -> void:
	var origin := Vector3(side * 18, 0, -34.35) if side else Vector3(0, HEIGHT, -22.24)
	var block := _group(self, origin, -side * PI / 2 if side else PI)
	var bays := 5 if side else 8
	var width := 24.5 if side else 36.0
	var pitch := width / bays
	var floors := 5 if side < 0 else 6 if side > 0 else 3
	var accent := 0xb26041 if side < 0 else 0x437379 if side > 0 else 0xb68b53
	var roof := floors * STOREY
	var base := STOREY if side else 0.0
	_piece(block, Vector3(0, (roof + base) / 2, -5.46), Vector3(width, roof - base, 10), WALL, PLASTER)
	for level in floors:
		var y := level * STOREY
		if not side or level > 0:
			_piece(block, Vector3(0, y + 0.08, -0.2), Vector3(width, 0.16, 0.63), TRIM, PLASTER)
		for bay in bays:
			var x := (bay - (bays - 1) * 0.5) * pitch
			var door := side != 0 and bay == 2 and level == 0
			var breach := side != 0 and ((level == 1 and bay % 2 == 1) or (level == 2 and bay == 2))
			var color := accent if (bay == 2 and side != 0) or bay == 0 else WALL
			var sill := 0.0 if door else 0.7
			var foot := Vector3(x, y + sill, 0)
			for edge in [-1, 1]:
				var bottom := 0.0 if side and level == 0 else 0.16
				_piece(block, Vector3(x + edge * (pitch + 2.6) / 4, y + (STOREY + bottom) / 2, -0.23), Vector3((pitch - 2.6) / 2, STOREY - bottom, 0.46), color, PLASTER)
			if not door:
				var bottom := 0.0 if side and level == 0 else 0.16
				_piece(block, Vector3(x, y + (0.7 + bottom) / 2, -0.23), Vector3(2.6, 0.7 - bottom, 0.46), color, PLASTER)
			_piece(block, Vector3(x, y + 3.15, -0.23), Vector3(2.6, 0.5, 0.46), color, PLASTER)
			if breach:
				windows.append(block.transform * (foot + Vector3.BACK * 0.5))
				_open_window(block, foot)
			elif not door:
				_flat(block, foot, false)
			if door:
				_sign(block.transform * Vector3(x, 3.14, 0), "DS  1   •   BRYZA" if side < 0 else "DS  3   •   FALA", AMBER if side < 0 else ICE, block.rotation.y)
				_light(block.transform * Vector3(x, 2.7, 1.5), "ffce8f" if side < 0 else "92ceff", 5.1, 7.2)
			elif level > 0 and bay % 4 == 0:
				_balcony(block, Vector3(x, y + 0.18, 0), accent)
	_piece(block, Vector3(0, roof + 0.22, -0.12), Vector3(width, 0.44, 0.48), accent, PLASTER)
	_piece(block, Vector3(0, roof + 0.47, -0.12), Vector3(width + 0.3, 0.08, 0.72), INK, STEEL)
	for edge in [-1, 1]:
		var drain := Vector3(edge * (width / 2 - pitch), 0, 0.09)
		_rod(block, drain, drain + Vector3.UP * roof, 0.086, 0x615d54)
		var vent := Vector3(edge * width * 0.31, roof, -2.2)
		_piece(block, vent + Vector3.UP * 0.71, Vector3(1.85, 1.42, 0.95), 0x946454, PLASTER)
		_piece(block, vent + Vector3.UP * 1.46, Vector3(2.08, 0.12, 1.14), INK, STEEL)
	var mast := Vector3(-4, roof, -0.9)
	_rod(block, mast, mast + Vector3.UP * 3.6, 0.043, INK)
	for i in 4:
		var arm := mast + Vector3.UP * (2.1 + i * 0.46)
		_rod(block, arm - Vector3.RIGHT, arm + Vector3.RIGHT, 0.031, INK)

func _flat(block: Node3D, foot: Vector3, door: bool) -> void:
	var h := 2.9 if door else 2.2
	var center := foot + Vector3.UP * h * 0.5
	var glow: int = 0x885839 if door else [0x101b2c, 0x162436, 0x4f7597, 0x9b5938, 0xffba70, 0xf1cd95][_rng.randi_range(0, 5)]
	_piece(block, center + Vector3.FORWARD * 0.19, Vector3(2.6, h, 0.08), glow, GLOW)
	for x in [-1.26, 0, 1.26]:
		_piece(block, center + Vector3(x, 0, -0.08), Vector3(0.09, h, 0.17), IVORY, WOOD)
	_piece(block, foot + Vector3(0, h - 0.53, -0.08), Vector3(2.6, 0.08, 0.17), IVORY, WOOD)
	if door:
		_piece(block, foot + Vector3(0, 0.36, 0), Vector3(2.6, 0.72, 0.09), INK, STEEL)
		for x in [-0.16, 0.16]:
			_rod(block, foot + Vector3(x, 0.85, 0.07), foot + Vector3(x, 1.44, 0.07), 0.036, BRASS)
	else:
		var drop := _rng.randf_range(0.15, 1.56)
		_piece(block, foot + Vector3(-0.63, h - drop * 0.5, -0.13), Vector3(1.18, drop, 0.03), 0x9b8973, FABRIC)
		_piece(block, foot + Vector3(0.99, h / 2, -0.12), Vector3(0.42, h, 0.04), 0x715450, FABRIC)
		_piece(block, foot, Vector3(2.82, 0.1, 0.38), 0xb3aea2, PLASTER)

func _open_window(block: Node3D, foot: Vector3) -> void:
	_piece(block, foot + Vector3(0, 1.1, -0.44), Vector3(2.6, 2.2, 0.05), 0x401e1e, GLOW)
	_piece(block, foot + Vector3(0, 2.04, -0.37), Vector3(2.4, 0.12, 0.12), EMBER, GLOW)
	_piece(block, foot + Vector3(0, -0.07, 0.14), Vector3(2.96, 0.14, 0.72), WALL, PLASTER)
	for edge in [-1, 1]:
		var turn := Basis(Vector3.UP, -edge * 1.24)
		var leaf := foot + Vector3(edge * 1.29, 1.1, 0) + turn * Vector3(edge * 0.58, 0, 0)
		_piece(block, leaf, Vector3(1.16, 2.2, 0.08), IVORY, WOOD, turn)
		_piece(block, leaf, Vector3(1, 2.04, 0.09), 0x344555, STEEL, turn)
		_piece(block, leaf + Vector3.UP * 0.55, Vector3(1, 0.08, 0.1), IVORY, WOOD, turn)

func _balcony(block: Node3D, foot: Vector3, accent: int) -> void:
	_piece(block, foot + Vector3(0, 0, 0.64), Vector3(3.8, 0.18, 1.28), WALL, PLASTER)
	_piece(block, foot + Vector3(0, 0.46, 1.22), Vector3(3.65, 0.69, 0.09), accent, PLASTER)
	for edge in [-1, 1]:
		_piece(block, foot + Vector3(edge * 1.78, 0.5, 0.6), Vector3(0.1, 0.9, 1.2), TRIM, STEEL)
	_piece(block, foot + Vector3(0, 1, 1.22), Vector3(3.68, 0.08, 0.12), INK, STEEL)
	if _rng.randf() < 0.6:
		_rod(block, foot + Vector3(-1.8, 2.42, 1), foot + Vector3(1.8, 2.42, 1), 0.016, INK)
		for i in 3:
			var length := _rng.randf_range(0.52, 1.18)
			_piece(block, foot + Vector3(i - 1.1, 2.42 - length / 2, 1), Vector3(0.83, length, 0.04), [IVORY, 0x904533, 0x637886][i], FABRIC)

func _planter(x: float) -> void:
	var bed := _solid(Vector3(x, 0.33, -34.35), Vector3(1.8, 0.66, 4))
	_piece(bed, Vector3.ZERO, Vector3(1.8, 0.66, 4), 0xaaa18c, PLASTER)
	_piece(bed, Vector3(0, 0.34, 0), Vector3(1.48, 0.06, 3.72), 0x3f332d, PLASTER)
	for side in [-1, 1]:
		for slat in 3:
			_piece(bed, Vector3(side * (0.5 + slat * 0.16), 0.39, 0), Vector3(0.14, 0.08, 4), OAK, WOOD)
	for i in 36:
		var stem := Vector3(_rng.randf_range(-0.33, 0.33), 0.45, _rng.randf_range(-1.8, 1.8))
		var turn := Basis(Vector3.UP, i) * Basis(Vector3.RIGHT, _rng.randf_range(-0.7, 0.7))
		_piece(bed, stem, Vector3(0.17, _rng.randf_range(0.37, 0.88), 0.06), [0x58683e, 0x93904d, 0x816042][i % 3], FABRIC, turn)
	var pole := _solid(Vector3(x, 2.4, -34.35), Vector3(0.22, 3.6, 0.22))
	_rod(pole, Vector3.DOWN * 1.8, Vector3.UP * 1.8, 0.11, INK)
	for y in [-1.48, 1.55]:
		_rod(pole, Vector3.UP * y, Vector3.UP * (y + 0.17), 0.16, BRASS)
	_piece(pole, Vector3.UP * 1.9, Vector3.ONE * 0.64, 0xffd99a, GLOW, Basis.IDENTITY, SOFT)
	_rod(pole, Vector3.UP * 2.12, Vector3.UP * 2.22, 0.38, TRIM)
	_light(pole.position + Vector3.UP * 1.82, "ffb973", 9.2, 10.8)

func _passage() -> void:
	_solid(Vector3(0, 1.94, -47), Vector3(36, 3.88, 1))
	var arcade := _group(self, Vector3(0, 0, -46.5))
	_piece(arcade, Vector3(0, 1.94, -0.75), Vector3(36, 3.88, 0.5), 0x594541, PLASTER)
	_piece(arcade, Vector3(0, 3.39, -0.25), Vector3(36, 0.98, 0.5), 0x9a6b53, PLASTER)
	_piece(arcade, Vector3(0, 3.94, -0.05), Vector3(36, 0.12, 0.85), TRIM, STEEL)
	for i in 19:
		_piece(arcade, Vector3(0, 0.08 + i * 0.152, -0.14), Vector3(6, 0.14, 0.16), 0x37484c, STEEL)
	_sign(Vector3(0, 3.4, -46.5), "POLITECHNIKA", AMBER, 0, 5.2)
	for side: int in [-1, 1]:
		for i in 4:
			var x := side * (4.875 + i * 3.75)
			if i == 1:
				_flat(arcade, Vector3(x, 0, 0), true)
			else:
				_piece(arcade, Vector3(x, 0.35, -0.24), Vector3(2.6, 0.7, 0.5), 0x9a6b53, PLASTER)
				_flat(arcade, Vector3(x, 0.7, 0), false)
			for edge in [-1, 1]:
				_piece(arcade, Vector3(x + edge * 1.5875, 1.45, -0.24), Vector3(0.575, 2.9, 0.5), WALL, PLASTER)
		_poster(Vector3(side * 6.75, 1.56, -46.48), 0, side > 0)
		_piece(arcade, Vector3(side * 10.5, 3, 0.65), Vector3(15, 0.18, 1.4), TRIM, STEEL)
		_piece(arcade, Vector3(side * 10.5, 2.88, 1.12), Vector3(14.5, 0.07, 0.09), 0xffd994, GLOW)
		_sign(Vector3(side * 10.5, 3.44, -46.5), "KLUB STUDENCKI" if side < 0 else "CZYTELNIA", ICE, 0, 5.4)
		_light(Vector3(side * 9, 2.58, -44.86), "ffd59d", 5.6, 7.6)
	_light(GATE + Vector3.UP * 3.4, "ffce91", 5.3, 8)
