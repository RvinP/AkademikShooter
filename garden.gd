extends Node3D

const START := Vector3(0, 0, 24)
const LANDING := Vector3(0, 52, -74)
const GATE := LANDING + Vector3.FORWARD * 10
const Sweep = preload("res://garden_skin.gd")
const Meadow = preload("res://garden_meadow.gd")
const Vine = preload("res://garden_vine.gd")
const Castle = preload("res://garden_castle.gd")
const EARTH = preload("res://garden_earth.gdshader")

var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 7026
	var meadow := Meadow.new()
	var lower := Vector3(0, 0, 16)
	var upper := GATE + Vector3.FORWARD * 5
	var vine := Vine.new()
	_island(meadow, lower, Vector2(15, 14), 17.0)
	var lip := _island(meadow, upper, Vector2(24, 21), 27.0)
	_tunnel()
	vine.cascade(upper, lip)
	vine.grow(self)
	var castle := Castle.new()
	castle.position = GATE
	add_child(castle)

func _island(meadow: Meadow, center: Vector3, radii: Vector2, depth: float) -> PackedVector3Array:
	const SIDES := 96
	var stone := Sweep.new(true)
	var rim := PackedVector3Array()
	for i in SIDES:
		var a := TAU * i / SIDES
		var r := 1.0 + 0.032 * sin(7 * a) + 0.021 * cos(13 * a) + _rng.randf_range(-0.02, 0.02)
		var ray := Vector3(cos(a) * radii.x, 0, sin(a) * radii.y) * r
		rim.append(ray)
		stone.point(center + ray, Color.WHITE, Vector2.RIGHT)
	stone.cap(SIDES, center, Color.WHITE, false, Vector2.RIGHT)
	var layers := [Color("53934b"), Color("246546"), Color("4e2840"), Color("784355"), Color("493c61"), Color("343254"), Color("1e1634")]
	for j in layers.size():
		var t := j / 6.0
		for i in SIDES:
			var cut := 0.17 * sin(i * 1.78) + 0.12 * cos(i * 0.61) + _rng.randf_range(-0.1, 0.1)
			var p := rim[i] * (1.0 - t * t * (0.76 + cut * 0.32) + 0.09 * t * sin(i * 4.7))
			p.y = -depth * t * t * (0.79 - cut)
			var tint: Color = layers[j]
			stone.point(center + p, tint.darkened(0.25 + 0.18 * cos(i * 1.14)))
		if j > 0:
			stone.join_rows(SIDES)
	stone.cap(SIDES, center + Vector3.DOWN * depth, layers.back(), true)
	stone.show_on(self, EARTH, true)
	meadow.grow(self, center, radii, center.y > 0)
	return rim

func _tunnel() -> void:
	const ARCH := 21
	var cave := Sweep.new(true)
	var sections := [
		Vector3(6.1, 6.6, 29), Vector3(10, 11, 24), Vector3(10.6, 11.6, 20),
		Vector3(8.9, 10.7, 17.4), Vector3(6.7, 8.8, 16.7), Vector3(5.8, 8.1, 18.3),
		Vector3(5.2, 7.5, 20.8), Vector3(4.7, 6.5, 23), Vector3(4.6, 6, 25.7),
		Vector3(4.4, 5.3, 28)
	]
	for j in sections.size():
		var arch: Vector3 = sections[j]
		for i in ARCH:
			var a := PI - i * PI / (ARCH - 1)
			var size := _rng.randf_range(0.89, 1.09)
			var p := Vector3(arch.x * cos(a), arch.y * pow(sin(a), 0.75), 0) * size
			p.z = arch.z + _rng.randf_range(-0.68, 0.68)
			p.y -= 0.38
			var tint := Color("463d63").lerp(Color("744555"), _rng.randf())
			if j < 3 and sin(a) > 0.64:
				tint = Color("205f43")
			cave.point(p, tint.darkened(_rng.randf_range(0.06, 0.37)))
		if j > 0:
			cave.join_rows(ARCH, false)
	cave.cap(ARCH, Vector3(0, -0.4, 29), Color("373343"), true)
	for side: int in [-1, 1]:
		for i in 62:
			var z := _rng.randf_range(13.5, 26.0)
			var span := _rng.randf_range(0.21, 1.42)
			var x := maxf(3.2 + span, 5.6 - 0.15 * (z - 16) + _rng.randf_range(-1.6, 1.0))
			_boulder(cave, Vector3(side * x, 0, z), span)
	cave.show_on(self, EARTH, true)

func _boulder(cave: Sweep, foot: Vector3, span: float) -> void:
	var height := span * _rng.randf_range(0.65, 1.93)
	var tint := Color("71617a").lerp(Color("867365"), _rng.randf())
	for j in 3:
		for i in 7:
			var a := -TAU * i / 7.0 + j * 0.14
			var radius := span * _rng.randf_range(0.72, 1.0) * (0.36 if j == 2 else 1.0)
			var y := (j * 0.54 - 0.22 + _rng.randf_range(-0.15, 0.13)) * height
			cave.point(foot + Vector3(cos(a) * radius, y, sin(a) * radius), tint.darkened((2 - j) * 0.18))
		if j > 0:
			cave.join_rows(7)
	cave.cap(7, foot + Vector3.UP * height, tint, true)
