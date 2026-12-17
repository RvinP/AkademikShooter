extends Node3D

const CENTERS := [Vector3(-18, 0, -615), Vector3(18, 0, -1410)]
const DEEP := Vector3(41, 0, 54)
const SECTORS := 192
const RINGS := 14
const LEVEL := 0.075

var _rng := RandomNumberGenerator.new()
var _patina: ImageTexture

func _ready() -> void:
	_rng.seed = 4613
	var image := preload("res://siege_patina.png").get_image()
	image.generate_mipmaps()
	_patina = ImageTexture.create_from_image(image)
	var fern := preload("res://primeval_sprays.gd").new().fern()
	var rush := _rush()
	var rock := _rock()
	var light := QuadMesh.new()
	light.material = _material(preload("res://grotto_light.gdshader"), "flow")
	for i in CENTERS.size():
		var lake := StaticBody3D.new()
		lake.position = CENTERS[i]
		add_child(lake)
		var phase := i * 2.37
		_basin(lake, phase)
		_verge(lake, phase, fern, rush, rock, light)
		if i == 0:
			_jetty(lake)
		else:
			_snags(lake)
			_skiff(lake)

func _material(shader: Shader, texture_name := "patina") -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(texture_name, _patina)
	return material

func _shore(a: float, phase: float) -> Vector3:
	var swell := 0.74 * sin(3 * a + phase) + 0.49 * cos(5 * a - phase) + 0.42 * cos(11 * a)
	swell += 0.22 * sin(22 * a + phase) + 0.1 * cos(43 * a) - 2.35 * pow(maxf(0, cos(4 * a - phase - 1.2)), 6)
	return Vector3(cos(a) * (46.5 + swell), 0, sin(a) * (60.5 + swell))

func _basin(lake: StaticBody3D, phase: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(41, 46))
	st.add_vertex(Vector3.UP * LEVEL)
	var hull := PackedVector3Array()
	const ROW := RINGS + 3
	for i in SECTORS:
		var a := TAU * i / SECTORS
		var deep := DEEP * Vector3(cos(a), 0, sin(a))
		var bank := _shore(a, phase)
		var outward := bank.normalized()
		var depth := bank.distance_to(deep)
		assert(depth > 1.0 and absf(bank.x) + 1.4 < 50.0)
		if i % 3 == 0:
			hull.append(deep + Vector3.DOWN * 0.4)
			hull.append(deep + Vector3.UP * 3.2)
		var radius := deep.length()
		for j in range(1, RINGS + 1):
			var t := float(j) / RINGS
			var inside := radius * (1.0 - t)
			st.set_uv(Vector2(inside, depth + inside))
			st.add_vertex(deep * t + Vector3.UP * LEVEL)
		st.set_uv(Vector2(-depth, 0))
		st.add_vertex(bank + Vector3.UP * LEVEL)
		st.set_uv(Vector2(-depth - 0.48, -0.48))
		st.add_vertex(bank + outward * 0.48 + Vector3.UP * _rng.randf_range(0.1, 0.21))
		st.set_uv(Vector2(-depth - 1.4, -1.4))
		st.add_vertex(bank + outward * 1.4 - Vector3.UP * 0.045)
	for i in SECTORS:
		var first := 1 + i * ROW
		var next := 1 + (i + 1) % SECTORS * ROW
		st.add_index(0)
		st.add_index(first)
		st.add_index(next)
		for j in ROW - 1:
			st.add_index(first + j)
			st.add_index(first + j + 1)
			st.add_index(next + j)
			st.add_index(next + j)
			st.add_index(first + j + 1)
			st.add_index(next + j + 1)
	var water := _material(preload("res://tarn_water.gdshader"))
	water.set_shader_parameter("peat", phase > 0)
	var surface := MeshInstance3D.new()
	surface.mesh = st.commit()
	surface.material_override = water
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.visibility_range_end = 235
	lake.add_child(surface)
	var barrier := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = hull
	barrier.shape = shape
	lake.add_child(barrier)

func _batch(lake: Node3D, mesh: Mesh, poses: Array[Transform3D], shadows := false) -> void:
	var motes := mesh is QuadMesh
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = motes
	batch.mesh = mesh
	batch.instance_count = poses.size()
	for i in poses.size():
		batch.set_instance_transform(i, poses[i])
		if motes:
			batch.set_instance_custom_data(i, Color(0, _rng.randf(), 0, 0))
	var group := MultiMeshInstance3D.new()
	group.multimesh = batch
	group.visibility_range_end = 168
	if motes:
		group.extra_cull_margin = 2
	if not shadows:
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lake.add_child(group)

func _verge(lake: Node3D, phase: float, fern: Mesh, rush: Mesh, rock: Mesh, light: Mesh) -> void:
	var leaves: Array[Transform3D] = []
	var reeds: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	var sparks: Array[Transform3D] = []
	for i in 152:
		var a := TAU * i / 152
		var patch := sin(a * 9 + phase) + 0.56 * cos(a * 17 - phase)
		var bank := _shore(a, phase)
		var outward := bank.normalized()
		for j in 9:
			var turn := Basis(Vector3.UP, _rng.randf() * TAU)
			var spread := turn.x * _rng.randf_range(0.2, 1.8)
			var p := bank + spread + outward * _rng.randf_range(0.6, 6.4)
			if absf(p.x) < 48.5 and Vector2(p.x / 51.5, p.z / 66.5).length_squared() < 1:
				leaves.append(Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.48, 1.32)), p))
			p = bank + spread - outward * 1.1
			if absf(p.x) > 48.7:
				continue
			if patch > 0 and j < 6:
				var height := _rng.randf_range(0.55, 1.28) * (0.62 + patch * 0.45)
				reeds.append(Transform3D(turn, p).scaled_local(Vector3(1, height, 1)))
			elif patch < -0.4 and j < 5:
				var radius := _rng.randf_range(0.28, 1.06) / (1 + j * 0.48)
				stones.append(Transform3D(turn, p).scaled_local(Vector3(1.0, 0.54, 0.77) * radius))
		var glow := bank - outward * _rng.randf_range(1.5, 14.0)
		glow.y = _rng.randf_range(0.64, 2.3)
		sparks.append(Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.34, 0.79)), glow))
	_batch(lake, fern, leaves)
	_batch(lake, rush, reeds)
	_batch(lake, rock, stones)
	_batch(lake, light, sparks)

func _rush() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var start := 0
	for i in 22:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var root := ray * _rng.randf_range(0.02, 0.37)
		var stem := i < 4
		var h := _rng.randf_range(1.04, 1.38) if stem else _rng.randf_range(0.38, 0.95)
		var tip := root + Vector3.UP * h + ray * (0.14 if stem else 0.39)
		var knee := root.lerp(tip, 0.76 if stem else 0.6)
		if not stem:
			knee.y += 0.12
		var width := ray.cross(Vector3.UP) * (0.012 if stem else 0.03)
		for p: Vector3 in [root - width, root + width, knee - width, knee + width, tip]:
			st.set_uv(Vector2(p.y, 0))
			st.add_vertex(p)
		for k: int in [0, 1, 2, 1, 3, 2, 2, 3, 4]:
			st.add_index(start + k)
		start += 5
		if stem:
			width *= 3.0
			st.set_uv(Vector2(h, 1))
			for p: Vector3 in [knee - width, knee + width, tip - width, tip + width]:
				st.add_vertex(p)
			for k: int in [0, 1, 2, 1, 3, 2]:
				st.add_index(start + k)
			start += 4
	var material := ShaderMaterial.new()
	material.shader = preload("res://tarn_reeds.gdshader")
	st.set_material(material)
	return st.commit()

func _rock() -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 8
	sphere.rings = 4
	var arrays := sphere.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var p := points[i]
		points[i] *= 0.93 + 0.16 * sin(p.x * 5 + p.y * 3 - p.z * 7)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var stone := _material(preload("res://primeval_earth.gdshader"))
	stone.set_shader_parameter("stone", true)
	mesh.surface_set_material(0, stone)
	return mesh

func _jetty(lake: Node3D) -> void:
	var planks: Array[Transform3D] = []
	var pier := Transform3D(Basis(Vector3.UP, -0.36), _shore(0.09, 0) + Vector3.RIGHT)
	for i in 29:
		if i in [17, 18, 21, 25, 26]:
			continue
		var fall := smoothstep(13, 30, i)
		var pos := Vector3(-i * 0.31, 0.245 - fall * 0.2, _rng.randf_range(-0.09, 0.09))
		var tilt := Basis(Vector3.UP, _rng.randf_range(-0.024, 0.024) - fall * 0.32)
		tilt *= Basis(Vector3.RIGHT, PI / 2 + fall * 0.18)
		planks.append(pier * Transform3D(tilt, pos).scaled_local(Vector3(0.285, 2.16, 0.11)))
	for side: int in [-1, 1]:
		var rail := Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-3.2, 0.126, 0.78 * side))
		planks.append(pier * rail.scaled_local(Vector3(0.13, 6.4, 0.14)))
		for i in 5:
			var post := Vector3(-0.4 - i * 2.1, 0, 1.12 * side)
			var cant := Basis(Vector3.RIGHT, _rng.randf_range(-0.16, 0.16) + 0.024 * i * i * side)
			planks.append(pier * Transform3D(cant, post).scaled_local(Vector3(0.21, _rng.randf_range(1.1, 2.3), 0.21)))
	_timber(lake, planks)

func _skiff(lake: Node3D) -> void:
	var hull: Array[Transform3D] = []
	var list := Basis(Vector3.UP, -0.67) * Basis(Vector3.FORWARD, 0.16) * Basis(Vector3.RIGHT, 0.083)
	var wreck := Transform3D(list, Vector3(-37, 0.16, -5))
	for side: int in [-1, 1]:
		for row in 4:
			var start := Vector3.ZERO
			for i in 9:
				var t := i / 8.0
				var beam := (0.6 + 0.091 * row) * (1.0 - pow(absf(t - 0.39) / 0.61, 2.36))
				var end := Vector3(side * beam, row * 0.146 + 0.32 * t * t, 2.4 - 5.2 * t)
				if i > 0:
					var delta := end - start
					var turn := Basis.looking_at(delta) * Basis(Vector3.RIGHT, -PI / 2)
					var plank := Transform3D(turn, (start + end) * 0.5)
					hull.append(wreck * plank.scaled_local(Vector3(0.104, delta.length() + 0.046, 0.15)))
				start = end
	var across := Basis(Vector3.BACK, PI / 2)
	for z: float in [-0.88, 0.86]:
		hull.append(wreck * Transform3D(across, Vector3(0, 0.35, z)).scaled_local(Vector3(0.087, 1.58, 0.36)))
	hull.append(wreck * Transform3D(across, Vector3(0, 0.2, 2.4)).scaled_local(Vector3(0.59, 1.14, 0.11)))
	_timber(lake, hull)

func _timber(lake: Node3D, planks: Array[Transform3D]) -> void:
	var timber := BoxMesh.new()
	timber.material = _material(preload("res://primeval_bark.gdshader"))
	_batch(lake, timber, planks, true)

func _snags(lake: Node3D) -> void:
	var limbs: Array[Transform3D] = []
	for i in 12:
		var root := Vector3(-33, 0, 10) if i == 0 else DEEP * Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * _rng.randf_range(0.52, 0.94)
		var height := 7.8 if i == 0 else _rng.randf_range(1.6, 9.4)
		var bole := Vector3(_rng.randf_range(-0.3, 0.3), 1, _rng.randf_range(-0.26, 0.26)) * height
		_limb(limbs, root, bole, height * 0.047)
		for j in 5:
			var base := root + bole * _rng.randf_range(0.25, 0.86)
			var ray := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4 + i)
			var fork := (ray + Vector3.UP * _rng.randf_range(0.12, 1.4)) * height * 0.21
			_limb(limbs, base, fork, height * 0.016)
			_limb(limbs, base + fork * 0.83, (Vector3.UP + ray * 0.24) * height * 0.14, height * 0.007)
	var branch := CylinderMesh.new()
	branch.radial_segments = 7
	branch.rings = 0
	branch.bottom_radius = 1.0
	branch.top_radius = 0.22
	branch.height = 1.0
	branch.material = _material(preload("res://primeval_bark.gdshader"))
	_batch(lake, branch, limbs, true)

func _limb(limbs: Array[Transform3D], root: Vector3, axis: Vector3, radius: float) -> void:
	var frame := Basis(Quaternion(Vector3.UP, axis.normalized()))
	limbs.append(Transform3D(frame, root + axis * 0.5).scaled_local(Vector3(radius, axis.length(), radius)))
