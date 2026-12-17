extends Node3D

enum { HEAD, LEFT, RIGHT, CHEST, LEFT_LEG, RIGHT_LEG }
const CAST = [
	{ id = "porter", eyes = Vector4(366, 282, 445, 215), mouth = Vector2(433, 362) },
	{ id = "cleaner", eyes = Vector4(352, 285, 437, 247), mouth = Vector2(404, 363) },
	{ id = "regular", eyes = Vector4(333, 265, 420, 230), mouth = Vector2(391, 359) },
	{ id = "student", eyes = Vector4(346, 319, 448, 290), mouth = Vector2(393, 427) },
]
const Swarm = preload("res://swarm.gd")
const PARTS := {"head": HEAD, "left": LEFT, "right": RIGHT, "left_leg": LEFT_LEG, "right_leg": RIGHT_LEG}
const NECK := Vector3(0, 1.53, 0.09)
const MAX_DROPS := 768
const GRAVITY := 10.8
const GROUND := Plane(Vector3.UP, 0.0)
const Routes = preload("res://swarm_routes.gd")

class Batch extends MultiMesh:
	var count := 0

	func _init(parent: Node3D, geometry: Mesh, surface: Material, capacity: int) -> void:
		transform_format = TRANSFORM_3D
		use_custom_data = true
		mesh = geometry
		instance_count = capacity
		visible_instance_count = 0
		var group := MultiMeshInstance3D.new()
		group.multimesh = self
		group.material_override = surface
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(group)

	func put(frame: Transform3D, appearance: Color) -> void:
		set_instance_transform(count, frame)
		set_instance_custom_data(count, appearance)
		count += 1

	func flush() -> void:
		visible_instance_count = count
		count = 0

class Island:
	var bounds: Rect2
	var grid: Vector2i
	var vertices := PackedInt32Array()
	var errors := PackedFloat32Array()

	func _init(rect: Rect2, resolution: Vector2i) -> void:
		bounds = rect
		grid = resolution
		vertices.resize((grid.x + 1) * (grid.y + 1))
		errors.resize(vertices.size())
		errors.fill(INF)

	func sample(i: int, pixel: Vector2) -> void:
		var p := (pixel - bounds.position) / bounds.size * Vector2(grid)
		var nearest := p.round()
		var slot := int(nearest.y) * (grid.x + 1) + int(nearest.x)
		var error := p.distance_squared_to(nearest)
		if error < errors[slot]:
			vertices[slot] = i
			errors[slot] = error

	func _fingers(positions: PackedVector3Array, normals: PackedVector3Array, uv: PackedVector2Array, indices: PackedInt32Array) -> void:
		var row := (grid.y - 2) * (grid.x + 1)
		var palm := (positions[row] + positions[row + grid.x / 2]) * 0.5
		var side := signf(palm.x)
		for digit in 5:
			var thumb := digit == 4
			var spread := 1.5 - digit
			var knuckle := palm + Vector3(-side * 0.01, 0.014, 0.021 * spread)
			var length := 0.121 - 0.009 * absf(1.0 - digit)
			if thumb:
				knuckle = palm + Vector3(-side * 0.012, 0.02, 0.025)
				length = 0.078
			for t: float in [0.0, 0.48, 0.86, 1.0]:
				var curl := t * t * (0.034 if thumb else 0.022 + digit * 0.005)
				var center := knuckle + Vector3(-side * curl, -length * t, t * (0.053 if thumb else 0.017 + spread * 0.011))
				var radius := (0.014 if thumb else 0.011) * (1.0 - 0.27 * t) * (1.0 - smoothstep(0.86, 1.0, t))
				var ring := positions.size()
				for j in 5:
					var normal := Vector3.RIGHT.rotated(Vector3.UP, j * TAU / 5.0)
					positions.append(center + normal * radius)
					normals.append((normal + Vector3.DOWN * (t * t)).normalized())
					uv.append((bounds.position + Vector2(165.0 + digit * 28.0 + normal.x * 11.0, 849.0 + 92.0 * t)) / 2048.0)
					if t > 0.0:
						var a := ring + j
						var b := ring + (j + 1) % 5
						indices.append_array(PackedInt32Array([a - 5, b - 5, a, a, b - 5, b]))

	func mesh(source: Array, height_scale: float, step: int, arm: bool) -> ArrayMesh:
		var positions := PackedVector3Array()
		var normals := PackedVector3Array()
		var uv := PackedVector2Array()
		var indices := PackedInt32Array()
		var width := 1 + grid.x / step
		for y in range(0, grid.y + 1, step):
			for x in range(0, grid.x + 1, step):
				var slot := y * (grid.x + 1) + x
				assert(is_finite(errors[slot]), "Missing vertex on costume atlas")
				var i := vertices[slot]
				var pos: Vector3 = source[Mesh.ARRAY_VERTEX][i] * height_scale
				if arm:
					pos.z += 0.34 * maxf(0.0, 1.12 - pos.y)
					if step == 1:
						pos.y += 0.036 * smoothstep(grid.y - 3.0, grid.y, y)
				positions.append(pos)
				normals.append(source[Mesh.ARRAY_NORMAL][i])
				uv.append(source[Mesh.ARRAY_TEX_UV][i])
				if x and y:
					var end := positions.size() - 1
					indices.append_array(PackedInt32Array([end - width - 1, end - width, end - 1, end - 1, end - width, end]))
		if arm and step == 1:
			_fingers(positions, normals, uv, indices)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = positions
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_INDEX] = indices
		var geometry := ArrayMesh.new()
		geometry.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return geometry

class Pattern:
	static var mottling: ImageTexture
	var close: Array[ArrayMesh] = []
	var distant: Array[ArrayMesh] = []
	var material := ShaderMaterial.new()

	func _init(model: Dictionary) -> void:
		var scene: PackedScene = load("res://models/%s.glb" % model.id)
		var figure := scene.instantiate()
		var body: MeshInstance3D = figure.find_children("*", "MeshInstance3D")[0]
		material.shader = preload("res://revenant_skin.gdshader")
		if not mottling:
			var noise := FastNoiseLite.new()
			noise.frequency = 0.067
			noise.fractal_octaves = 3
			var image := noise.get_seamless_image(256, 256)
			image.generate_mipmaps()
			mottling = ImageTexture.create_from_image(image)
		material.set_shader_parameter("mottling", mottling)
		material.set_shader_parameter("costume", body.get_active_material(0).albedo_texture)
		material.set_shader_parameter("eyes", model.eyes)
		material.set_shader_parameter("mouth", model.mouth)
		var source := body.mesh.surface_get_arrays(0)
		var height_scale := 1.81 / body.mesh.get_aabb().size.y
		figure.free()
		var islands: Array[Island] = [
			Island.new(Rect2(8.5, 8.5, 783, 464), Vector2i(48, 36)),
			Island.new(Rect2(1563.5, 8.5, 439, 947), Vector2i(18, 24)),
			Island.new(Rect2(1105.5, 8.5, 439, 947), Vector2i(18, 24)),
			Island.new(Rect2(8.5, 492.5, 1079, 1519), Vector2i(24, 24)),
			Island.new(Rect2(1563.5, 977.5, 439, 1019), Vector2i(18, 24)),
			Island.new(Rect2(1105.5, 977.5, 439, 1019), Vector2i(18, 24)),
		]
		var uv: PackedVector2Array = source[Mesh.ARRAY_TEX_UV]
		for i in uv.size():
			var px := uv[i] * 2048.0
			var part: int
			if px.x < 1100:
				if px.y < 480 and px.x > 800:
					continue
				part = HEAD if px.y < 480 else CHEST
			elif px.y < 960:
				part = LEFT if px.x > 1550 else RIGHT
			else:
				part = LEFT_LEG if px.x > 1550 else RIGHT_LEG
			islands[part].sample(i, px)
		for part in islands.size():
			var arm := part == LEFT or part == RIGHT
			var island := islands[part]
			close.append(island.mesh(source, height_scale, 1, arm))
			distant.append(island.mesh(source, height_scale, 4 if part == HEAD else 3, arm))

class Costume:
	static var _patterns := {}
	var close: Array[Batch] = []
	var distant: Array[Batch] = []
	var hem: float
	var torso_length: float
	var head_center: Vector3

	func _init(parent: Node3D, model: Dictionary, capacity: int) -> void:
		if not _patterns.has(model.id):
			_patterns[model.id] = Pattern.new(model)
		var pattern: Pattern = _patterns[model.id]
		hem = pattern.close[CHEST].get_aabb().position.y
		torso_length = pattern.close[CHEST].get_aabb().size.y
		head_center = pattern.close[HEAD].get_aabb().get_center()
		for part in pattern.close.size():
			close.append(Batch.new(parent, pattern.close[part], pattern.material, capacity))
			distant.append(Batch.new(parent, pattern.distant[part], pattern.material, capacity))

class Actor:
	var costume: Costume
	var seed: float
	var height: float
	var recoil := 0.0
	var wound := 0
	var down := 0.0
	var turn := 0.0
	var foot: Vector3
	var joints: Array[Transform3D] = []
	var style: Color

class Remnant:
	var costume: Costume
	var id: int
	var style: Color
	var pivot: Vector3
	var start: Vector3
	var finish: Vector3
	var rotation: Quaternion
	var rest: Quaternion
	var scale: Vector3
	var age := 0.0

class Drop:
	var position: Vector3
	var velocity: Vector3
	var radius: float
	var age: float
	var angle: float
	var flight: float
	var basis: Basis

var _costumes: Array[Costume] = []
var _actors: Array[Actor] = []
var _remnants: Array[Remnant] = []
var _drops: Array[Drop] = []
var _next_drop := 0
var _shadows: Batch
var _spray: Batch
var _pools: Batch
var _caps: Batch
var _rng := RandomNumberGenerator.new()

var _clock := 0.0
var _routes: Routes

func setup(zombies: Array, routes: Routes, reserve := 0) -> void:
	_routes = routes
	var slots := maxi(zombies.size(), reserve)
	var capacity := ceili(float(slots) / CAST.size())
	for model: Dictionary in CAST:
		_costumes.append(Costume.new(self, model, capacity))
	for i in slots:
		var actor := Actor.new()
		actor.joints.resize(RIGHT_LEG + 1)
		actor.costume = _costumes[(i + i / CAST.size()) % CAST.size()]
		actor.seed = fmod(0.36 + i * 0.618034, 1.0)
		actor.height = 0.974 + 0.061 * fmod(0.5 + i * 0.414214, 1.0)
		_actors.append(actor)
	var dark := ShaderMaterial.new()
	dark.shader = preload("res://revenant_shadow.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	_shadows = Batch.new(self, plane, dark, slots)
	var wet := ShaderMaterial.new()
	wet.shader = preload("res://revenant_floor.gdshader")
	wet.set_shader_parameter("mottling", Pattern.mottling)
	_pools = Batch.new(self, plane, wet, MAX_DROPS)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("741319")
	red.roughness = 0.47
	red.metallic_specular = 0.28
	var bead := SphereMesh.new()
	bead.radial_segments = 6
	bead.rings = 3
	_spray = Batch.new(self, bead, red, MAX_DROPS)
	var wound := StandardMaterial3D.new()
	wound.albedo_color = Color("581519")
	wound.roughness = 0.58
	wound.metallic_specular = 0.23
	_caps = Batch.new(self, bead, wound, slots * 2)

func _pivot(point: Vector3, basis: Basis) -> Transform3D:
	return Transform3D(basis, point - basis * point)

func _turn_for_fall(foot: Vector3, yaw: float) -> float:
	var start := foot + Vector3.UP * 0.18
	for angle: float in [0.0, PI / 2, -PI / 2, PI, PI / 4, -PI / 4, 3 * PI / 4, -3 * PI / 4]:
		var end := start + Vector3.FORWARD.rotated(Vector3.UP, yaw + angle) * 1.8
		if _routes.clear(start, end):
			return angle
	return 0.0

func pose(delta: float, zombies: Array, viewer: Vector3) -> void:
	_clock += delta
	for i in zombies.size():
		var z: Swarm.Zombie = zombies[i]
		if z.arrival and z.arrival.window == Vector3.ZERO:
			break
		var actor := _actors[i]
		actor.foot = z.position
		if z.dead:
			if actor.down == 0:
				actor.turn = _turn_for_fall(z.position, z.yaw)
			actor.down += delta
			if actor.down >= 5.0:
				continue
		actor.recoil = maxf(0.0, actor.recoil - delta * 4.0)
		var seed := actor.seed
		var fall := smoothstep(0.0, 0.46 + 0.17 * seed, actor.down)
		var fade := smoothstep(3.6, 5.0, actor.down)
		var swing := sin(z.stride) * (1.0 - fall)
		var lift := cos(z.stride) * (1.0 - fall)
		var yaw := Basis(Vector3.UP, z.yaw + actor.turn * smoothstep(0.0, 0.28, fall))
		var base := Transform3D(yaw, z.position)
		if not z.arrival:
			var shadow := base.translated_local(Vector3(0, 0.009, -fall * 0.80))
			var footprint := Vector3(1.16 * z.width, 1, lerpf(1.24 * z.width, 2.48, fall))
			var feet := Color(0.5 + 0.5 * swing, 0.5 + 0.5 * lift, (float(z.left_leg) + 2.0 * float(z.right_leg)) / 3.0, fall)
			_shadows.put(shadow.scaled_local(footprint * (1.0 - fade)), feet)
		var tilt := Basis(Vector3.RIGHT, -fall * PI * 0.5)
		var size := Vector3(z.width, 1, z.width) * actor.height
		var root := base * Transform3D(tilt.scaled_local(size), Vector3(0, fall * 0.175 * z.width, 0))
		var sway := sin(_clock * (1.7 + seed) + TAU * seed) * (1.0 - fall)
		var bite := (1.0 - smoothstep(0.0, 0.31, z.interval - z.cooldown)) * (1.0 - fall)
		var weight := lift * lift
		var lean := 0.08 + 0.13 * seed + 0.033 * sway + 0.042 * weight + bite * 0.13 - actor.recoil * 0.45
		if z.variant == Swarm.RUNNER or z.variant == Swarm.ASH:
			lean += 0.10
		var limp := (float(z.right_leg) - float(z.left_leg)) * (0.14 + 0.10 * lift) * (1.0 - fall)
		var roll := (0.065 + 0.045 * seed) * lift + 0.07 * (seed - 0.5) + limp
		var slump := Basis.from_euler(Vector3(lean * (1.0 - fall), 0.14 * swing + 0.045 * sway, roll))
		var torso := root * _pivot(Swarm.HIP, slump)
		torso.origin.y += (0.021 * weight - 0.024 * swing * swing + 0.014 * lift) - 0.4 * absf(limp)
		actor.joints[CHEST] = torso
		var cut := int(not z.left) + 2 * int(not z.right)
		var style := Color(seed, fade, (cut + 4 * actor.wound) / 1024.0, (z.variant * 2.0 + float(not z.head)) / 11.0)
		actor.style = style
		var batches := actor.costume.close if viewer.distance_squared_to(z.position) < 81.0 else actor.costume.distant
		batches[CHEST].put(torso, style)
		if z.head:
			var nod := -0.12 + 0.075 * swing - 0.065 * weight + 0.06 * sway + 0.11 * bite
			var neck := Basis.from_euler(Vector3(nod, -0.11 * swing + 0.12 * sway, -0.18 + 0.43 * (seed - 0.5) - 0.12 * lift))
			actor.joints[HEAD] = torso * _pivot(NECK, neck)
			if limp != 0.0:
				z.head_offset = actor.joints[HEAD] * actor.costume.head_center - z.position
			batches[HEAD].put(actor.joints[HEAD], style)
		for side: int in [-1, 1]:
			var leg := LEFT_LEG if side == 1 else RIGHT_LEG
			if (z.left_leg if side == 1 else z.right_leg):
				actor.joints[leg] = root * z.step(side, swing, lift)
				batches[leg].put(actor.joints[leg], style)
			else:
				var stump := torso.translated_local(Vector3(0.09 * side, actor.costume.hem + 0.01, 0))
				_caps.put(stump.scaled_local(Vector3(0.17, 0.16, 0.22) * (1.0 - fade)), Color.WHITE)
			if not (z.left if side == 1 else z.right):
				continue
			var arm := LEFT if side == 1 else RIGHT
			var reach := -0.77 + side * (seed - 0.5) * 1.27 + side * (0.23 * swing - 0.09 * lift) + 0.13 * sway
			if z.variant == Swarm.ACID:
				reach -= 0.42
			elif z.variant == Swarm.RUNNER:
				reach += 0.50 + side * swing * 0.52
			reach = lerpf(reach, -1.32, bite)
			var flare := side * (0.10 + 0.04 * lift + fall * 0.58 + absf(limp))
			var shoulder := Basis.from_euler(Vector3(lerpf(reach, 0.0, fall), side * (0.085 * sway - 0.08), flare))
			actor.joints[arm] = torso * _pivot(Vector3(0.19 * side, 1.43, 0), shoulder)
			batches[arm].put(actor.joints[arm], style)
	_fall(delta, viewer)
	_blood(delta)
	_shadows.flush()
	_caps.flush()
	for costume in _costumes:
		for batch in costume.close:
			batch.flush()
		for batch in costume.distant:
			batch.flush()

func _flight_time(origin: Vector3, velocity: Vector3, plane: Plane) -> float:
	var height := plane.distance_to(origin) / plane.normal.y
	var speed := plane.normal.dot(velocity) / plane.normal.y
	var square := speed * speed + 2.0 * GRAVITY * height
	return (speed + sqrt(square)) / GRAVITY if square >= 0.0 else INF

func _surface(origin: Vector3, velocity := Vector3.ZERO) -> Plane:
	var best := GROUND
	var time := _flight_time(origin, velocity, GROUND)
	var end := origin + velocity * time
	end.y = 0.0
	var path := AABB(origin, Vector3.ZERO).expand(end).grow(0.001)
	for box: AABB in _routes._candidates(origin, end):
		if box.end.y <= 0.0 or not path.intersects(box):
			continue
		var incline: CollisionShape3D = _routes._inclines.get(box)
		var plane := Plane(Vector3.UP, box.end.y)
		if incline:
			plane = incline.global_transform * Plane(Vector3.UP, incline.shape.size.y * 0.5)
		elif box.end.y > origin.y:
			continue
		var t := _flight_time(origin, velocity, plane)
		if t < 0.0 or t >= time:
			continue
		var hit := origin + velocity * t - Vector3.UP * (0.5 * GRAVITY * t * t)
		if incline:
			var local := incline.to_local(hit).abs() * 2.0
			if local.x > incline.shape.size.x or local.z > incline.shape.size.z:
				continue
		elif not box.has_point(Vector3(hit.x, box.position.y, hit.z)):
			continue
		best = plane
		time = t
	return best

func impact(index: int, part: String, point: Vector3, direction: Vector3, dead: bool) -> void:
	var actor := _actors[index]
	actor.recoil = 1.0
	if part == "torso":
		var local := actor.joints[CHEST].affine_inverse() * point
		var u := 0.5 + atan2(local.x, local.z) / TAU
		var v := 1.0 - (local.y - actor.costume.hem) / actor.costume.torso_length
		actor.wound = 1 + clampi(int(u * 16), 0, 15) + 16 * clampi(int(v * 8), 0, 7)
	else:
		var id: int = PARTS[part]
		var joint := actor.joints[id]
		var piece := Remnant.new()
		piece.id = id
		piece.costume = actor.costume
		piece.style = actor.style
		piece.style.b = 1.0
		if id == HEAD:
			piece.style.a += 1.0 / 11.0
		piece.pivot = actor.costume.close[id].mesh.get_aabb().get_center()
		piece.start = joint * piece.pivot
		piece.finish = piece.start + direction * 1.6 + Vector3(_rng.randf_range(-0.9, 0.9), 0, _rng.randf_range(-0.9, 0.9))
		piece.rotation = joint.basis.orthonormalized().get_rotation_quaternion()
		piece.scale = joint.basis.get_scale()
		piece.finish.y = maxf(piece.start.y, actor.foot.y + 1.5)
		if actor.foot.y == 0.0:
			piece.finish = _routes.landing(actor.foot, piece.finish)
		var floor_plane := _surface(piece.finish)
		piece.finish.y -= floor_plane.distance_to(piece.finish) / floor_plane.normal.y
		piece.finish.y += piece.scale.z * (0.12 if id == HEAD else 0.10) / floor_plane.normal.y
		piece.rest = Quaternion(Vector3.UP, floor_plane.normal) * Quaternion.from_euler(Vector3(-PI / 2, _rng.randf_range(-PI, PI), 0))
		_remnants.append(piece)
	point.y = maxf(point.y, 0.0)
	for i in (54 if dead else 36):
		if _next_drop == _drops.size():
			_drops.append(Drop.new())
		var drop := _drops[_next_drop]
		_next_drop = (_next_drop + 1) % MAX_DROPS
		drop.position = point
		drop.age = 0.0
		drop.angle = _rng.randf_range(-PI, PI)
		drop.velocity = Vector3(sin(drop.angle), 0, cos(drop.angle)) * _rng.randf_range(0.2, 2.6)
		drop.velocity += direction * _rng.randf_range(-1.45, 2.7)
		drop.velocity.y += _rng.randf_range(-2.2, 3.0)
		drop.radius = _rng.randf_range(0.009, 0.032) * (2.1 if i < 7 else 1.0)
		if i == 0:
			drop.velocity = Vector3.ZERO
			drop.radius = 0.29 if dead else 0.19
		var surface := _surface(point, drop.velocity)
		drop.basis = Basis(Quaternion(Vector3.UP, surface.normal)) * Basis(Vector3.UP, drop.angle)
		if i == 0:
			drop.position.y -= surface.distance_to(point) / surface.normal.y
			drop.flight = 0.0
		else:
			drop.flight = _flight_time(point, drop.velocity, surface)

func _fall(delta: float, viewer: Vector3) -> void:
	for i in range(_remnants.size() - 1, -1, -1):
		var piece := _remnants[i]
		piece.age += delta
		if piece.age >= 4.5:
			_remnants.remove_at(i)
			continue
		var t := minf(1.0, piece.age / 0.73)
		var center := piece.start.lerp(piece.finish, t)
		center.y += t * (1.0 - t) * 3.5
		var spin := piece.rotation.slerp(piece.rest, t) * Quaternion(Vector3.RIGHT, TAU * t)
		var basis := Basis(spin).scaled_local(piece.scale)
		var batches := piece.costume.close if viewer.distance_squared_to(center) < 81.0 else piece.costume.distant
		piece.style.g = smoothstep(3.3, 4.5, piece.age)
		batches[piece.id].put(Transform3D(basis, center - basis * piece.pivot), piece.style)

func _blood(delta: float) -> void:
	for i in _drops.size():
		var drop := _drops[i]
		if drop.age >= 11.0:
			continue
		if drop.flight > 0.0:
			var step := minf(delta, drop.flight)
			drop.position += drop.velocity * step - Vector3.UP * (0.5 * GRAVITY * step * step)
			drop.velocity.y -= GRAVITY * step
			drop.flight -= step
			if drop.flight > 0.0:
				var size := Vector3(0.55, 0.55, 0.65 + drop.velocity.length() * 0.6) * drop.radius
				var streak := Basis.looking_at(drop.velocity).scaled_local(size)
				_spray.put(Transform3D(streak, drop.position), Color.WHITE)
				continue
		drop.age += delta
		var spread := (0.35 + smoothstep(0.0, 0.42, drop.age)) * (1.0 - smoothstep(9.0, 11.0, drop.age))
		if spread > 0.0:
			var size := Vector3(3.2, 1, 5.0) * drop.radius * spread
			var frame := Transform3D(drop.basis.scaled_local(size), drop.position)
			frame.origin.y += 0.011 + i * 0.000008
			_pools.put(frame, Color(drop.age / 11.0, drop.angle / TAU + 0.5, 0))
	_spray.flush()
	_pools.flush()
