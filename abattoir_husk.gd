extends "res://garden_skin.gd"

enum { FLESH, BONE, SINEW, JAW }

var _rng := RandomNumberGenerator.new()

func grow(host: Node3D, fires: PackedVector3Array, flow: Texture2D) -> void:
	_rng.seed = 3604
	_jaw(Vector3(0, 4.25, 20.0), 9.9)
	_jaw(Vector3(0, 4.0, -16.9), 10.9)
	for fire in fires:
		_flank(fire)
	_ribs()
	var tissue := ShaderMaterial.new()
	tissue.shader = preload("res://abattoir_tissue.gdshader")
	tissue.set_shader_parameter("flow", flow)
	set_material(tissue)
	generate_normals()
	var husk := MeshInstance3D.new()
	husk.mesh = commit()
	host.add_child(husk)

func _arc(root: Vector3, bend: Vector3, tip: Vector3, radius: float, end: float, kind: int, steps := 9) -> void:
	var sides := 14 if radius > 0.6 else (9 if radius > 0.17 else 6)
	var right := Vector3.RIGHT if absf((bend - root).normalized().x) < 0.9 else Vector3.UP
	var phase := _rng.randf() * TAU
	for j in steps + 1:
		var t := float(j) / steps
		var a := root.lerp(bend, t)
		var b := bend.lerp(tip, t)
		var center := a.lerp(b, t)
		var axis := (b - a).normalized()
		var across := axis.cross(right).normalized()
		right = across.cross(axis)
		var r := lerpf(radius, end, t) * (1.0 + 0.23 * sin(PI * t) + 0.07 * sin(phase + 22.0 * t))
		for k in sides:
			var angle := TAU * k / sides
			var flute := cos(3.0 * angle + phase + t * 3.0)
			var radial := right * cos(angle) + across * sin(angle)
			point(center + radial * r * (1.0 + 0.08 * flute), Color.WHITE, Vector2(t, kind))
		if j:
			join_rows(sides)
	cap(sides, tip, Color.WHITE, true, Vector2(1.0, kind))

func _jaw(center: Vector3, span: float) -> void:
	var left := center + Vector3.LEFT * span
	var right := center + Vector3.RIGHT * span
	var palate := center + Vector3(0, 5.2, -2.0)
	_arc(left, palate, right, 0.98, 0.92, JAW, 40)
	_arc(left, palate + Vector3(0, 2.45, -0.5), right, 0.58, 0.75, BONE, 32)
	for i in range(-12, 13):
		var u := i / 13.0
		var root := center + Vector3(span * u, 2.6 * (1.0 - u * u) - 0.7, u * u - 0.48)
		var canine := absi(i) == 7 or absi(i) == 10
		var length := 2.48 if canine else _rng.randf_range(0.87, 1.86)
		var tip := root + Vector3(-u * length * 0.56, -length, -0.45)
		tip.y = maxf(tip.y, 3.65)
		var bend := root + Vector3(u * 0.52, -length * 0.56, 0.68)
		_arc(root, bend, tip, 0.55 if canine else _rng.randf_range(0.24, 0.41), 0.012, BONE)
		var socket := root + Vector3(0, 0.62, -0.15)
		_arc(socket, root + Vector3.BACK * 0.3, root.lerp(bend, 0.51), 0.54, 0.32, FLESH, 6)
		if (i + 12) % 3 == 1:
			_cord(socket, 3.58, 0.105)
	for side: int in [-1, 1]:
		for j in 5:
			var p := center + Vector3(side * (2.1 + j * 1.5), 2.5 - j * 0.43, -0.4)
			var anchor := p + Vector3(side * (1.6 + j * 0.48), 10, -2.7 + j * 1.2)
			_arc(anchor, p + Vector3(-side * 2.2, 1.5, 1.8), p, 0.57 - j * 0.07, 0.17, SINEW, 14)

func _flank(fire: Vector3) -> void:
	var outward := Vector3.RIGHT * signf(fire.x)
	var anchor := fire + outward * 2.2
	for side: int in [-1, 1]:
		var root := anchor + Vector3(0, -1.7, side * 1.7)
		var bend := fire + Vector3(0, 1.1, side * 4.0) - outward * 0.84
		var crown := anchor + Vector3.UP * 3.1
		_arc(root, bend, crown, 0.36, 0.74, FLESH, 15)
		_arc(root, bend - outward * 0.98, crown, 0.19, 0.37, BONE, 15)
		for j in 3:
			var t := 0.42 + j * 0.11
			var socket := root.lerp(bend, t).lerp(bend.lerp(crown, t), t)
			_cord(socket, _rng.randf_range(0.04, 1.6), 0.076 + 0.02 * j)

func _ribs() -> void:
	_arc(Vector3(0, 7.3, 19), Vector3(1.7, 11, 0), Vector3(0, 7.0, -18), 0.85, 0.9, FLESH, 55)
	for i in 11:
		var z := 15.0 - i * 2.85
		var root := Vector3(0.8, 8.92 - 0.0048 * z * z, z)
		for side: int in [-1, 1]:
			var rib := Vector3(side * (9.5 + 2.7 * sin(i * 0.32)), 9.4, z + 2.6)
			var pointy := Vector3(side * _rng.randf_range(6.6, 9.3), _rng.randf_range(4.0, 6.2), z - 1.5)
			_arc(root, rib, pointy, 0.55, 0.035, BONE, 16)
			var knuckle := root.lerp(rib, 0.5).lerp(rib.lerp(pointy, 0.5), 0.5)
			_arc(knuckle, rib + Vector3(side * 4, -4.5, 0), Vector3(side * 25, 10.5, z), 0.18, 0.59, SINEW, 16)
			_cord(knuckle, _rng.randf_range(3.9, 6.0), _rng.randf_range(0.07, 0.19))

func _cord(root: Vector3, bottom: float, width: float) -> void:
	var tip := Vector3(root.x + _rng.randf_range(-0.46, 0.46), bottom, root.z + 0.14)
	var bend := root.lerp(tip, 0.67) + Vector3(0.26, 0, -0.42)
	_arc(root, bend, tip, width, 0.018, SINEW)
