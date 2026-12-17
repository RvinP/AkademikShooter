extends Node3D

const Sprays = preload("res://primeval_sprays.gd")
const SUN := Vector3(-0.34, 0.285, -1.0)
const Trail = preload("res://pilgrimage.gd")
const TILE := 32
const ROW := TILE + 1
const RADIUS := 4
const Elders = preload("res://forest_elders.gd")
const GIANTS = Elders.POSITIONS + preload("res://old_gods.gd").POSITIONS
const Mouth = Trail.Mouth
const WAKE := Vector2(0, 5)
const CLIFF := Rect2(-21, Mouth.EXIT.z - 17, 42, 24)

class Grove extends StaticBody3D:
	var trunks := PackedVector4Array()

var _shade := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()
var _land := FastNoiseLite.new()
var _patina: ImageTexture
var _vertices := 0
var _light_z := INF
var _sun := DirectionalLight3D.new()
var _env := Environment.new()
var _center := Vector2i.MAX
var _tiles: Dictionary[Vector2i,Grove] = {}
var _pending: Array[Vector2i] = []
var _tile: Grove
var _corner: Vector3
var _trees: Array[Mesh] = []
var _stone: Mesh
var _tuft: Mesh
var _fern: Mesh
var _earth: ShaderMaterial
var _mist_material: ShaderMaterial
var _rows := PackedFloat32Array()

func _ready() -> void:
	_rng.seed = 48577
	_land.seed = 139
	_land.frequency = 0.12
	var image := preload("res://siege_patina.png").get_image()
	image.generate_mipmaps()
	_patina = ImageTexture.create_from_image(image)
	_dawn()
	_shade.resize(ROW * ROW)
	_rows.resize(ROW)
	var mouth := Mouth.new()
	mouth.material_override = _material(preload("res://forest_mouth.gdshader"))
	add_child(mouth)
	mouth.light_trail(Trail.signposts())
	add_child(Trail.Hamlets.new())
	add_child(Trail.Tarns.new())
	var sprays := Sprays.new()
	var bark := _material(preload("res://primeval_bark.gdshader"))
	_trees = [_tree(bark,sprays,4), _tree(bark,sprays,7)]
	_earth = _material(preload("res://primeval_earth.gdshader"))
	var stone := _material(preload("res://primeval_earth.gdshader"))
	stone.set_shader_parameter("stone",true)
	_stone = _rock(stone)
	_tuft = _sedges()
	_fern = sprays.fern()
	_mist()
	follow(Vector3.ZERO)

func follow(foot: Vector3) -> void:
	var center := Vector2i(roundi(foot.x/TILE),roundi(foot.z/TILE))
	if _center != center:
		_center = center
		_queue_tiles()
	if not _pending.is_empty():
		_build(_pending.pop_back())
	if absf(foot.z-_light_z) < 1.0:
		return
	_light_z = foot.z
	var night := Trail.darkness(foot.z)
	_sun.light_energy = lerpf(1.27,0.22,night)
	_env.ambient_light_energy = lerpf(0.54,0.32,night)
	_env.fog_light_color = Color("788d93").lerp(Color("36506a"),night)
	_env.fog_light_energy = lerpf(0.71,0.42,night)
	_env.fog_depth_end = lerpf(106.0,95.0,night)
	_mist_material.set_shader_parameter("tint", _env.fog_light_color * _env.fog_light_energy)
	_env.sky.sky_material.set_shader_parameter("night",night)

func _queue_tiles() -> void:
	for key: Vector2i in _tiles.keys():
		var d := (key-_center).abs()
		if maxi(d.x,d.y) > RADIUS:
			_tiles[key].queue_free()
			_tiles.erase(key)
	_pending.clear()
	for dz in range(-RADIUS,RADIUS+1):
		for dx in range(-RADIUS,RADIUS+1):
			var key := _center + Vector2i(dx,dz)
			if not _tiles.has(key):
				_pending.append(key)
	_pending.sort_custom(func(a:Vector2i,b:Vector2i): return a.distance_squared_to(_center) > b.distance_squared_to(_center))
	while not _pending.is_empty() and _pending.back().distance_squared_to(_center) <= 2:
		_build(_pending.pop_back())

func _build(key: Vector2i) -> void:
	_tile = Grove.new()
	_tiles[key] = _tile
	_corner = Vector3(key.x * TILE - TILE/2,0,key.y * TILE - TILE/2)
	_rng.seed = 48577 + key.x * 751 + key.y * 15013
	_shade.fill(0)
	for row in ROW:
		_rows[row] = Trail.road(_corner.z+row)
	_grove(_corner,_trees)
	_scree(_corner,_stone)
	if _edge(_corner+Vector3(16,0,16)) < 16:
		_meadow(_corner,_tuft,_fern)
	if key == Vector2i.ZERO:
		var near: Array[Transform3D] = []
		for p: Vector3 in [Vector3(-3.1,0,-5),Vector3(3.35,0,-4),Vector3(-6,0,1.5),Vector3(6,0,2.1),Vector3(-4.3,0,6.1),Vector3(4.5,0,6.3)]:
			_trunk(p,0.64)
			near.append(_place(p,Vector3(1.14,0.92,1.14)))
		_batch(_trees[1],near,108,true)
	_valley()
	add_child(_tile)

func trunks_near(foot: Vector3) -> PackedVector4Array:
	var trees := PackedVector4Array()
	for key: Vector2i in _tiles:
		if absf(key.x*TILE-foot.x) < 70 and absf(key.y*TILE-foot.z) < 70:
			trees.append_array(_tiles[key].trunks)
	return trees

func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("patina", _patina)
	return material

func _dawn() -> void:
	var clouds := _material(preload("res://primeval_sky.gdshader"))
	clouds.set_shader_parameter("sun", SUN.normalized())
	var env := _env
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = clouds
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c8d3d5")
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_density = 1.0
	env.fog_depth_begin = 5.0
	env.fog_depth_curve = 1.25
	env.fog_sky_affect = 0.14
	env.fog_height = 1.5
	env.fog_height_density = 0.006
	env.fog_sun_scatter = 0.09
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := _sun
	sun.basis = Basis.looking_at(-SUN)
	sun.light_color = Color("ffe5c2")
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.28
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_max_distance = 46
	sun.directional_shadow_fade_start = 0.62
	sun.shadow_normal_bias = 0.55
	add_child(sun)

func _start() -> SurfaceTool:
	_vertices = 0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _join(st: SurfaceTool, width: int, closed := true) -> void:
	var start := _vertices - width * 2
	for i in (width if closed else width - 1):
		var a := start + i
		var b := start + (i + 1) % width
		st.add_index(a)
		st.add_index(b)
		st.add_index(a + width)
		st.add_index(a + width)
		st.add_index(b)
		st.add_index(b + width)

func _edge(p: Vector3) -> float:
	return maxf(absf(p.x)-Trail.BORDER, maxf(p.z-Trail.SOUTH,Trail.NORTH-p.z))

func _height(p: Vector3) -> float:
	var edge := _edge(p)
	if edge <= 0.0:
		return 0.0
	return minf(edge*0.83,65.0) * (0.95 + _land.get_noise_2d(p.x*0.38, p.z*0.38))

func _valley() -> void:
	var earth := _start()
	for z in ROW:
		for x in ROW:
			var p := _corner + Vector3(x,0,z)
			p.y = _height(p)
			var shade := _shade[_vertices]
			if absf(p.x) < 6 and p.z < Mouth.EXIT.z + 8:
				shade = maxf(shade, 1.0-smoothstep(-3,8,p.z-Mouth.EXIT.z))
			earth.set_uv(Vector2(p.x-_rows[z],shade))
			earth.add_vertex(p)
			_vertices += 1
		if z > 0:
			_join(earth,ROW,false)
	earth.generate_normals()
	var valley := MeshInstance3D.new()
	valley.mesh = earth.commit()
	valley.material_override = _earth
	valley.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tile.add_child(valley)

func _mist() -> void:
	var st := _start()
	for radius: float in [62.0, 34.0, 17.0]:
		for y: float in [-1.0, 9.0]:
			for i in 48:
				var p := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 48) * radius
				st.add_vertex(p + Vector3.UP * y)
			_vertices += 48
		_join(st, 48)
	var banks := MeshInstance3D.new()
	banks.mesh = st.commit()
	banks.extra_cull_margin = -Trail.NORTH
	_mist_material = _material(preload("res://primeval_mist.gdshader"))
	banks.material_override = _mist_material
	banks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(banks)

func _batch(mesh: Mesh, poses: Array[Transform3D], distance: float, shadows := false) -> void:
	if poses.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = poses.size()
	for i in poses.size():
		batch.set_instance_transform(i, poses[i])
	var group := MultiMeshInstance3D.new()
	group.multimesh = batch
	group.visibility_range_end = distance
	if not shadows:
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tile.add_child(group)

func _place(p: Vector3, size: Vector3) -> Transform3D:
	p.y += _height(p)
	return Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), p).scaled_local(size)

func _ray() -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, TAU * _rng.randf())

func _glade(p: Vector3) -> float:
	return absf(p.x - _rows[clampi(roundi(p.z-_corner.z),0,TILE)])

func _reserved(p: Vector3, radius: float) -> bool:
	var point := Vector2(p.x,p.z)
	if CLIFF.has_point(point) or point.length_squared() < 100 or _glade(p) < 3.1 + radius or Trail.clear_land(p):
		return true
	for base: Vector3 in GIANTS:
		if absf(p.z-base.z) > 102:
			continue
		var giant := Vector2(base.x,base.z)
		var opening := base.z > -100
		var approach := WAKE if opening else Vector2(Trail.road(base.z),base.z+86)
		var closest := Geometry2D.get_closest_point_to_segment(point,approach,giant)
		if point.distance_squared_to(closest) < (72.0 if opening else 250.0):
			return true
		if not opening and absf(p.z-base.z)<24 and absf(p.x-base.x)<30:
			return true
	return false

func _grove(corner: Vector3, trees: Array) -> void:
	var old: Array[Transform3D] = []
	var young: Array[Transform3D] = []
	for x in 8:
		for z in 8:
			var height := _rng.randf_range(0.64, 1.39) + 0.18 * Trail.darkness(corner.z)
			var span := height * _rng.randf_range(0.75, 1.1)
			var radius := span * 0.56
			var inset := radius + 0.52
			var p := corner + Vector3(x * 4, 0, z * 4)
			p.x += _rng.randf_range(inset, 4.0 - inset)
			p.z += _rng.randf_range(inset, 4.0 - inset)
			if _edge(p) < 0:
				if _reserved(p, radius) or _rng.randf() < 0.32 - 0.3*Trail.darkness(p.z):
					continue
				_trunk(p, radius)
			else:
				p.y -= 2.0
			var poses := old if height > 1.0 else young
			poses.append(_place(p, Vector3(span, height, span)))
	_batch(trees[0], old, 108, true)
	_batch(trees[1], young, 108, true)

func _trunk(p: Vector3, radius: float) -> void:
	_tile.trunks.append(Vector4(p.x,0,p.z,radius))
	var box := BoxShape3D.new()
	box.size = Vector3(radius * 1.7, 6.0, radius * 1.7)
	var collider := CollisionShape3D.new()
	collider.position = p + Vector3.UP*3.0
	collider.shape = box
	_tile.add_child(collider)
	var at := p - _corner
	for z in range(maxi(0,roundi(at.z)-2),mini(ROW,roundi(at.z)+3)):
		for x in range(maxi(0,roundi(at.x)-2),mini(ROW,roundi(at.x)+3)):
			var i := z * ROW + x
			var distance := Vector2(x-at.x,z-at.z).length()
			_shade[i] = maxf(_shade[i],1.0-smoothstep(radius,radius+1.75,distance))

func _tree(bark: Material, sprays: Sprays, crown_start: int) -> ArrayMesh:
	var st := _start()
	sprays.begin()
	var p := Vector3.ZERO
	var lean := _ray() * 0.127
	var knots := PackedVector3Array()
	var phase := _rng.randf() * TAU
	for y: float in [-0.38, 0.08, 0.48, 1.24]:
		_bole(st, Vector3.UP * y, 0.55, phase)
	for j in 14:
		p.y = 2.85 + j * 2.4
		knots.append(p)
		var t := j / 13.0
		_bole(st, p, 0.015 + 0.5 * pow(1.0 - t, 0.8), phase)
		phase += _rng.randf_range(1.3, 2.8)
		if j >= crown_start:
			sprays.crown(p, (1.0 - t) * 13.0 / (14 - crown_start), phase)
		p += lean + _ray() * (0.09 + t * 0.21)
	for i in 14:
		var j := _rng.randi_range(0, 4)
		var root := knots[j].lerp(knots[j + 1], _rng.randf_range(0.35, 1.0))
		var axis := _ray() * _rng.randf_range(0.95, 3.48)
		axis.y = _rng.randf_range(-0.58, 1.48)
		_limb(st, root, axis, 0.121)
		_limb(st, root + axis * 0.52, (axis + _ray() * 1.57) * 0.41, 0.054)
	st.set_material(bark)
	return sprays.finish(st.commit())

func _bole(st: SurfaceTool, p: Vector3, radius: float, phase: float) -> void:
	const SIDES := 16
	var flare := 1.0 - smoothstep(-0.44, 1.05, p.y)
	for i in SIDES + 1:
		var angle := TAU * i / SIDES
		var n := Vector3.RIGHT.rotated(Vector3.UP, -angle)
		var ridge := sin(angle * 5.0 + phase) * 0.5 + 0.5
		var foot := flare * (0.1 + 1.26 * ridge * ridge)
		st.set_normal((n + Vector3.UP * foot).normalized())
		st.set_uv(Vector2(float(i) / SIDES, p.y))
		st.add_vertex(p + n * radius * (0.92 + 0.12 * ridge + foot))
	_vertices += SIDES + 1
	if _vertices > SIDES + 1:
		_join(st, SIDES + 1, false)

func _limb(st: SurfaceTool, root: Vector3, axis: Vector3, radius: float) -> void:
	var frame := Basis(Quaternion(Vector3.UP, axis.normalized()))
	for j in 3:
		var p := root + axis * (j * 0.5)
		if j == 2:
			p += _ray() * 0.28 + Vector3.UP * _rng.randf_range(-0.2, 0.41)
		for i in 4:
			var n := frame * Vector3.RIGHT.rotated(Vector3.UP, -TAU * i / 4)
			st.set_normal(n)
			st.set_uv(Vector2(i * 0.25, p.y))
			st.add_vertex(p + n * radius * (1.0 - j * 0.46))
		_vertices += 4
		if j > 0:
			_join(st, 4)

func _scree(corner: Vector3, rock: Mesh) -> void:
	var poses: Array[Transform3D] = []
	for i in 64:
		var center := corner + Vector3(_rng.randf() * 32, 0, _rng.randf() * 32)
		if _glade(center) < 2.2 or Trail.clear_land(center) or CLIFF.has_point(Vector2(center.x, center.z)):
			continue
		var edge := _edge(center)
		var width := _rng.randf_range(0.067, 0.39)
		if edge > 1.0:
			width = minf(edge * 0.74, _rng.randf_range(1.5, 6.4))
		for j in 4:
			var size := Vector3(1.0, _rng.randf_range(0.34, 0.74), _rng.randf_range(0.47, 1.09))
			poses.append(_place(center + _ray() * j * minf(width, 0.44), size * width / (j + 1)))
	_batch(rock, poses, 72)

func _rock(stone: Material) -> ArrayMesh:
	var st := _start()
	for j in 3:
		var radius: float = [0.83, 1.0, 0.72][j]
		for i in 8:
			var p := Vector3.RIGHT.rotated(Vector3.UP, -i * PI / 4) * radius * _rng.randf_range(0.74, 1.24)
			p.y = j * 0.59 - 0.48 + _rng.randf_range(-0.21, 0.21)
			st.add_vertex(p)
		_vertices += 8
		if j > 0:
			_join(st, 8)
	st.add_vertex(Vector3.UP * 0.95)
	for i in 8:
		st.add_index(16 + i)
		st.add_index(16 + (i + 1) % 8)
		st.add_index(24)
	st.generate_normals()
	st.set_material(stone)
	return st.commit()

func _meadow(corner: Vector3, tuft: Mesh, fern: Mesh) -> void:
	var sedges: Array[Transform3D] = []
	var ferns: Array[Transform3D] = []
	for i in 1024:
		var p := corner + Vector3(_rng.randf() * TILE, -0.024, _rng.randf() * TILE)
		if _glade(p) < 1.75 or Trail.clear_land(p) or CLIFF.has_point(Vector2(p.x, p.z)):
			continue
		var edge := smoothstep(7.0, 12.0, p.length()) * smoothstep(1.2, 4.1, _glade(p))
		var growth := _land.get_noise_2d(p.x * 2.4, p.z * 2.4) + edge * 0.49
		if growth < _rng.randf() * 0.73 - 0.1:
			continue
		var h := (0.13 + growth * 0.53) * _rng.randf_range(0.57, 1.31) * (0.37 + edge * 0.63)
		if h > 0.32 and _rng.randf() < 0.17:
			ferns.append(_place(p, Vector3.ONE * h * 1.69))
		else:
			sedges.append(_place(p, Vector3(0.52 + h, h, 0.52 + h)))
	_batch(tuft, sedges, 41)
	_batch(fern, ferns, 49)

func _sedges() -> ArrayMesh:
	var st := _start()
	for i in 14:
		var ray := _ray()
		var foot := ray * _rng.randf_range(0.01, 0.19)
		var width := ray.cross(Vector3.UP) * _rng.randf_range(0.006, 0.015)
		var height := _rng.randf_range(0.18, 0.82)
		var knee := foot + ray * 0.035 + Vector3.UP * height * 0.64
		var tip := foot + ray * _rng.randf_range(0.11, 0.34) + Vector3.UP * height
		var shade := _rng.randf()
		for p: Vector3 in [foot - width, foot + width, knee - width * 0.62, knee + width * 0.62, tip]:
			st.set_uv(Vector2(shade, p.y))
			st.add_vertex(p)
		for index: int in [0, 1, 2, 1, 3, 2, 2, 3, 4]:
			st.add_index(i * 5 + index)
	st.set_material(_material(preload("res://primeval_sedge.gdshader")))
	return st.commit()
