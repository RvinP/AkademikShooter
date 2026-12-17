extends RefCounted

const PETALS := [Color("ffefcf"), Color("ed5472"), Color("ffa728"), Color("bb82ff"), Color("789bff")]

var _rng := RandomNumberGenerator.new()
var _grass: ArrayMesh
var _flowers: ArrayMesh

func _init() -> void:
	_rng.seed = 7019
	_grass = _plants(false)
	_flowers = _plants(true)

func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, petal := false) -> void:
	for v: Vector3 in [a, b, c]:
		st.set_uv(Vector2(1.0 if petal else 0.0, v.y))
		st.add_vertex(v)

func _plants(bloom: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in (3 if bloom else 10):
		var outward := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var across := outward.cross(Vector3.UP)
		var foot := outward * _rng.randf_range(0.06, 0.2)
		var height := _rng.randf_range(0.75, 1.07) if bloom else _rng.randf_range(0.26, 0.82)
		var knee := foot + Vector3.UP * 0.58 * height + outward * 0.045
		var tip := foot + Vector3.UP * height + outward * _rng.randf_range(0.12, 0.33)
		var width := across * (0.012 if bloom else _rng.randf_range(0.018, 0.043))
		st.set_color(Color("a6c85e") if bloom else Color(1, 1, 1, 0))
		_triangle(st, foot - width, knee - width, foot + width)
		_triangle(st, foot + width, knee - width, knee + width)
		_triangle(st, knee - width, tip, knee + width)
		if bloom:
			_triangle(st, knee, knee + across * 0.21 + Vector3.UP * 0.15, knee + Vector3.UP * 0.085)
			_blossom(st, tip, outward, across)
		elif i % 4 == 0:
			st.set_color(Color("ffe279"))
			_triangle(st, tip - width, tip + width, tip + Vector3.UP * 0.17 + outward * 0.09)
	st.generate_normals()
	var material := ShaderMaterial.new()
	material.shader = preload("res://garden_wind.gdshader")
	st.set_material(material)
	return st.commit()

func _blossom(st: SurfaceTool, tip: Vector3, outward: Vector3, across: Vector3) -> void:
	var normal := (Vector3.UP + outward * _rng.randf_range(0.18, 1.5)).normalized()
	for i in 7:
		var ray := across.rotated(normal, TAU * i / 7.0)
		var end := tip + ray * 0.111 + normal * 0.036
		var width := normal.cross(ray) * 0.049
		st.set_color(Color(1, 1, 1, 0))
		_triangle(st, tip, end - width, end + width, true)
		_triangle(st, end - width, end + ray * 0.031, end + width, true)
		st.set_color(Color("ffbf25"))
		_triangle(st, tip + normal * 0.05, tip + ray * 0.044, tip + ray.rotated(normal, TAU / 7.0) * 0.044)

func grow(host: Node3D, center: Vector3, radii: Vector2, high: bool) -> void:
	for bloom: bool in [false, true]:
		var patch := MultiMesh.new()
		patch.transform_format = MultiMesh.TRANSFORM_3D
		patch.use_custom_data = true
		patch.mesh = _flowers if bloom else _grass
		patch.instance_count = 1220 if bloom else 9400
		var count := 0
		for i in patch.instance_count:
			var local := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * 0.927 * radii
			var p := center + Vector3(local.x, -0.02, local.y)
			if high and (local.y < 4.7 or absf(p.x) < 2.25):
				continue
			var edge := absf(p.x + sin(p.z * 0.53) * 0.42)
			if not high and (p.z > 17.5 or edge < 0.94 + _rng.randf() * 0.51):
				continue
			var drift := sin(p.z + sin(p.x)) + cos(1.28 * p.x - p.z * 0.61)
			var height := _rng.randf_range(0.72, 1.21) + 0.14 * drift
			if not high:
				height *= lerpf(0.21, 1.0, smoothstep(1.15, 2.68, edge))
			var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(1, height, 1))
			var tint := Color("51943b").lerp(Color("d6da49"), 0.46 + 0.15 * drift + _rng.randf_range(-0.15, 0.15))
			if bloom:
				tint = PETALS[posmod(floori(drift * 1.16 + _rng.randf()), PETALS.size())]
			patch.set_instance_transform(count, Transform3D(basis, p))
			patch.set_instance_custom_data(count, tint)
			count += 1
		patch.visible_instance_count = count
		var field := MultiMeshInstance3D.new()
		field.multimesh = patch
		field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(field)
