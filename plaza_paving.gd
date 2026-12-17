extends StaticBody3D

const RADIUS := 300.0
const MAP_SCALE := RADIUS / 100.0
const LIMIT := 460.0
const DIG_RADIUS := 14.0
const CELLS := 32
const STEP := 0.5
const BLOCK := 3
const TILES := 2 * BLOCK * ceili((LIMIT + DIG_RADIUS) / (BLOCK * CELLS * STEP))
const SIDE := TILES * CELLS + 1
const HALF := (SIDE - 1) * 0.5
const BURSTS := 20
const PIECES := 96

var _samples := PackedVector2Array()
var _indices := PackedInt32Array()
var _vertices := PackedVector3Array()
var _heights := PackedFloat32Array()
var _marks := PackedVector2Array()
var _tiles: Array[CollisionShape3D] = []
var _flat := MultiMesh.new()
var _slab: ConcavePolygonShape3D
var _plate: ConcavePolygonShape3D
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
	_paving.set_shader_parameter("radius", RADIUS)
	_ejecta.shader = preload("res://plaza_ejecta.gdshader")
	_ejecta.set_shader_parameter("clouds", clouds)
	_samples.resize(SIDE * SIDE)
	_vertices.resize((CELLS + 1) * (CELLS + 1))
	_heights.resize(_vertices.size())
	_marks.resize(_vertices.size())
	for z in CELLS + 1:
		for x in CELLS + 1:
			_vertices[z * (CELLS + 1) + x] = Vector3(x - CELLS * 0.5, 0, z - CELLS * 0.5)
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
	_plate = flat.create_trimesh_shape()
	var slab := PlaneMesh.new()
	slab.size = flat.size * BLOCK
	_slab = slab.create_trimesh_shape()
	_flat.transform_format = MultiMesh.TRANSFORM_3D
	_flat.mesh = flat
	_tiles.resize(TILES * TILES)
	_flat.instance_count = _tiles.size() + 4
	for i in 2:
		var offset := (2 * i - 1) * HALF * STEP * 2.0
		var north := Transform3D(Basis.from_scale(Vector3(3 * TILES, 1, TILES)), Vector3(0, 0, offset))
		var east := Transform3D(Basis.from_scale(Vector3(TILES, 1, TILES)), Vector3(offset, 0, 0))
		_flat.set_instance_transform(_tiles.size() + 2 * i, north)
		_flat.set_instance_transform(_tiles.size() + 2 * i + 1, east)
	for z in TILES:
		for x in TILES:
			_flat.set_instance_transform(z * TILES + x, Transform3D(Basis.IDENTITY, _center(x, z, 1)))
			if x % BLOCK == 0 and z % BLOCK == 0:
				_tile(x, z, BLOCK, _slab)
	var floor_mesh := MultiMeshInstance3D.new()
	floor_mesh.multimesh = _flat
	floor_mesh.material_override = _paving
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mesh)
	_origins.resize(BURSTS)
	_births.resize(BURSTS)
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = BoxMesh.new()
	field.instance_count = BURSTS * PIECES
	for i in field.instance_count:
		field.set_instance_transform(i, Transform3D.IDENTITY)
	field.custom_aabb = AABB(Vector3(-1152, -160, -1152), Vector3(2304, 560, 2304))
	_debris.multimesh = field
	_debris.material_override = _ejecta
	_debris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_debris.visible = false
	add_child(_debris)

func _center(x: int, z: int, span: int) -> Vector3:
	return Vector3((x + 0.5 * span) * CELLS - HALF, 0, (z + 0.5 * span) * CELLS - HALF) * STEP

func _tile(x: int, z: int, span: int, shape: ConcavePolygonShape3D) -> void:
	var tile := CollisionShape3D.new()
	tile.position = _center(x, z, span)
	tile.shape = shape
	add_child(tile)
	_tiles[z * TILES + x] = tile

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
	_cut(point, radius, depth, false)
	burst(Vector3(point.x, surface, point.z), radius)

func dig(point: Vector3) -> void:
	var surface := height_at(point)
	_cut(point, DIG_RADIUS, minf(100.0, 20.0 - surface), true)
	burst(Vector3(point.x, surface, point.z), DIG_RADIUS)

func _cut(point: Vector3, radius: float, depth: float, flat_bottom: bool) -> void:
	var center := Vector2(point.x, point.z) / STEP + Vector2.ONE * HALF
	var reach := Vector2.ONE * (radius / STEP)
	var first := (center - reach).max(Vector2.ZERO)
	var last := (center + reach).min(Vector2.ONE * (SIDE - 1))
	var scale := STEP * STEP / (radius * radius)
	var changed := false
	for z in range(ceili(first.y), floori(last.y) + 1):
		for x in range(ceili(first.x), floori(last.x) + 1):
			var weight := 1.0 - center.distance_squared_to(Vector2(x, z)) * scale
			if weight > 0.0:
				var i := z * SIDE + x
				var height := -depth * smoothstep(0.0, 0.64, weight) if flat_bottom else -depth * weight * weight
				var sample := Vector2(minf(_samples[i].x, height), _age)
				if flat_bottom and sample.x == _samples[i].x:
					continue
				_samples[i] = sample
				changed = true
	if not changed:
		return
	for z in range(maxi(0, ceili(first.y / CELLS) - 1), mini(TILES, floori(last.y / CELLS) + 1)):
		for x in range(maxi(0, ceili(first.x / CELLS) - 1), mini(TILES, floori(last.x / CELLS) + 1)):
			var corner := Vector2(x, z) * CELLS
			if center.distance_squared_to(center.clamp(corner, corner + Vector2.ONE * CELLS)) < reach.x * reach.x:
				_rebuild(x, z)

func burst(point: Vector3, radius: float) -> void:
	_origins[_slot] = Vector4(point.x, point.y, point.z, radius)
	_births[_slot] = _age
	_ejecta.set_shader_parameter("origins", _origins)
	_ejecta.set_shader_parameter("births", _births)
	_ejecta.set_shader_parameter("age", _age)
	_slot = (_slot + 1) % BURSTS
	_settled = maxf(_settled, _age + sqrt(radius) * 0.94)
	_debris.visible = true

func _rebuild(tx: int, tz: int) -> void:
	var i := 0
	for z in CELLS + 1:
		var row := (tz * CELLS + z) * SIDE + tx * CELLS
		for x in CELLS + 1:
			var sample := _samples[row + x]
			var height := sample.x / STEP
			_vertices[i].y = height
			_heights[i] = height
			_marks[i] = sample
			i += 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_TEX_UV] = _marks
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var bx := tx - tx % BLOCK
	var bz := tz - tz % BLOCK
	var block := _tiles[bz * TILES + bx]
	if block.shape == _slab:
		block.free()
		for z in range(bz, bz + BLOCK):
			for x in range(bx, bx + BLOCK):
				_tile(x, z, 1, _plate)
	var index := tz * TILES + tx
	var tile := _tiles[index]
	var surface := tile.shape as HeightMapShape3D
	if not surface:
		surface = HeightMapShape3D.new()
		surface.map_width = CELLS + 1
		surface.map_depth = CELLS + 1
		tile.scale = Vector3.ONE * STEP
		tile.shape = surface
		_flat.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		var face := MeshInstance3D.new()
		face.material_override = _paving
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tile.add_child(face)
	tile.get_child(0).mesh = mesh
	surface.map_data = _heights

func advance(delta: float) -> void:
	_age += delta
	_paving.set_shader_parameter("age", _age)
	if _debris.visible:
		_debris.visible = _age < _settled
		_ejecta.set_shader_parameter("age", _age)
