extends Node3D

const M = preload("res://masonry.gd")
const Sweep = preload("res://garden_skin.gd")
const IVORY := 0xffebcc
const ROSE := 0xd89576
const LAPIS := 0x254972
const IRIS := 0x3866a8
const TURQUOISE := 0x278e96
const GILT := 0xffbe4d
const LIGHT := 0xffdf8b

var _m := M.new()
var _flags := Sweep.new()
var _walls := StaticBody3D.new()
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 395
	add_child(_walls)
	_tower(Vector3(0, 0, -11), 4.45, 24.7, 15.8, IRIS, true)
	for side: int in [-1, 1]:
		_tower(Vector3(8.7 * side, 0, -11.3), 2.92, 20.5, 11.6, TURQUOISE, true)
		_tower(Vector3(15.8 * side, 0, -5.8), 2.35, 11.2, 8.6, IRIS, false)
		_tower(Vector3(5.96 * side, 0, -0.55), 2.13, 13.1, 8.8, LAPIS, true)
		_tower(Vector3(3.35 * side, 0, -7.5), 1.28, 17.4, 6.7, LAPIS, false)
		_gallery(side)
	_m.at(self)
	_gate()
	_avenue()
	_flags.show_on(self, preload("res://garden_banner.gdshader"))
	_m.finish()
	_m.free()

func _solid(center: Vector3, shape: Shape3D) -> void:
	var collider := CollisionShape3D.new()
	collider.position = center
	collider.shape = shape
	_walls.add_child(collider)

func _wall(center: Vector3, size: Vector3) -> void:
	_m.put(center, size, IVORY)
	var block := BoxShape3D.new()
	block.size = size
	_solid(center, block)

func _tower(foot: Vector3, radius: float, height: float, roof: float, tile: int, banner: bool) -> void:
	var base := CylinderShape3D.new()
	base.radius = radius
	base.height = height
	_solid(foot + Vector3.UP * height * 0.5, base)
	_m.at(self, foot)
	var d := radius * 2.0
	_m.put(Vector3.UP * height * 0.5, Vector3(d, height, d), IVORY, M.STONE, M.DRUM)
	for level: float in [0.58, height - 5.37, height - 0.59]:
		_m.put(Vector3.UP * level, Vector3(d * 1.13, 0.52, d * 1.13), ROSE, M.STONE, M.DRUM)
		_m.put(Vector3.UP * (level + 0.29), Vector3(d * 1.16, 0.16, d * 1.16), GILT, M.COPPER, M.DRUM)
	for i in 10:
		_m.at(self, foot, TAU * i / 10.0)
		var width := 0.186 * radius
		for j in floori(height / 5.1):
			var bottom := height - 4.27 - j * 5.1
			var p := Vector3(0, bottom + 1.03, radius + 0.014)
			var glass := LIGHT if (i + j) % 3 != 1 else 0x5591b2
			_m.put(p, Vector3(width * 2, 2.07, 0.09), glass, M.GLASS)
			var arch := p + Vector3.UP * 1.03
			_m.put(arch, Vector3(width, width * 1.41, 0.09), glass, M.GLASS, M.FAN)
			_m.put(arch, Vector3(width * 1.28, width * 1.71, 0.29), GILT, M.COPPER, M.ARCH)
			_m.put(p, Vector3(0.083, 2.12, 0.22), LAPIS)
			_m.put(p - Vector3.UP * 1.06, Vector3(width * 2.6, 0.15, 0.37), ROSE)
		_m.put(Vector3(0, height - 1.2, radius), Vector3(0.46, 1.15, 0.41), IVORY)
	_m.at(self, foot + Vector3.UP * height)
	for tier in 3:
		var span := d * 1.32 * (1.0 - tier * 0.32)
		var y := tier * roof * 0.22
		var h := roof * (0.53 if tier == 0 else 0.56)
		_m.put(Vector3.UP * (y + h * 0.5), Vector3(span, h, span), tile, M.COPPER, M.SPIRE)
		_m.put(Vector3.UP * y, Vector3(span * 0.97, 0.15, span * 0.97), GILT, M.COPPER, M.DRUM)
	var tip := Vector3.UP * roof
	_m.put(tip, Vector3.ONE * 0.63, GILT, M.COPPER, M.BALL)
	_m.put(tip + Vector3.UP, Vector3(0.13, 3.84, 0.13), GILT, M.COPPER, M.DRUM)
	_m.put(tip + Vector3.UP * 2.97, Vector3.ONE * 0.33, LIGHT, M.GLOW, M.BALL)
	if banner:
		_pennant(foot + Vector3.UP * (height + roof + 2.61), roof * 0.38)

func _pennant(peak: Vector3, length: float) -> void:
	for j in 17:
		var t := j / 16.0
		for i in 5:
			var u := i / 4.0
			var drop := (0.35 * t + u * (1.0 - t * 0.62)) * 1.65
			_flags.point(peak + Vector3(t * length, -drop, t * 0.6), Color("ed3756"), Vector2(t, u))
		if j > 0:
			_flags.join_rows(5, false)

func _gallery(side: int) -> void:
	_m.at(self)
	var center := Vector3(side * 10.8, 3.8, -5.3)
	_wall(center, Vector3(10, 7.6, 3.7))
	for y: float in [0.68, 4.73, 7.51]:
		_m.put(Vector3(center.x, y, center.z), Vector3(10, 0.29, 4.29), ROSE)
	for i in 6:
		var x := side * (7.2 + i * 1.32)
		_m.put(Vector3(x, 8.03, -3.58), Vector3(0.78, 0.97, 0.71), IVORY)
		_m.window(Vector3(x, 1, -3.41), 0.56, 2.35, LIGHT)
		_m.put(Vector3(x, 6.06, -3.4), Vector3(0.55, 1.57, 0.14), LAPIS)

func _gate() -> void:
	_wall(Vector3(0, 5.75, -4.7), Vector3(11.9, 11.5, 9.4))
	_m.put(Vector3(0, 11.5, -4.7), Vector3(5.93, 4.3, 9.4), IVORY, M.STONE, M.GABLE)
	for side: int in [-1, 1]:
		var peak := Vector3(0, 15.92, 0.16)
		_m.beam(peak, Vector3(side * 6.22, 11.37, 0.16), 0.49, LAPIS)
		_m.beam(peak + Vector3.BACK * 0.27, Vector3(side * 6.22, 11.37, 0.43), 0.13, GILT)
		_m.column(Vector3(side * 3.05, 0, 0.29), 4.71, 0.75)
		_m.put(Vector3(side * 2.48, 2.35, 0.2), Vector3(0.38, 4.7, 0.47), LAPIS)
		_m.put(Vector3(side * 2.31, 2.35, 0.43), Vector3(0.12, 4.7, 0.21), GILT, M.COPPER)
		_door(side)
	var spring := Vector3(0, 4.68, 0.23)
	_m.put(Vector3(0, 2.35, 0.11), Vector3(4.62, 4.7, 0.18), LIGHT, M.GLOW)
	_m.put(spring, Vector3(2.31, 2.31, 0.12), LIGHT, M.GLOW, M.FAN)
	_m.put(spring, Vector3(3.4, 3.4, 0.45), ROSE, M.STONE, M.ARCH)
	_m.put(spring, Vector3(3.06, 3.06, 0.56), LAPIS, M.STONE, M.ARCH)
	_m.put(spring, Vector3(2.68, 2.68, 0.64), GILT, M.COPPER, M.ARCH)
	for i in range(1, 16):
		var ray := Vector3.RIGHT.rotated(Vector3.BACK, i * PI / 16)
		_m.put(spring + ray * 2.85 + Vector3.BACK * 0.29, Vector3.ONE * 0.17, LIGHT, M.GLOW, M.BALL)
		_m.beam(spring + Vector3.BACK * 0.13, spring + ray * 2.34 + Vector3.BACK * 0.13, 0.052, ROSE)
	_m.disc(spring + Vector3.BACK * 0.19, 0.9, 0.11, GILT)
	_rose(Vector3(0, 10.93, 0.22))
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 2.6, 1.25)
	glow.light_color = Color("ffd28a")
	glow.light_energy = 2.1
	glow.omni_range = 9.1
	add_child(glow)

func _door(side: int) -> void:
	var hinge := Vector3(side * 2.29, 0, 0.37)
	_m.at(self, hinge, side * 1.23)
	var x := -side * 1.14
	_m.put(Vector3(x, 2.27, 0), Vector3(2.28, 4.54, 0.15), LAPIS)
	for y: float in [0.19, 2.19, 4.35]:
		_m.put(Vector3(x, y, 0), Vector3(2.29, 0.14, 0.24), GILT, M.COPPER)
	for edge: int in [-1, 1]:
		_m.put(Vector3(x + edge, 2.27, 0), Vector3(0.13, 4.54, 0.23), GILT, M.COPPER)
		for y: float in [1.19, 3.24]:
			_m.beam(Vector3(x, y - 0.91, 0.1), Vector3(x + edge * 0.76, y, 0.1), 0.068, GILT)
			_m.beam(Vector3(x, y + 0.91, 0.1), Vector3(x + edge * 0.76, y, 0.1), 0.068, GILT)
	_m.disc(Vector3(x, 2.2, 0.17), 0.39, 0.21, GILT)
	_m.at(self)

func _rose(hub: Vector3) -> void:
	_m.disc(hub, 4.8, 0.37, GILT)
	_m.disc(hub + Vector3.BACK * 0.19, 4.52, 0.14, LAPIS)
	for i in 12:
		var angle := TAU * i / 12
		var ray := Vector3.UP.rotated(Vector3.BACK, angle)
		var jewel := hub + ray * 1.32 + Vector3.BACK * 0.29
		_m.put(jewel, Vector3(0.55, 1.32, 0.18), LIGHT if i % 2 == 0 else 0x61d6df, M.GLOW, M.BALL, Basis(Vector3.BACK, angle))
		_m.put(hub + ray * 2.39 + Vector3.BACK * 0.12, Vector3(0.43, 1.17, 0.3), GILT, M.COPPER, M.SPIRE, Basis(Vector3.BACK, angle))
	_m.disc(hub + Vector3.BACK * 0.35, 1.27, 0.16, LIGHT, M.GLOW)

func _avenue() -> void:
	_m.put(Vector3(0, 0, 6.6), Vector3(4.56, 0.048, 13.2), IVORY, M.PAVING)
	for side: int in [-1, 1]:
		var x := side * 2.12
		_m.put(Vector3(x, 0.027, 6.6), Vector3(0.31, 0.027, 13.2), LAPIS)
		_m.put(Vector3(x, 0.044, 6.6), Vector3(0.079, 0.018, 13.2), GILT, M.COPPER)
		for i in 3:
			var post := Vector3(side * 2.74, 0, 1.78 + i * 4.97)
			_m.column(post, 1.16, 0.41)
			_m.put(post + Vector3.UP * 1.59, Vector3(0.57, 0.9, 0.57), LIGHT, M.GLOW, M.BALL)
			_m.put(post + Vector3.UP * 2.18, Vector3(0.82, 0.7, 0.82), GILT, M.COPPER, M.SPIRE)
		for i in 5:
			var foot := Vector3(side * (5.0 + i * 3.02), 0, 6.0 + 1.7 * sin(i * 2.37))
			var height := _rng.randf_range(4.9, 8.4)
			_m.put(foot + Vector3.UP, Vector3(0.36, 2, 0.36), 0x805444, M.STONE, M.DRUM)
			for j in 5:
				var span := 2.6 - 0.41 * j
				var tint := 0x266652 if j < 3 else 0x528742
				_m.put(foot + Vector3.UP * height * (0.34 + 0.135 * j), Vector3(span, height * 0.36, span), tint, M.STONE, M.SPIRE)
		for i in 85:
			var bush := Vector3(side * _rng.randf_range(3.47, 5.13), 0.38, _rng.randf_range(1.11, 12.6))
			var tint := 0x3e773c if i % 2 == 0 else 0x6a9632
			_m.put(bush, Vector3.ONE * _rng.randf_range(0.78, 1.59), tint, M.STONE, M.BALL)
			_m.put(bush + Vector3.UP * 0.65, Vector3.ONE * 0.39, 0xff5682 if i % 2 == 0 else 0xffbdad, M.STONE, M.BALL)
