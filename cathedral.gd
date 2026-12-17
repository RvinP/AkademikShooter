extends "res://masonry.gd"

const ASH := 0x56434b
const SHALE := 0x282133
const CARVING := 0xb89375
const BRASS := 0xe9aa4d
const EMBER := 0xff701e
const RUBY := 0xc42224
const LEAD := 0x160f20
const LANCET := 7
const OGIVE := 8

func build(host: Node3D) -> void:
	var crown := PackedVector2Array()
	for i in range(-10, 11):
		var a := (10 - absi(i)) * PI / 30.0
		crown.append(Vector2((2.0 * cos(a) - 1.0) * signi(-i), 2.0 * sin(a)))
	_meshes.append(_extrude(crown))
	var rim := crown.duplicate()
	for i in crown.size():
		rim.append(crown[-1 - i] * 0.88)
	_meshes.append(_extrude(rim))
	at(host, Vector3(0, 0, -35))
	for i in 10:
		put(Vector3(0, 0.08 + i * 0.16, 5.8 - i * 0.47), Vector3(35 - i * 0.55, 0.16, 11.6 - i * 0.94), ASH)
		put(Vector3(0, 0.15 + i * 0.16, 11.6 - i * 0.94), Vector3(35 - i * 0.55, 0.033, 0.05), BRASS, COPPER)
	_nave()
	for side: int in [-1, 1]:
		_belfry(side)
		_chapel(side)
	_cloister(host)
	finish()

func _nave() -> void:
	put(Vector3(0, 10.5, -8), Vector3(14.5, 21, 16), ASH, BRICK)
	put(Vector3(0, 21, -8), Vector3(7.25, 7.8, 16), SHALE, STONE, GABLE)
	put(Vector3(0, 20.9, 0.04), Vector3(7.2, 7.8, 0.45), ASH, STONE, GABLE)
	for side: int in [-1, 1]:
		for depth: float in [0.35, 0.72]:
			beam(Vector3(side * 7.5, 20.9, depth), Vector3(0, 29, depth), 0.4 if depth < 0.5 else 0.16, CARVING if depth < 0.5 else BRASS)
		for j in 7:
			_spike(Vector3(side * (0.95 + j * 0.94), 28 - j, 0.45), 0.32, 0.92)
		for i in 3:
			_window(Vector3(side * (4.55 + i * 0.73), 10.6, 0.07), 0.29, 7.5, RUBY if i == 1 else LEAD)
		_pier(Vector3(side * 6.95, 1.6, 0.93), 20.1, 1.64)
		_spike(Vector3(side * 6.95, 21.7, 0.93), 1.92, 5.4)
	for y in [10.1, 20.7]:
		put(Vector3(0, y, 0.22), Vector3(14.7, 0.4, 0.94), CARVING)
		put(Vector3(0, y + 0.28, 0.38), Vector3(14.7, 0.14, 0.94), BRASS, COPPER)
	for j in range(-4, 5):
		_window(Vector3(j * 1.03, 21.3, 0.35), 0.41, 5.55 - absi(j) * 1.08, EMBER if j % 2 == 0 else RUBY)
	_cross(Vector3(0, 28.8, 0.4), 2.8)
	_portal(Vector3(0, 1.6, 0.18), 2.63)
	_rose(Vector3(0, 15.46, 0.42), 4.53, 12)

func _portal(base: Vector3, r: float) -> void:
	var spring := base + Vector3.UP * r * 1.69
	put(base.lerp(spring, 0.5), Vector3(2 * r, r * 1.69, 0.21), LEAD)
	put(spring, Vector3(r, r, 0.21), LEAD, STONE, LANCET)
	for i in 5:
		var width := r * (1.0 + 0.125 * i)
		var arch := spring + Vector3.BACK * (0.12 + r * 0.11 * i)
		var tint: int = [BRASS, SHALE, CARVING, ASH, BRASS][i]
		put(arch, Vector3(width, width * 0.86, r * 0.27), tint, STONE, OGIVE)
		for side: int in [-1, 1]:
			var stem := arch + Vector3(side * width * 0.94, 0, 0)
			put(stem - Vector3.UP * r * 0.845, Vector3(r * 0.19, r * 1.69, r * 0.24), tint, STONE, DRUM)
			put(stem, Vector3(r * 0.25, 0.21, r * 0.29), CARVING)
	for j in range(-6, 7):
		var x := j * 0.126
		var h := 1.44 - absf(x) * 0.86
		put(base + Vector3(x, h * 0.5, 0.054) * r, Vector3(0.113 * r, h * r, 0.05), 0x53242b if j else BRASS)
	for y in [0.32, 1.11, 1.68]:
		put(base + Vector3(0, y, 0.084) * r, Vector3(r * 1.69, r * 0.08, 0.07), BRASS, COPPER)
	_rose(spring + Vector3(0, 0.47, 0.13) * r, r * 0.49, 8)

func _rose(center: Vector3, r: float, petals: int) -> void:
	disc(center, r * 2.12, 0.23, LEAD, STONE)
	disc(center + Vector3.BACK * 0.13, r * 1.88, 0.06, RUBY, GLOW)
	for half in 2:
		var turn := Basis(Vector3.BACK, half * PI)
		put(center + Vector3.BACK * 0.14, Vector3(r * 1.045, r * 1.045, 0.24), CARVING, STONE, ARCH, turn)
		put(center + Vector3.BACK * 0.2, Vector3(r, r, 0.2), BRASS, COPPER, ARCH, turn)
	for i in petals:
		var turn := Basis(Vector3.BACK, TAU * i / petals)
		var p := center + turn.y * r * 0.62
		var width := r * 3.75 / petals
		disc(p + Vector3.BACK * 0.19, width, 0.05, LEAD, STONE)
		disc(p + Vector3.BACK * 0.23, width * 0.81, 0.05, EMBER if i % 2 else 0xffbd63, GLOW)
		put(center + turn.y * r * 0.57 + Vector3.BACK * 0.27, Vector3(r * 0.06, r * 0.73, 0.09), LEAD, STONE, BOX, turn)
		put(center + turn.y * r * 0.84 + Vector3.BACK * 0.29, Vector3(r * 0.15, r * 0.15, 0.1), BRASS, COPPER, BOX, turn.rotated(Vector3.BACK, PI * 0.25))
	disc(center + Vector3.BACK * 0.3, r * 0.84, 0.09, LEAD, STONE)
	disc(center + Vector3.BACK * 0.36, r * 0.74, 0.06, EMBER, GLOW)
	for i in 4:
		put(center + Vector3.BACK * 0.42, Vector3(r * 0.044, r * 0.79, 0.08), LEAD, STONE, BOX, Basis(Vector3.BACK, PI * i / 4))
	disc(center + Vector3.BACK * 0.48, r * 0.35, 0.09, LAMP, GLOW)

func _window(base: Vector3, r: float, height: float, pane: int) -> void:
	var mid := base + Vector3.UP * height * 0.5
	var spring := base + Vector3.UP * height
	var finish_kind := STONE if pane == LEAD else GLOW
	put(mid, Vector3(r * 2, height, 0.08), pane, finish_kind)
	put(spring, Vector3(r, r, 0.08), pane, finish_kind, LANCET)
	put(spring, Vector3(1.13 * r, 1.13 * r, 0.21), CARVING, STONE, OGIVE)
	for side: int in [-1, 1]:
		put(mid + Vector3(side * r * 1.05, 0, 0), Vector3(r * 0.17, height, 0.21), CARVING)
	put(mid + Vector3.BACK * 0.09, Vector3(0.11 * r, height, 0.12), LEAD)
	put(spring + Vector3.BACK * 0.09, Vector3(r * 2, 0.13, 0.12), LEAD)
	put(base, Vector3(r * 2.52, 0.18, 0.39), BRASS, COPPER)

func _belfry(side: int) -> void:
	var base := Vector3(side * 10.67, 0, 1.65)
	put(base + Vector3(0, 11.4, -4.5), Vector3(7.2, 22.8, 9), ASH, BRICK)
	_portal(base + Vector3(0, 1.6, 0.14), 1.62)
	_rose(base + Vector3(0, 10.19, 0.4), 2.25, 8)
	for y in [7.6, 12.9, 22.55]:
		put(base + Vector3(0, y, -4.5), Vector3(7.87, 0.45, 9.83), CARVING)
		put(base + Vector3(0, y + 0.31, -4.5), Vector3(8.15, 0.16, 10), BRASS, COPPER)
	for j in range(-1, 2):
		_window(base + Vector3(j * 1.62, 13.6, 0.12), 0.64, 5.65, EMBER if j else LEAD)
	for flank: int in [-1, 1]:
		var rib := base + Vector3(flank * 3.06, 1.6, 0.9)
		_pier(rib, 21.4, 1.38)
		_spike(rib + Vector3.UP * 21.4, 1.71, 5.61)
		_spike(rib + Vector3(0, 21.4, -8.8), 1.71, 5.61)
	var bell := base + Vector3(0, 22.94, -3.2)
	put(bell + Vector3.UP * 2.12, Vector3(5.1, 4.3, 5.1), SHALE)
	for j in range(-1, 2):
		_window(bell + Vector3(j * 1.4, 0.2, 2.6), 0.46, 2.45, RUBY)
	_spike(bell + Vector3.UP * 4.28, 6.86, 7.2)
	_cross(bell + Vector3.UP * 11.48, 1.9)

func _chapel(side: int) -> void:
	var base := Vector3(side * 18.5, 0, -2)
	put(base + Vector3(0, 5.4, -4), Vector3(8.6, 10.8, 8), SHALE)
	put(base + Vector3(0, 10.8, -4), Vector3(4.3, 4.1, 8), ASH, STONE, GABLE)
	for i in range(-2, 3):
		_window(base + Vector3(i * 1.39, 1.4, 0.12), 0.54, 7.94 - absi(i) * 1.37, RUBY if i else EMBER)
	for i in 3:
		var rib := base + Vector3(side * (1.4 + i * 2.33), 0, 1.5 + i * 0.84)
		var h := 15.1 - i * 2.54
		_pier(rib, h, 1.17)
		_spike(rib + Vector3.UP * h, 1.7, 4.5)
		for y in [0.0, 3.3]:
			beam(rib + Vector3.UP * (h - y - 0.5), Vector3(side * 14, 20.5 - y, 1), 0.61, CARVING, STONE)

func _pier(base: Vector3, height: float, width: float) -> void:
	var stem := base + Vector3.UP * height * 0.5
	put(stem, Vector3(width, height, width * 1.45), ASH)
	for side: int in [-1, 1]:
		put(stem + Vector3(side * 0.34, 0, 0.71) * width, Vector3(width * 0.23, height, width * 0.26), CARVING, STONE, DRUM)
	for y in [0.2, height * 0.37, height - 0.17]:
		put(base + Vector3.UP * y, Vector3(width * 1.24, 0.34, width * 1.82), BRASS, COPPER)

func _spike(base: Vector3, width: float, height: float) -> void:
	put(base + Vector3.UP * height * 0.5, Vector3(width, height, width), SHALE, COPPER, SPIRE)
	put(base, Vector3(width * 1.04, width * 0.13, width * 1.04), BRASS, COPPER, DRUM)
	put(base + Vector3.UP * height, Vector3.ONE * minf(width * 0.26, 0.46), LAMP, GLOW, BALL)
	if width > 1.0:
		for i in 4:
			beam(base + Vector3.BACK.rotated(Vector3.UP, PI * i * 0.5) * width * 0.5, base + Vector3.UP * height, width * 0.046, BRASS)

func _cross(base: Vector3, height: float) -> void:
	put(base + Vector3.UP * height * 0.5, Vector3(0.21, height, 0.21), LAMP, GLOW)
	put(base + Vector3.UP * height * 0.69, Vector3(height * 0.6, 0.2, 0.21), LAMP, GLOW)

func _cloister(host: Node3D) -> void:
	for i in range(4, 25):
		var yaw := i * TAU / 28.0
		var ray := Vector3.FORWARD.rotated(Vector3.UP, yaw)
		at(host, ray * 28, yaw)
		put(Vector3(0, 3.72, 0), Vector3(3.21, 2.02, 0.94), ASH, STONE, OGIVE)
		put(Vector3(0, 3.72, 0.49), Vector3(2.96, 1.86, 0.12), BRASS, COPPER, OGIVE)
		for side: int in [-1, 1]:
			var p := Vector3(side * 2.96, 0, 0)
			_pier(p, 3.74, 0.59)
			_spike(p + Vector3.UP * 3.74, 0.9, 3.3)
		_spike(Vector3(0, 7.1, 0), 0.86, 2.2)
		at(host, ray * 23.52, yaw)
		put(Vector3(0, 0.17, 0), Vector3(5.42, 0.34, 0.76), SHALE)
		put(Vector3(0, 0.37, 0), Vector3(5.42, 0.07, 0.82), BRASS, COPPER)
		put(Vector3(0, 1.03, 0), Vector3(0.65, 1.4, 0.65), ASH, STONE, DRUM)
		put(Vector3(0, 1.79, 0), Vector3(1.29, 0.25, 1.29), BRASS, COPPER, DRUM)
		put(Vector3(0, 2.06, 0), Vector3(0.71, 0.64, 0.71), EMBER, GLOW, BALL)
		_spike(Vector3(0, 2.4, 0), 0.88, 0.89)
	for i in range(6, 67):
		var yaw := i * TAU / 72.0
		var h := 5.0 + 7.0 * absf(sin(i * 7.17)) + (8 if i % 5 == 0 else 0)
		var width := 3.5 + 2.0 * absf(cos(i * 5.11))
		at(host, Vector3.FORWARD.rotated(Vector3.UP, yaw) * (52 + i % 4 * 3), yaw)
		put(Vector3.UP * h * 0.5, Vector3(width, h, width), SHALE)
		_spike(Vector3.UP * h, width * 1.17, h * 0.69)
		for j in range(-1, 2):
			put(Vector3(j * 0.72, h - 2.02, width * 0.5), Vector3(0.23, 1.68, 0.15), RUBY, GLOW)
