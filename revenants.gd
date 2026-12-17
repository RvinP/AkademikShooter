extends Node3D

enum { HEAD, LEFT, RIGHT, CHEST, LEFT_LEG, RIGHT_LEG }
const Pattern = preload("res://clan_hide.gd")
const CAST := [Pattern.SPEAR,Pattern.HOUND,Pattern.SHAMAN,Pattern.AXE,Pattern.AXE,Pattern.HOUND]
const Swarm = preload("res://swarm.gd")
const PARTS := {"head": HEAD, "left": LEFT, "right": RIGHT, "left_leg": LEFT_LEG, "right_leg": RIGHT_LEG}
const NECK := Vector3(0, 1.53, 0.09)
const MAX_DROPS := 768
const GRAVITY := 10.8
const Routes = preload("res://swarm_routes.gd")

class Batch extends MultiMesh:
	var count := 0

	func _init(parent: Node3D, geometry: Mesh, surface: Material, capacity: int) -> void:
		transform_format = TRANSFORM_3D
		use_custom_data = true
		mesh = geometry
		use_colors = geometry is ArrayMesh
		instance_count = capacity
		if use_colors:
			for i in capacity:
				set_instance_color(i, Color.WHITE)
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

class Costume:
	var close: Array[Batch] = []
	var distant: Array[Batch] = []
	var hem: float
	var torso_length: float
	var head_center: Vector3

	func _init(parent: Node3D, model: int, capacity: int) -> void:
		var pattern: Pattern = Pattern.get_hide(model)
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
	for model in range(Pattern.SHAMAN+1):
		_costumes.append(Costume.new(self, model, slots))
	for i in slots:
		var actor := Actor.new()
		actor.joints.resize(RIGHT_LEG + 1)
		if i < zombies.size():
			actor.costume = _costumes[CAST[zombies[i].variant]]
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
		var actor := _actors[i]
		actor.costume = _costumes[CAST[z.variant]]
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
			var reach := -0.39 + 0.52*side*swing + 0.09*sway
			if CAST[z.variant] == Pattern.HOUND:
				reach = lerpf(reach - 0.43,-1.67,bite)
			elif side < 0:
				if CAST[z.variant] == Pattern.AXE:
					reach = lerpf(-2.11 + 0.19*swing,-0.16,bite)
				else:
					reach = lerpf(0.64 + 0.24*swing,-0.34,bite)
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

func _flight_time(height: float, speed: float) -> float:
	return (speed + sqrt(speed * speed + 2.0 * GRAVITY * height)) / GRAVITY

func _surface(origin: Vector3, velocity := Vector3.ZERO) -> float:
	var best := 0.0
	var time := _flight_time(origin.y, velocity.y)
	var end := origin + velocity * time
	end.y = 0.0
	var path := AABB(origin, Vector3.ZERO).expand(end).grow(0.001)
	for box: AABB in _routes._candidates(origin, end):
		if box.end.y <= best or box.end.y > origin.y or not path.intersects(box):
			continue
		var t := _flight_time(origin.y - box.end.y, velocity.y)
		var hit := origin + velocity * t
		if not box.has_point(Vector3(hit.x, box.position.y, hit.z)):
			continue
		best = box.end.y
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
		piece.finish.y = _surface(piece.finish) + piece.scale.z * (0.12 if id == HEAD else 0.10)
		piece.rest = Quaternion.from_euler(Vector3(-PI / 2, _rng.randf_range(-PI, PI), 0))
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
		drop.basis = Basis(Vector3.UP, drop.angle)
		if i == 0:
			drop.position.y = surface
			drop.flight = 0.0
		else:
			drop.flight = _flight_time(point.y - surface, drop.velocity.y)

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
