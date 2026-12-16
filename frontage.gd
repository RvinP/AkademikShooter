extends Node3D

const M = preload("res://masonry.gd")
var m: M

func build(stone: M, extended := false) -> void:
	m = stone
	m.at(self)
	for side: int in [-1, 1]:
		var wing := side * 13.5
		for y in [0.34, 3.96, 7.25, 10.37]:
			m.put(Vector3(wing, y, 0), Vector3(19.4, 0.68 if y < 1 else 0.23, 0.42), M.SAND)
			m.put(Vector3(wing, y + 0.14, 0), Vector3(19.4, 0.09, 0.55), M.CREAM)
		for i in 7:
			var x := side * (5.37 + 2.71 * i)
			for floor_id in 3:
				var glass := 0xf8ac60 if (i * side + floor_id) % 4 == 0 else 0x5086a2
				m.window(Vector3(x, 0.97 + floor_id * 3.26, 0.025), 0.94, 1.65, glass)
		for x in [3.62, 12.14, 20.27]:
			_pilaster(side * x)
		_gable(side * 8.08)
		_gable(side * 16.21)
		m.put(Vector3(side * 13.5, 11.59, -1.85), Vector3(19.4, 0.27, 4.9), M.PATINA, M.COPPER, M.BOX, Basis(Vector3.RIGHT, 0.68))
	_portal()
	_clock()
	_garden(extended)

func _pilaster(x: float) -> void:
	m.put(Vector3(x, 5.32, 0.19), Vector3(0.65, 10.64, 0.51), M.RED, M.BRICK)
	for i in 14:
		m.put(Vector3(x, 0.63 + i * 0.74, 0.18), Vector3(0.77, 0.17, 0.69), M.CREAM)
	m.put(Vector3(x, 10.63, 0.17), Vector3(1.02, 0.23, 0.89), M.SAND)
	m.put(Vector3(x, 11.08, 0.17), Vector3.ONE * 0.58, M.CREAM, M.STONE, M.BALL)

func _gable(x: float) -> void:
	for i in 6:
		var width := 7.32 - 1.22 * i
		var center := Vector3(x, 10.84 + i * 0.66, -0.07)
		m.put(center, Vector3(width, 0.66, 0.62), 0xa84030, M.BRICK)
		for side: int in [-1, 1]:
			var ledge := center + Vector3(side * (width - 0.61) / 2.0, 0.31, 0)
			m.put(ledge, Vector3(0.84, 0.16, 0.87), M.CREAM)
			m.put(ledge + Vector3.UP * 0.25, Vector3.ONE * 0.3, M.GOLD, M.COPPER, M.BALL)
	m.disc(Vector3(x, 12.14, 0.26), 2.15, 0.22, M.CREAM, M.STONE)
	m.disc(Vector3(x, 12.14, 0.39), 1.74, 0.12, 0x315572, M.GLASS)
	for i in 6:
		m.put(Vector3(x, 12.14, 0.46), Vector3(0.072, 1.76, 0.073), M.GOLD, M.COPPER, M.BOX, Basis(Vector3.BACK, PI * i / 6))
	m.disc(Vector3(x, 12.14, 0.52), 0.38, 0.09, M.GOLD)

func _portal() -> void:
	for side: int in [-1, 1]:
		m.column(Vector3(side * 2.42, 0, 0.26), 3.3, 0.56)
		m.window(Vector3(side * 1.83, 6.96, 0.04), 0.73, 1.65, 0x629aac)
	m.window(Vector3(0, 6.96, 0.04), 1.0, 2.08, 0xffc674)
	var spring := Vector3(0, 3.3, 0.14)
	m.put(spring, Vector3(2.62, 2.62, 0.47), M.SAND, M.STONE, M.ARCH)
	m.put(spring, Vector3(2.33, 2.33, 0.64), M.CREAM, M.STONE, M.ARCH)
	m.put(spring, Vector3(2.04, 2.04, 0.15), 0x568395, M.GLASS, M.FAN)
	for i in range(1, 12):
		var ray := Vector3(cos(i * PI / 12), sin(i * PI / 12), 0)
		var hub := spring + Vector3.BACK * 0.14
		m.beam(hub, hub + ray * 2, 0.056, M.GOLD)
		m.put(spring + ray * 2.48, Vector3(0.18, 0.4, 0.57), M.CREAM, M.STONE, M.BOX, Basis(Vector3.BACK, PI * i / 12 - PI / 2))
	m.disc(spring + Vector3.BACK * 0.24, 0.5, 0.11, M.GOLD)
	m.put(Vector3(0, 6.35, 0.27), Vector3(6.7, 0.95, 0.45), M.GOLD, M.COPPER)
	m.put(Vector3(0, 6.35, 0.49), Vector3(6.56, 0.81, 0.1), M.IRON)
	var sign := Label3D.new()
	sign.text = "POLITECHNIKA GDAŃSKA"
	sign.position = Vector3(0, 6.35, 0.56)
	sign.modulate = Color("ffe5aa")
	sign.font_size = 96
	sign.pixel_size = 0.0045
	sign.outline_size = 0
	sign.double_sided = false
	sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sign)

func _clock() -> void:
	m.put(Vector3(0, 12.35, -1.76), Vector3(6.5, 4.3, 4.1), M.RED, M.BRICK)
	for side: int in [-1, 1]:
		m.column(Vector3(side * 2.72, 10.34, 0.35), 4.04, 0.5)
	for y in [10.33, 14.43]:
		m.put(Vector3(0, y, -1.76), Vector3(7.23, 0.3, 4.97), M.CREAM)
	var hub := Vector3(0, 12.39, 0.39)
	m.disc(hub, 3.68, 0.36, M.GOLD)
	m.disc(hub + Vector3.BACK * 0.17, 3.39, 0.12, M.IRON)
	m.disc(hub + Vector3.BACK * 0.24, 2.61, 0.09, M.CREAM, M.GLOW)
	for i in 12:
		var turn := Basis(Vector3.BACK, i * PI / 6)
		m.put(hub + turn * Vector3(0, 1.48, 0.25), Vector3(0.09, 0.26, 0.08), M.LAMP, M.GLOW, M.BOX, turn)
	hub.z += 0.34
	m.beam(hub, hub + Vector3(-0.74, 0.44, 0), 0.136, M.IRON)
	m.beam(hub, hub + Vector3(0.98, 0.59, 0), 0.083, M.IRON)
	m.disc(hub + Vector3.BACK * 0.07, 0.28, 0.13, M.GOLD)
	var base := Vector3(0, 14.58, -1.76)
	m.put(base + Vector3.UP * 1.52, Vector3(8.7, 3.1, 6.3), M.PATINA, M.COPPER, M.SPIRE)
	m.put(base + Vector3.UP * 2.41, Vector3(3.21, 0.24, 3.21), M.GOLD, M.COPPER, M.DRUM)
	for i in 8:
		var offset := Vector3.BACK.rotated(Vector3.UP, PI * i / 4) * 1.16
		m.put(base + offset + Vector3.UP * 3.18, Vector3(0.21, 1.39, 0.21), M.PATINA, M.COPPER, M.DRUM)
	m.put(base + Vector3.UP * 4.1, Vector3(3.89, 1.19, 3.89), M.PATINA, M.COPPER, M.BALL)
	m.put(base + Vector3.UP * 5.15, Vector3(2.48, 2.38, 2.48), M.PATINA, M.COPPER, M.SPIRE)
	m.put(base + Vector3.UP * 6.44, Vector3.ONE * 0.55, M.GOLD, M.COPPER, M.BALL)

func _garden(extended: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1904
	for side: int in [-1, 1]:
		var x := side * 8.8
		m.put(Vector3(x, 0.13, 11), Vector3(6.5, 0.26, 14), M.SAND)
		if extended:
			m.put(Vector3(x, 0.75, 11), Vector3(6.44, 0.98, 13.94), 0x37534a)
		else:
			m.put(Vector3(x, 0.27, 11), Vector3(6.16, 0.12, 13.66), 0x657944)
		for i in 3:
			var foot := Vector3(side * (7.4 + (i % 2) * 2.6), 0, 5.7 + 4.85 * i)
			_tree(foot, rng, i + side)
			_lantern(Vector3(side * 5.87, 0, 4.7 + 6 * i))
		for i in 22:
			var shrub := Vector3(side * 5.98, 0.91 if extended else 0.51, 4.58 + 0.61 * i)
			m.put(shrub, Vector3(0.71, rng.randf_range(0.7, 1.1), 0.92), 0x466542, M.STONE, M.BALL)
		if not extended:
			m.put(Vector3(side * 15.36, 0.58, 11.2), Vector3(0.94, 1.16, 22.4), 0x37534a)
		for i in (7 if extended else 5):
			_tree(Vector3(side * (27 if extended else 18), 0, 2 + i * 5), rng, i)
	if not extended:
		m.put(Vector3(0, 0.58, 21.3), Vector3(31.3, 1.16, 1), 0x37534a)
	var span := 6 if extended else 4
	for i in range(-span, span + 1):
		_tree(Vector3(4 * i, 0, 35 if extended else 24), rng, i)

func _tree(foot: Vector3, rng: RandomNumberGenerator, index: int) -> void:
	var crown := foot + Vector3.UP * rng.randf_range(4.5, 6.4)
	m.beam(foot, crown, 0.43, 0x5c4239, M.STONE)
	for i in 9:
		var t := i * 2.4
		var leaf := crown + Vector3(cos(t), rng.randf_range(-0.72, 1.28), sin(t)) * 1.52
		m.beam(crown - Vector3.UP * 2.06, leaf, 0.2, 0x65443a, M.STONE)
		var tint: int = [[0xbb4c2b, 0xea8631, 0xf7b641], [0x476444, 0x658449, 0x91a34c]][index & 1][clampi(int(leaf.y - crown.y + 1.1), 0, 2)]
		m.put(leaf, Vector3.ONE * rng.randf_range(2.46, 3.7), tint, M.STONE, M.BALL)

func _lantern(foot: Vector3) -> void:
	m.put(foot + Vector3.UP * 1.72, Vector3(0.123, 3.44, 0.123), M.IRON, M.COPPER, M.DRUM)
	m.put(foot + Vector3.UP * 3.73, Vector3(0.44, 0.68, 0.44), M.LAMP, M.GLOW)
	for y in [0.76, 3.39, 4.07]:
		m.put(foot + Vector3.UP * y, Vector3(0.6, 0.09, 0.6), M.GOLD, M.COPPER)
	m.put(foot + Vector3.UP * 4.29, Vector3(0.96, 0.39, 0.96), M.IRON, M.COPPER, M.SPIRE)
	for x in [-0.22, 0.22]:
		for z in [-0.22, 0.22]:
			m.put(foot + Vector3(x, 3.73, z), Vector3(0.045, 0.68, 0.045), M.IRON, M.COPPER)
