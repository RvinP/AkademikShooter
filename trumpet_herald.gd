extends SurfaceTool

const Shell = preload("res://boss_shell.gd")
const MOUTH := Vector3(-0.34, 1.34, 0.69)
const GOLD := 0xffb03e
const BONE := 0xc6b29a

var _count := 0
var _rng := RandomNumberGenerator.new()

func _stitch(p: Vector3, uv: Vector2, tint: Color, stride: int) -> void:
	set_color(tint)
	set_uv(uv)
	add_vertex(p)
	var k := _count
	_count += 1
	if stride > 0:
		add_index(k - stride - 1)
		add_index(k - stride)
		add_index(k)
		add_index(k)
		add_index(k - 1)
		add_index(k - stride - 1)

func mantle() -> ArrayMesh:
	_rng.seed = 713
	begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in [-1, 1]:
		_wing(side)
		for j in 4:
			_streamer(side, j)
	_robe()
	_hood()
	generate_normals()
	return commit()

func _wing(side: int) -> void:
	for layer in 4:
		var count := 19 + layer * 4
		for i in count:
			var u := float(i) / (count - 1)
			var bow := sin(u * 1.74)
			var root := Vector3(0.43 + u * 4.9, 0.59 + 3.21 * bow, -0.49 - 0.68 * u)
			var point := Vector3(1.13 + u * 7.41, -1.84 + 6.96 * pow(u, 2.4), -1.28 + 0.48 * bow)
			var reach := (1.0 - 0.238 * layer) * _rng.randf_range(0.83, 1.04)
			if (i + side + layer) % 7 == 0:
				reach *= 0.72
			var tip := root.lerp(point, reach)
			root.y += _rng.randf_range(-0.09, 0.19) - 0.07 * layer
			root.z += layer * 0.12
			tip.z += layer * 0.21 + _rng.randf_range(-0.1, 0.1)
			var width := (0.36 - 0.04 * layer) * _rng.randf_range(0.81, 1.1)
			var light := (0.68 + layer * 0.115) * _rng.randf_range(0.77, 1.16)
			_plume(side, root, tip, width, light)

func _plume(side: int, root: Vector3, tip: Vector3, width: float, light: float) -> void:
	var across := Vector3(root.y - tip.y, tip.x - root.x, 0).normalized()
	var bend := Vector3(0.55, -0.48, 0.19) * width * 3.0
	for i in 12:
		var t := i / 11.0
		var mid := root.lerp(tip, t) + bend * (4.0 * t * (1.0 - t))
		var breadth := width * (0.24 + 0.76 * sin(0.85 + t * 2.29))
		if i == 11:
			breadth = 0.006
		for j in 3:
			var rag := 0.47 if (j != 1 and i > 5 and _rng.randf() < 0.24) else 1.0
			var p := mid + across * ((j - 1) * breadth * rag)
			p.x *= side
			p.z += 0.07 if j == 1 else -0.03
			var value := light * (0.76 + 0.26 * t) * (1.0 if j == 1 else (0.48 if j == 0 else 0.81))
			_stitch(p, Vector2(j * 0.5, t), Color(value * 0.94, value * 0.96, value, 0.5), 3 if i and j else 0)

func _streamer(side: int, index: int) -> void:
	var length := _rng.randf_range(3.6, 5.3)
	var phase := index * 2.4 + side
	for i in 17:
		var t := i / 16.0
		var p := Vector3(side * (0.42 + t * (1.35 + index * 0.46)), 0.61 - length * t, -0.28 - 1.47 * t)
		p += Vector3(1.31 * t * t, 0.42 * sin(t * 7.0 + phase) * t, 0.39 * cos(t * 9.0 + phase))
		for j in 3:
			var edge := float(j - 1)
			var fold := Vector3(side * 0.26, 0.31 * sin(phase + t * 4.6), 0.21 * cos(phase + t * 6.1))
			var v := p + edge * fold * (1.0 - t) * _rng.randf_range(0.62, 1.33)
			var value := (0.71 - t * 0.41) * (1.0 if j == 1 else 0.5)
			_stitch(v, Vector2(j * 0.5, t), Color(value, value, value * 1.04, 0), 3 if i and j else 0)

func _robe() -> void:
	for i in 23:
		var t := i / 22.0
		var skirt := smoothstep(0.27, 1.0, t)
		var shoulder := exp(-pow((t - 0.105) * 11.0, 2.0))
		var width := 0.49 + 0.56 * shoulder + 1.21 * skirt
		for j in 97:
			var u := j / 96.0
			var a := TAU * u + 0.28 * sin(t * 4.5) - 0.27
			var fold := 0.65 * cos(a * 13.0 + 1.7 * t) + 0.35 * sin(a * 21.0 - 3.2 * t)
			var fray := 0.82 * sin(9.0 * a) + 0.32 * sin(35.0 * a)
			var p := Vector3(sin(a) * width, 0, -cos(a) * (0.51 + 0.24 * shoulder + 0.58 * skirt)) * (1.0 + 0.18 * fold)
			p += Vector3(1.24 * skirt + 0.23 * sin(7.5 * t), 1.19 - 5.87 * t + fray * pow(t, 6.0), -1.67 * skirt)
			var value := (0.55 + 0.32 * fold + 0.12 * shoulder) * (1.0 - 0.34 * skirt)
			var tint := Color(value * 0.89, value * 0.93, value, 0)
			if i == 6 or i == 7 or (i > 6 and (j == 43 or j == 53)):
				tint = Color(0.83, 0.54, 0.24, 0)
			_stitch(p, Vector2(u, t), tint, 97 if i and j else 0)

func _hood() -> void:
	var turn := Basis(Vector3.UP, -0.52)
	var rings := [Vector3(0.015, 0.02, 0.36), Vector3(0.43, 0.61, 0.46), Vector3(0.49, 0.69, 0.74), Vector3(0.54, 0.73, 0.76), Vector3(0.69, 0.84, 0.37), Vector3(0.66, 0.78, -0.12), Vector3(0.45, 0.66, -0.55), Vector3(0.01, 0.01, -0.89)]
	for i in rings.size():
		var r: Vector3 = rings[i]
		for j in 41:
			var a := TAU * j / 40.0
			var p := Vector3(r.x * sin(a) * (1.0 - 0.28 * cos(a)), r.y * cos(a), r.z + 0.14 * cos(a))
			p.y += 0.17 * pow(maxf(cos(a), 0), 12.0) if i > 1 else 0.0
			var value := 0.81 + 0.15 * sin(9.0 * a)
			var tint := Color(value, value * 0.99, value * 0.97, 0)
			if i < 3:
				tint = Color(0.055, 0.044, 0.067, 0)
			elif i == 3:
				tint = Color(1.0, 0.77, 0.36, 0)
			_stitch(Vector3(0, 1.54, 0.13) + turn * p, Vector2(j / 40.0, i / 7.0), tint, 41 if i and j else 0)

func horn() -> ArrayMesh:
	var parts := Shell.new()
	var axis := Vector3(-0.85, -0.29, 0.53).normalized()
	parts.profile(Vector3.ZERO, axis, PackedVector2Array([
		Vector2(0, 0.17), Vector2(0.09, 0.18), Vector2(0.24, 0.092), Vector2(1.96, 0.121),
		Vector2(2.23, 0.19), Vector2(2.46, 0.14), Vector2(3.42, 0.184), Vector2(3.96, 0.25),
		Vector2(4.38, 0.38), Vector2(4.77, 0.59), Vector2(5.04, 0.84), Vector2(5.13, 0.99),
		Vector2(5.19, 1.02), Vector2(5.26, 0.98), Vector2(5.24, 0.89), Vector2(4.84, 0.51),
		Vector2(4.52, 0.31), Vector2(4.14, 0.16), Vector2(4.11, 0)
	]), GOLD)
	for band: Vector2 in [Vector2(0.39, 0.15), Vector2(1.12, 0.18), Vector2(2.21, 0.25), Vector2(3.46, 0.24), Vector2(4.39, 0.44), Vector2(4.79, 0.66)]:
		parts.profile(axis * band.x, axis, PackedVector2Array([Vector2(-0.07, band.y * 0.76), Vector2(-0.04, band.y), Vector2(0.04, band.y), Vector2(0.07, band.y * 0.84)]), 0xffdc79, 1.0, 24)
	for side: int in [-1, 1]:
		var shoulder := Vector3(side * 0.72, 0.74, 0.05) - MOUTH
		var elbow := Vector3(-1.59, -1.49, -0.06) if side < 0 else Vector3(0.59, -1.34, 0.48)
		var hand := axis * (1.73 if side < 0 else 0.73)
		var wrist := hand + Vector3(0.06, -0.31, 0)
		parts.curve(shoulder, shoulder.lerp(elbow, 0.56) + Vector3.UP * 0.14, elbow, 0.42, 0x99949a, 0.36)
		parts.curve(elbow, elbow.lerp(wrist, 0.42) + Vector3.DOWN * 0.12, wrist, 0.37, 0xd1c9bc, 0.22)
		parts.curve(elbow, elbow + Vector3(0.14, -0.71, -0.19), elbow + Vector3(0.57, -1.85, -0.53), 0.33, 0x817c86)
		parts.profile(wrist, (hand - wrist).normalized(), PackedVector2Array([Vector2(-0.12, 0.26), Vector2(-0.09, 0.28), Vector2(0.04, 0.23), Vector2(0.07, 0.16)]), GOLD, 1.0, 16)
		parts.curve(wrist, hand + Vector3(0, -0.16, 0.09), hand, 0.16, BONE, 0.15)
		for j in 4:
			var joint := hand + axis * (j - 1.5) * 0.096
			parts.curve(joint + Vector3(0, -0.11, 0.11), joint + Vector3(0.09, 0.088, 0.16), joint + Vector3(0, 0.136, -0.028), 0.053, BONE, 0.036)
	parts.generate_normals()
	return parts.commit()
