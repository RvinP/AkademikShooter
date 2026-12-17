extends StaticBody3D

const TILES := 14
const CELLS := 32
const STEP := 0.5
const SIDE := TILES * CELLS + 1
const HALF := (SIDE - 1) * 0.5
const BURSTS := 20
const PIECES := 96

var _samples := PackedVector2Array()
var _indices := PackedInt32Array()
var _tiles: Array[CollisionShape3D] = []
var _paving := ShaderMaterial.new()
var _ejecta := ShaderMaterial.new()
var _debris := MultiMeshInstance3D.new()
var _origins := PackedVector4Array()
var _births := PackedFloat32Array()
var _slot := 0
var _age := 0.0
var _settled := 0.0

func _ready() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.045
	noise.fractal_octaves = 5
	var image := noise.get_seamless_image(256, 256)
	image.generate_mipmaps()
	var clouds := ImageTexture.create_from_image(image)
	_paving.shader = preload("res://plaza_gold.gdshader")
	_paving.set_shader_parameter("clouds", clouds)
	_ejecta.shader = preload("res://plaza_ejecta.gdshader")
	_ejecta.set_shader_parameter("clouds", clouds)
	_samples.resize(SIDE * SIDE)
	for z in CELLS:
		for x in CELLS:
			var a := z * (CELLS + 1) + x
			var c := a + CELLS + 1
			_indices.append(a)
			_indices.append(a + 1)
			_indices.append(c)
			_indices.append(c + 1)
			_indices.append(c)
			_indices.append(a + 1)
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * CELLS * STEP
	var shape := flat.create_trimesh_shape()
	for z in TILES:
		for x in TILES:
			var tile := CollisionShape3D.new()
			tile.position = Vector3((x + 0.5) * CELLS - HALF, 0, (z + 0.5) * CELLS - HALF) * STEP
			tile.shape = shape
			var face := MeshInstance3D.new()
			face.material_override = _paving
			face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			face.mesh = flat
			tile.add_child(face)
			add_child(tile)
			_tiles.append(tile)
	_origins.resize(BURSTS)
	_births.resize(BURSTS)
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = BoxMesh.new()
	field.instance_count = BURSTS * PIECES
	for i in field.instance_count:
		field.set_instance_transform(i, Transform3D.IDENTITY)
	field.custom_aabb = AABB(Vector3(-132, -3, -132), Vector3(264, 19, 264))
	_debris.multimesh = field
	_debris.material_override = _ejecta
	_debris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_debris.visible = false
	add_child(_debris)

func height_at(point: Vector3) -> float:
	var grid := Vector2(point.x, point.z) / STEP + Vector2.ONE * HALF
	if grid.x < 0 or grid.y < 0 or grid.x >= SIDE - 1 or grid.y >= SIDE - 1:
		return 0.0
	var cell := grid.floor()
	var f := grid - cell
	var a := int(cell.y) * SIDE + int(cell.x)
	var b := _samples[a + 1].x
	var c := _samples[a + SIDE].x
	if f.x + f.y <= 1.0:
		return _samples[a].x * (1.0 - f.x - f.y) + b * f.x + c * f.y
	return _samples[a + SIDE + 1].x * (f.x + f.y - 1.0) + b * (1.0 - f.y) + c * (1.0 - f.x)

func strike(point: Vector3, radius: float) -> void:
	var surface := height_at(point)
	var depth := minf(1.48, minf(radius * 0.24, radius * 0.19 - surface * 0.27))
	var center := Vector2(point.x, point.z) / STEP + Vector2.ONE * HALF
	var reach := Vector2.ONE * (radius / STEP)
	var first := (center - reach).max(Vector2.ZERO)
	var last := (center + reach).min(Vector2.ONE * (SIDE - 1))
	var scale := STEP * STEP / (radius * radius)
	for z in range(ceili(first.y), floori(last.y) + 1):
		for x in range(ceili(first.x), floori(last.x) + 1):
			var weight := 1.0 - center.distance_squared_to(Vector2(x, z)) * scale
			if weight > 0.0:
				var i := z * SIDE + x
				_samples[i] = Vector2(minf(_samples[i].x, -depth * weight * weight), _age)
	for z in range(maxi(0, ceili(first.y / CELLS) - 1), mini(TILES, floori(last.y / CELLS) + 1)):
		for x in range(maxi(0, ceili(first.x / CELLS) - 1), mini(TILES, floori(last.x / CELLS) + 1)):
			_rebuild(x, z)
	_origins[_slot] = Vector4(point.x, surface, point.z, radius)
	_births[_slot] = _age
	_ejecta.set_shader_parameter("origins", _origins)
	_ejecta.set_shader_parameter("births", _births)
	_ejecta.set_shader_parameter("age", _age)
	_slot = (_slot + 1) % BURSTS
	_settled = maxf(_settled, _age + sqrt(radius) * 0.94)
	_debris.visible = true

func _rebuild(tx: int, tz: int) -> void:
	var vertices := PackedVector3Array()
	var marks := PackedVector2Array()
	vertices.resize((CELLS + 1) * (CELLS + 1))
	marks.resize(vertices.size())
	var i := 0
	for z in CELLS + 1:
		var row := (tz * CELLS + z) * SIDE + tx * CELLS
		for x in CELLS + 1:
			var sample := _samples[row + x]
			vertices[i] = Vector3((x - CELLS * 0.5) * STEP, sample.x, (z - CELLS * 0.5) * STEP)
			marks[i] = sample
			i += 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = marks
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var tile := _tiles[tz * TILES + tx]
	var face := tile.get_child(0) as MeshInstance3D
	face.mesh = mesh
	tile.shape = mesh.create_trimesh_shape()

func advance(delta: float) -> void:
	_age += delta
	_paving.set_shader_parameter("age", _age)
	if _debris.visible:
		_debris.visible = _age < _settled
		_ejecta.set_shader_parameter("age", _age)
