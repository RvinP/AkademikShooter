extends "res://dorm.gd"

const AMBER := 0xffb556
const ICE := 0x7bcfee
const EXIT := 0x66f6be
const HEIGHT := 4.8
const BOUNDS := Rect2(-18.75, -47.5, 37.5, 70.5)
const GATE := Vector3(0, 0, -43)
const RUNE := Vector3(0, 0, -17)
const EMBER := 0xff7532
const STOREY := 3.4

class Shard extends Node3D:
	var velocity: Vector3

var panels: Array[StaticBody3D] = []
var windows: Array[Vector3] = []
var rune: Node3D
var _glyph: Node3D
var _phase := 0.0
var _shards: Array[Shard] = []

func _layout() -> void:
	var slab := Vector3(36, 0.2, 44)
	_solid(Vector3(0, -0.1, 0), slab)
	_solid(Vector3(0, HEIGHT + 0.1, 0), slab)
	for z in [-17.6, -8.8, 0.0, 8.8, 17.6]:
		for x in [-12, 0, 12]:
			var bay := _group(self, Vector3(x, 0, z))
			_piece(bay, Vector3(0, -0.1, 0), Vector3(12, 0.2, 8.8), 0x989588, TILE)
			_piece(bay, Vector3(0, HEIGHT + 0.1, 0), Vector3(12, 0.2, 8.8), 0x909a98, PLASTER)
	for side: int in [-1, 1]:
		_partition(side * 18.12, 0, 0.24, 44)
		_wing(side, AMBER if side < 0 else ICE)
		_window(Vector3(side * 6, 1.77, 22), PI)
		_rod(self, Vector3(side * 2.8, 4.36, -22), Vector3(side * 2.8, 4.36, 22), 0.09, BRASS)
		for z in range(-16, 17, 4):
			_piece(self, Vector3(side * 2.8, 4.57, z), Vector3(0.06, 0.46, 0.06), INK, STEEL)
			_piece(self, Vector3(side * 0.34, 0.004, z), Vector3(0.84, 0.006, 0.083), 0x397d72, GLOW, Basis(Vector3.UP, -side * 0.6))
		_rod(self, Vector3(side * 1.32, 3.4, 4), Vector3(side * 1.32, HEIGHT, 4), 0.02, INK)
	_sign(Vector3(0, 3.26, 4), "↑   WYJŚCIE", EXIT)
	_partition(0, 22.12, 36.48, 0.24)
	_sign(Vector3(0, 2.35, 22), "DS  2   •   PARTER", AMBER, PI)
	_board(Vector3(0, 1.41, 22), PI)
	for z in [-15, -8, 0, 8, 17]:
		_fluorescent(0, z, 0xc3ebff)
	_common_room()
	_laundry()
	_entrance()
	_courtyard()
	preload("res://eclipse.gd").apply_to(self)

func _partition(x: float, z: float, width: float, depth: float, doorway := false) -> void:
	if not doorway:
		_wall(Vector3(x, 1.5, z), Vector3(width, 3, depth))
	var size := Vector3(width, HEIGHT - 3, depth)
	var top := _solid(Vector3(x, 3 + size.y * 0.5, z), size)
	_piece(top, Vector3.ZERO, size, TRIM if doorway else 0xadb5ac, PLASTER)

func _wing(side: int, tint: int) -> void:
	var x := side * 6.0
	var yaw := -side * PI / 2
	var hall := "ŚWIETLICA" if side < 0 else "PRALNIA"
	var wing := "SKRZYDŁO  A" if side < 0 else "SKRZYDŁO  B"
	_sign(Vector3(x, 2.17, 14.12), wing, tint)
	_sign(Vector3(x, 2.17, 1.88), wing, tint, PI)
	_sign(Vector3(x, 2.17, -1.88), hall, tint)
	_sign(Vector3(x, 2.17, -14.12), hall, tint, PI)
	_sign(Vector3(side * 11, 2.1, -22), "WYJŚCIE   →" if side < 0 else "←   WYJŚCIE", EXIT)
	for z in [-16, -8, 0, 8, 16]:
		_window(Vector3(side * 18, 1.77, z), yaw)
		_fluorescent(side * 11, z, tint)
	for z in [-14, -2, 2, 14]:
		_partition(x, z, 5.64, 0.24)
	for z in [-8, 8]:
		for end in [-1, 1]:
			_partition(side * 15.75, z + end * 6, 4.5, 0.24)
			_poster(Vector3(side * 15.75, 1.78, z + end * 6.12), 0.0 if end > 0 else PI, z > 0)
		_desk(side * 15.75, z - 5.44)
		_chair(side * 15.75, z - 4.68)
		_shelf(Vector3(side * 15.75, 1.58, z - 5.88), 0)
		_sofa(side * 15.75, z + 5.33, -1)
		_light(Vector3(side * 15.75, 3.25, z), "bcd7ff", 3.5, 7.0)
		if z > 0 or side < 0:
			_piece(self, Vector3(x, 0.003, z), Vector3(5.4, 0.006, 12), 0x946043, PARQUET)
		for edge in [3.3, 8.7]:
			var wall_x: float = side * edge
			_partition(wall_x, z, 0.24, 3.2)
			for end: int in [-1, 1]:
				_partition(wall_x, z + end * 5.14, 0.24, 1.48)
				_partition(wall_x, z + end * 3, 0.24, 2.8, true)
				var number := 218 + end + int(side > 0)
				var face := -side if edge == 3.3 else side
				_sign(Vector3(wall_x + face * 0.12, 3.38, z + end * 3), str(number) if z > 0 else hall, tint, face * PI / 2, 2.64)
	_partition(x, 8, 5.16, 0.24)
	for z in [5, 11]:
		_desk(x, z - 2.45)
		_chair(x, z - 1.69)
		_bed(side, z + 2.24)
		_shelf(Vector3(x, 1.6, z - 2.88), 0)
		_poster(Vector3(x, 1.68, z + 2.88), PI, z == 5)
		_piece(self, Vector3(x, 0.014, z), Vector3(3.12, 0.012, 1.8), 0x713439 if side < 0 else 0x264763, FABRIC)
		_rod(self, Vector3(x, HEIGHT, z), Vector3(x, 3, z), 0.016, INK)
		_pendant(x, z)

func _sign(pos: Vector3, text: String, tint: int, yaw := 0.0, width := 3.72) -> void:
	var signboard := _group(self, pos, yaw)
	_piece(signboard, Vector3(0, 0, 0.04), Vector3(width, 0.66, 0.08), INK, STEEL)
	_piece(signboard, Vector3(0, 0, 0.085), Vector3(width - 0.11, 0.55, 0.012), tint, GLOW)
	_label(signboard, Vector3(0, 0, 0.1), text, 0.34, INK)

func _fluorescent(x: float, z: float, tint: int) -> void:
	var lamp := _group(self, Vector3(x, 3.93, z))
	_piece(lamp, Vector3.ZERO, Vector3(2.42, 0.12, 0.43), TRIM, STEEL)
	for side in [-1, 1]:
		_rod(lamp, Vector3(side * 0.86, 0, 0), Vector3(side * 0.86, 0.87, 0), 0.014, INK)
		_rod(lamp, Vector3(-1.16, -0.08, side * 0.11), Vector3(1.16, -0.08, side * 0.11), 0.043, tint, GLOW)
	_light(Vector3(x, 3.51, z), String.num_int64(tint, 16), 5.8, 8.4)

func _sofa(x: float, z: float, face: int) -> void:
	var base := _solid(Vector3(x, 0.26, z), Vector3(3, 0.52, 1.04))
	_piece(base, Vector3(0, -0.045, 0), Vector3(3, 0.43, 1.04), 0x713734, FABRIC)
	var back := _solid(Vector3(x, 0.72, z - 0.38 * face), Vector3(3, 0.58, 0.28))
	_piece(back, Vector3.ZERO, Vector3(3, 0.58, 0.28), 0x8e4740, FABRIC)
	for seat in [-1, 0, 1]:
		_piece(base, Vector3(seat * 0.98, 0.21, 0.14 * face), Vector3(0.95, 0.1, 0.76), 0xa15142, FABRIC)

func _common_room() -> void:
	_sofa(-6, -13.33, 1)
	_sofa(-6, -2.67, -1)
	_poster(Vector3(-6, 1.79, -13.88), 0, false)
	_board(Vector3(-6, 1.79, -2.12), PI)
	_fluorescent(-6, -8, 0xffce88)
	var table := _solid(Vector3(-6, 0.38, -8), Vector3(1.54, 0.76, 2.74))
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
			_piece(self, Vector3(4.04 + i * 0.97, 3.75 - length / 2, line_z), Vector3(0.61, length, 0.036), [IVORY, GREEN, 0x975655][i % 3], FABRIC)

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
	if rune.visible:
		_phase += delta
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
	var ground := _solid(Vector3(0, -0.1, -34.25), Vector3(36, 0.2, 24.5))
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
		_solid(Vector3(side * 18.5, 9, -34.25), Vector3(1, 18, 24.5))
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
	_piece(block, Vector3(0, roof / 2, -5.46), Vector3(width, roof, 10), WALL, PLASTER)
	for level in floors:
		var y := level * STOREY
		_piece(block, Vector3(0, y + 0.08, -0.2), Vector3(width, 0.16, 0.63), TRIM, PLASTER)
		for bay in bays:
			var x := (bay - (bays - 1) * 0.5) * pitch
			var door := side != 0 and bay == 2 and level == 0
			var breach := side != 0 and ((level == 1 and bay % 2 == 1) or (level == 2 and bay == 2))
			var color := accent if (bay == 2 and side != 0) or bay == 0 else WALL
			var sill := 0.0 if door else 0.7
			var foot := Vector3(x, y + sill, 0)
			for edge in [-1, 1]:
				_piece(block, Vector3(x + edge * (pitch + 2.6) / 4, y + 1.78, -0.23), Vector3((pitch - 2.6) / 2, 3.24, 0.46), color, PLASTER)
			if not door:
				_piece(block, Vector3(x, y + 0.43, -0.23), Vector3(2.6, 0.54, 0.46), color, PLASTER)
			_piece(block, Vector3(x, y + 3.15, -0.23), Vector3(2.6, 0.5, 0.46), color, PLASTER)
			if breach:
				windows.append(block.transform * (foot + Vector3.BACK * 0.5))
				_open_window(block, foot)
			else:
				_flat(block, foot, door)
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
