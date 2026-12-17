extends "res://dorm.gd"

var _layout_rng := RandomNumberGenerator.new()

func _jambs(x: float, z: float, width: float, yaw := 0.0) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var threshold := Vector3(x, 0, z)
	_piece(self, threshold + Vector3.UP * 0.011, Vector3(width, 0.016, 0.31), 0x564f45, STEEL, turn)
	_piece(self, threshold + Vector3.UP * 3.04, Vector3(width + 0.18, 0.08, 0.31), 0x414742, STEEL, turn)
	for side in [-1, 1]:
		var post := threshold + turn * Vector3(side * (width + 0.08) / 2, 0, 0)
		_piece(self, post + Vector3.UP * 1.5, Vector3(0.09, 3, 0.31), 0x414742, STEEL, turn)
		_piece(self, post + Vector3.UP * 0.38, Vector3(0.1, 0.76, 0.338), 0x625943, STEEL, turn)
		for y in [0.61, 0.7]:
			_piece(self, post + Vector3.UP * y, Vector3(0.105, 0.045, 0.346), 0xb28e47, PAINT, turn)

func _linen_cart(z: float) -> void:
	var cart := _solid(Vector3(6, 0.63, z), Vector3(1.34, 1.26, 0.86))
	_piece(cart, Vector3(0, -0.417, 0), Vector3(1.34, 0.084, 0.86), 0x505556, STEEL)
	_piece(cart, Vector3(0, -0.056, 0), Vector3(1.27, 0.658, 0.79), 0x685b47, FABRIC)
	for side in [-1, 1]:
		for edge in [-1, 1]:
			var foot := Vector3(side * 0.64, -0.45, edge * 0.399)
			_rod(cart, foot, foot + Vector3.UP * 1.08, 0.025, 0x828580)
			var wheel := Vector3(side * 0.54, -0.541, edge * 0.34)
			_rod(cart, wheel - Vector3.RIGHT * 0.038, wheel + Vector3.RIGHT * 0.038, 0.089, INK)
		_rod(cart, Vector3(side * 0.64, 0.63, -0.4), Vector3(side * 0.64, 0.63, 0.4), 0.025, 0x828580)
		for y in [0.28, 0.45]:
			_piece(cart, Vector3(0, y, side * 0.398), Vector3(1.3, 0.032, 0.04), 0x717271, STEEL)
	for i in 8:
		var wad := Vector3((i % 3 - 1) * 0.37, 0.32 + i * 0.024, -0.15 if i % 2 else 0.15)
		_piece(cart, wad, Vector3(0.55, 0.31, 0.47), 0x938e7e if i % 3 else 0x65746f, FABRIC, Basis(Vector3.UP, i), SOFT)

func _lockers(x: float, z: float, count: int, yaw := 0.0) -> void:
	var width := 0.49 * count
	var bank := _solid(Vector3(x, 1.02, z), Vector3(width, 2.04, 0.56))
	bank.rotation.y = yaw
	_piece(bank, Vector3.ZERO, Vector3(width, 2.04, 0.56), 0x303936, STEEL)
	for i in count:
		var door := Vector3((i - (count - 1) * 0.5) * 0.49, 0.025, 0.287)
		_piece(bank, door, Vector3(0.479, 1.91, 0.031), 0x596561 if i % 3 else 0x6a7160, STEEL)
		_piece(bank, door + Vector3(0.16, -0.07, 0.032), Vector3(0.038, 0.16, 0.054), INK, STEEL)
		_piece(bank, door + Vector3(0, 0.42, 0.019), Vector3(0.133, 0.054, 0.009), 0xb9ad91)
		for slit in 5:
			_piece(bank, door + Vector3(0, 0.6 + slit * 0.041, 0.02), Vector3(0.265, 0.018, 0.012), INK)

func _rack(x: float, z: float, yaw := 0.0) -> void:
	var frame := _solid(Vector3(x, 1.07, z), Vector3(2.42, 2.14, 0.63))
	frame.rotation.y = yaw
	_piece(frame, Vector3(0, 0, -0.289), Vector3(2.4, 2.14, 0.046), 0x4e5143, STEEL)
	for end in [-1, 1]:
		_piece(frame, Vector3(1.18 * end, 0, 0), Vector3(0.055, 2.14, 0.63), 0x666253, STEEL)
	for shelf in 5:
		var y := -0.95 + 0.49 * shelf
		_piece(frame, Vector3(0, y, 0), Vector3(2.36, 0.046, 0.63), 0x706856, STEEL)
		if shelf == 4:
			break
		for column in 5:
			if _layout_rng.randf() < 0.21:
				continue
			var h := _layout_rng.randf_range(0.24, 0.383)
			var file := Vector3((column - 2) * 0.453, y + 0.023 + h / 2, _layout_rng.randf_range(-0.02, 0.06))
			var carton := 0x887253 if (column + shelf) % 3 else 0x826348
			_piece(frame, file, Vector3(0.404, h, 0.46), carton, FABRIC)
			_piece(frame, file + Vector3.UP * h * 0.5, Vector3(0.426, 0.041, 0.474), 0x9f8968, FABRIC)
			_piece(frame, file + Vector3.BACK * 0.232, Vector3(0.21, 0.089, 0.006), 0xc3b89e)
			_piece(frame, file + Vector3.BACK * 0.237, Vector3(0.119, 0.028, 0.007), 0x39362b)

func _screen(x: float, z: float, length: float, yaw := 0.0) -> void:
	var barrier := _solid(Vector3(x, 0.97, z), Vector3(length, 1.94, 0.14))
	barrier.rotation.y = yaw
	var bays := ceili(length / 1.1)
	var pitch := length / bays
	for i in bays:
		var center := Vector3((i - (bays - 1) * 0.5) * pitch, 0.07, 0)
		_piece(barrier, center, Vector3(pitch, 1.79, 0.076), 0x576868, STEEL)
		_piece(barrier, center + Vector3.UP * 0.38, Vector3(pitch - 0.053, 0.966, 0.081), 0x70938c, GLASS)
		_piece(barrier, center + Vector3.DOWN * 0.49, Vector3(pitch - 0.053, 0.725, 0.082), 0x899282, PAINT)
	for i in bays + 1:
		var post := Vector3(i * pitch - length * 0.5, 0, 0)
		_piece(barrier, post, Vector3(0.045, 1.94, 0.106), 0x536060, STEEL)
		_piece(barrier, post + Vector3.DOWN * 0.939, Vector3(0.083, 0.062, 0.54), 0x394342, STEEL)

func _dispatch(x: float, z: float, yaw := 0.0) -> void:
	var counter := _solid(Vector3(x, 0.51, z), Vector3(2.55, 1.02, 0.91))
	counter.rotation.y = yaw
	_piece(counter, Vector3.ZERO, Vector3(2.49, 1, 0.84), 0x383c39, STEEL)
	_piece(counter, Vector3.UP * 0.481, Vector3(2.55, 0.058, 0.91), 0x998e7c, STEEL)
	for i in 4:
		for row in 3:
			var drawer := Vector3((i - 1.5) * 0.615, 0.284 - row * 0.275, 0.429)
			if row == 1 and i == 2:
				_piece(counter, drawer + Vector3(0, -0.054, 0.11), Vector3(0.57, 0.15, 0.23), 0x534c3f, STEEL)
				drawer.z += 0.22
			_piece(counter, drawer, Vector3(0.6, 0.26, 0.026), 0x7d8779, STEEL)
			_piece(counter, drawer + Vector3(0, 0.072, 0.034), Vector3(0.275, 0.033, 0.058), 0x3c453d, STEEL)
	_piece(counter, Vector3(-0.59, 0.528, -0.07), Vector3(0.79, 0.036, 0.45), 0x68665c, STEEL)
	for i in 7:
		var vial := Vector3(-0.89 + i * 0.101, 0.546, _layout_rng.randf_range(-0.18, 0.04))
		_rod(counter, vial, vial + Vector3.UP * 0.153, 0.043, 0x5b3621, PAINT)
		_rod(counter, vial + Vector3.UP * 0.035, vial + Vector3.UP * 0.116, 0.044, WALL, PAINT)
		_rod(counter, vial + Vector3.UP * 0.153, vial + Vector3.UP * 0.184, 0.032, 0x793f2c, PAINT)

func _trail(x: float, z: float, yaw := 0.0) -> void:
	var floor := _group(self, Vector3(x, 0.009, z), yaw)
	for i in 19:
		var drag := Vector3(_layout_rng.randf_range(-0.24, 0.24), i * 0.00025, _layout_rng.randf_range(-0.83, 0.83))
		var length := _layout_rng.randf_range(0.04, 1.29)
		_piece(floor, drag, Vector3(0.024 + length * 0.06, 0.001, length), 0x422923 if i % 3 else 0x51362b, PAINT, Basis(Vector3.UP, drag.z * 0.18))
	for i in 7:
		var turn := Basis(Vector3.UP, _layout_rng.randf_range(-1.5, 1.5))
		var paper := Vector3(_layout_rng.randf_range(-1.12, 1.12), 0.006 + i * 0.001, _layout_rng.randf_range(-1.19, 1.19))
		_piece(floor, paper, Vector3(0.21, 0.001, 0.295), 0xb9b198, PAINT, turn)
		_piece(floor, paper + turn * Vector3(-0.025, 0.0008, -0.089), Vector3(0.107, 0.0005, 0.028), 0x67554a, PAINT, turn)
		for line in 5:
			_piece(floor, paper + turn * Vector3(0, 0.0008, -0.04 + line * 0.021), Vector3(0.164, 0.0005, 0.006), 0x54524a, PAINT, turn)
