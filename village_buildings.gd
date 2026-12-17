extends "res://masonry.gd"

const TIMBER := COPPER
const SLATE := GLASS
const FLAME := PAVING
const OAK := 0x4c3025
const ASH := 0x261d1e
const ROCK := 0x584e4e
const LEAD := 0x312c37
const FIRE := 0xff7526

var rng := RandomNumberGenerator.new()

func house(host: Node3D, foot: Vector3, yaw: float, width: float, depth: float, height: float) -> void:
	var x := width * 0.5
	var z := depth * 0.5
	var lime: int = [0xa98b70, 0x817067, 0xbd966c, 0x806454][rng.randi() % 4]
	var rise := x * rng.randf_range(0.99, 1.39)
	at(host, foot, yaw)
	put(Vector3.UP * 0.36, Vector3(width + 0.3, 0.72, depth + 0.3), ROCK, BRICK)
	put(Vector3.UP * (height + 0.7) * 0.5, Vector3(width, height - 0.7, depth), lime)
	put(Vector3.UP * height, Vector3(x, rise, depth), lime, STONE, GABLE)
	var roof := Basis(Vector3.BACK, atan2(rise, x))
	var pitch := Vector2(x, rise).length()
	var slate: int = [0x42353a, 0x50382d, 0x333139][rng.randi() % 3]
	for side: int in [-1, 1]:
		var tilt := roof if side < 0 else roof.inverse()
		var ridge := Vector3.UP * (height + rise)
		var edge := ridge + tilt.x * side * (pitch + 0.62)
		put((edge + ridge) * 0.5, Vector3(pitch + 0.8, 0.2, depth + 1.1), slate, SLATE, BOX, tilt)
		for end: int in [-1, 1]:
			var eave := Vector3.BACK * end * (z + 0.57)
			beam(edge + eave, ridge + eave - tilt.x * side * 0.4, 0.2, OAK)
			beam(Vector3(side * x, height, end * z), ridge + Vector3.BACK * end * z, 0.22, ASH)
		for i in range(-2, 3):
			var top := edge + Vector3.BACK * i * z * 0.47
			beam(top - tilt.x * side * 0.95, top + tilt.x * side * rng.randf_range(0.04, 0.37), 0.14, OAK)
	var chimney := Vector3(x * rng.randf_range(-0.74, 0.74), height + rise + rng.randf_range(-0.74, 1.13), -z * 0.52)
	put(chimney - Vector3.UP * 1.75, Vector3(0.77, 3.5, 0.83), ROCK, BRICK)
	put(chimney, Vector3(0.94, 0.25, 0.99), ASH)
	for face in 4:
		at(host, foot, yaw + face * PI / 2)
		var gable := face % 2 == 0
		var half := x if gable else z
		var front := z if gable else x
		for y in [0.7, height]:
			put(Vector3(0, y, front), Vector3(half * 2 + 0.25, 0.22, 0.24), ASH, TIMBER)
		for s: int in [-1, 1]:
			var post := Vector3(s * half, 0, front)
			put(post + Vector3.UP * height * 0.5, Vector3(0.23, height, 0.23), OAK, TIMBER)
			beam(Vector3(s * (0.83 + rng.randf_range(-0.17, 0.17)), 0.66, front), Vector3(s * 0.8, height, front), 0.17, OAK)
			beam(post + Vector3.UP * (height - 1.32), Vector3(s * (half - 1.15), height, front), 0.16, OAK)
			if gable:
				beam(Vector3(s * x * 0.76, height, z), Vector3(0, height + rise * 0.7, z), 0.16, OAK)
			if s == 1 or rng.randf() > 0.34:
				_shutter(Vector3(s * (half + 0.8) * 0.5, 1.55, front + 0.05))
		if gable:
			_shutter(Vector3(0, height + rise * 0.32, z + 0.06))
		if face == 0:
			put(Vector3(0, 1.14, z + 0.15), Vector3(1.59, 2.28, 0.17), ASH)
			for i in 6:
				put(Vector3((i - 2.5) * 0.23, 1.04, z + 0.245), Vector3(0.216, 2.08, 0.045), OAK, TIMBER)
			for y in [0.43, 1.75]:
				put(Vector3(0, y, z + 0.28), Vector3(1.35, 0.16, 0.09), ASH, TIMBER)
			beam(Vector3(-0.57, 0.49, z + 0.27), Vector3(0.57, 1.68, z + 0.27), 0.14, ASH)
			put(Vector3(0, 2.44, z + 0.37), Vector3(2.04, 0.17, 1.18), LEAD, SLATE, BOX, Basis(Vector3.RIGHT, 0.34))

func _shutter(p: Vector3) -> void:
	var lit := rng.randf() < 0.32
	put(p, Vector3(1.04, 1.33, 0.13), ASH, TIMBER)
	put(p + Vector3.BACK * 0.08, Vector3(0.82, 1.09, 0.035), FIRE if lit else 0x140e12, GLOW if lit else STONE)
	put(p + Vector3.BACK * 0.11, Vector3(0.07, 1.19, 0.07), ASH)
	put(p + Vector3(0, 0.13, 0.11), Vector3(0.86, 0.07, 0.07), ASH)
	put(p + Vector3(0, -0.65, 0.08), Vector3(1.26, 0.12, 0.35), OAK, TIMBER)
	if not lit or rng.randf() < 0.33:
		for i in rng.randi_range(1, 3):
			put(p + Vector3(0, -0.32 + i * 0.31, 0.17 + i * 0.02), Vector3(1.21, 0.17, 0.075), OAK, TIMBER, BOX, Basis(Vector3.BACK, rng.randf_range(-0.43, 0.43)))

func _lancet(p: Vector3, half: float, height: float, lit: bool) -> void:
	var tint := FIRE if lit else 0x0f0c14
	var mode := GLOW if lit else STONE
	put(p, Vector3(half * 2, height, 0.14), tint, mode)
	var spring := p + Vector3.UP * height * 0.5
	put(spring, Vector3(half, half * 1.85, 0.14), tint, mode, GABLE)
	put(p + Vector3.BACK * 0.1, Vector3(half * 0.22, height, 0.13), LEAD)
	for s: int in [-1, 1]:
		put(p + Vector3.RIGHT * s * half, Vector3(0.16, height, 0.28), ROCK)
		beam(spring + Vector3.RIGHT * s * half, spring + Vector3.UP * half * 1.85, 0.16, ROCK, STONE)

func tower(host: Node3D, foot: Vector3, size: float, height: float) -> void:
	at(host, foot)
	put(Vector3.UP * height * 0.5, Vector3(size, height, size), 0x48404a, BRICK, DRUM)
	for y in [height - 4.0, height - 3.48, height - 0.21]:
		put(Vector3.UP * y, Vector3(size * 1.14, 0.35, size * 1.14), ROCK, STONE, DRUM)
	var peak := Vector3.UP * (height + size * 1.9)
	put(peak - Vector3.UP * size * 0.95, Vector3(size * 1.27, size * 1.9, size * 1.27), LEAD, STONE, SPIRE)
	put(peak, Vector3(0.13, 3.0, 0.13), ASH)
	put(peak, Vector3.ONE * 0.55, 0xb47c50, STONE, BALL)
	for i in 8:
		at(host, foot, i * PI / 4)
		_lancet(Vector3(0, height - 2.17, size * 0.5), 0.32, 1.91, rng.randf() < 0.52)
		if i % 2 == 0:
			var ledge := Vector3(0, height, size * 0.49)
			put(ledge, Vector3(0.93, 1.8, 0.93), ROCK, BRICK, DRUM)
			put(ledge + Vector3.UP * 2.34, Vector3(1.22, 3.07, 1.22), LEAD, STONE, SPIRE)

func palace(host: Node3D) -> void:
	at(host, Vector3(0, 0, -24))
	put(Vector3(0, 6, -6.29), Vector3(39, 12, 12), 0x473b42, BRICK)
	put(Vector3(0, 9.6, -4.1), Vector3(13.4, 19.2, 8), ROCK, BRICK)
	put(Vector3(0, 19.2, -4.1), Vector3(6.7, 9.5, 8), ROCK, BRICK, GABLE)
	put(Vector3(0, 3, 0), Vector3(6.5, 6, 0.3), ASH, TIMBER)
	put(Vector3(0, 6, 0), Vector3(3.25, 3.25, 0.3), ASH, TIMBER, FAN)
	put(Vector3(0, 6, 0), Vector3(3.72, 3.72, 0.8), 0x847164, STONE, ARCH)
	for i in range(-5, 6):
		put(Vector3(i * 0.58, 3.01, 0.18), Vector3(0.08, 6, 0.11), LEAD)
	var eye := Vector3(0, 14.35, 0)
	disc(eye, 6.8, 0.49, LEAD, STONE)
	disc(eye, 6.15, 0.55, 0xdf440e, GLOW)
	for i in 12:
		var turn := Basis(Vector3.BACK, i * PI / 6)
		var spoke := eye + Vector3.BACK * 0.38
		put(spoke + turn.y * 1.6, Vector3(0.17, 3.2, 0.17), LEAD, STONE, BOX, turn)
		put(spoke + turn.y * 1.93, Vector3(0.67, 0.91, 0.18), LEAD, STONE, ARCH, turn * Basis(Vector3.BACK, PI / 12))
	disc(eye + Vector3.BACK * 0.36, 1.48, 0.22, LEAD, STONE)
	disc(eye + Vector3.BACK * 0.51, 1.04, 0.12, 0xffca72, GLOW)
	for s: int in [-1, 1]:
		put(Vector3(s * 3.47, 3, 0), Vector3(0.55, 6, 0.83), 0x847164, BRICK)
		beam(Vector3(s * 7.1, 18.6, 0), Vector3(0, 28.7, 0), 0.62, LEAD, STONE)
		_lancet(Vector3(4.92 * s, 9.3, 0), 0.67, 9, false)
		for i in 3:
			_lancet(Vector3((10 + 2.34 * i) * s, 6.7, -0.27), 0.78, 6.46, i != 1)
		for i in 10:
			put(Vector3((8 + i * 1.17) * s, 12.35, -0.42), Vector3(0.62, 1.1, 0.82), ROCK, BRICK)
	for s: int in [-1, 1]:
		tower(host, Vector3(7.5 * s, 0, -26.1), 4.1, 21)
		tower(host, Vector3(17.5 * s, 0, -26.6), 5.2, 15 + s * 2)
		tower(host, Vector3(12 * s, 0, -38), 7.3, 22 + s * 3)
	tower(host, Vector3(0, 0, -35), 7.5, 29)
