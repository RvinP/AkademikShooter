extends Node3D

signal damage(amount: int)
signal struck(index: int, part: String, point: Vector3, direction: Vector3, dead: bool)

const Routes = preload("res://swarm_routes.gd")
const Gallery = preload("res://gallery_chase.gd")
const START := Vector3(0, 0, 25)
const SPACING := 0.69
const REACH := 2.45
const HOP := 4.0
const ZONES := ["torso", "left", "right"]
const NOVA_RADIUS := 5.5
const HEAD := Vector3(0, 1.63, 0)
const TORSO := AABB(Vector3(-0.215, 0.61, -0.16), Vector3(0.43, 0.84, 0.32))
const LEFT := AABB(Vector3(0.215, 0.89, -0.11), Vector3(0.21, 0.57, 0.35))
const RIGHT := AABB(Vector3(-0.425, 0.89, -0.11), Vector3(0.21, 0.57, 0.35))
const CHEST := AABB(Vector3(-0.215, 0.75, -0.16), Vector3(0.43, 0.70, 0.32))
const LEG := AABB(Vector3(0, 0, -0.105), Vector3(0.21, 0.76, 0.25))
const HIP := Vector3(0, 0.88, 0)
enum { STRAY, RUNNER, ACID, BRUTE, CONVICT, ASH }
const TYPES := ["Zbłąkany", "Sprinter", "Żrący", "Siłacz", "Skazaniec", "Popielnik"]

class Arrival:
	var at: float
	var window := Vector3.ZERO

class Zombie:
	var arrival: Arrival
	var upper: Gallery
	var position: Vector3
	var yaw: float
	var left := true
	var right := true
	var left_leg := true
	var right_leg := true
	var variant := STRAY
	var width := 1.0
	var power := 4
	var interval := 1.1
	var reach_squared := 1.1
	var head := true
	var head_offset := HEAD
	var wounds := 0
	var dead := false
	var stride: float
	var speed: float
	var flank: float
	var shove := Vector3.ZERO
	var cooldown := 0.0
	var next: int

	func step(side: int, swing: float, lift: float) -> Transform3D:
		var rotation := Basis(Vector3.RIGHT, side * swing * 0.33)
		var offset := HIP - rotation * HIP
		offset.y += 0.071 * maxf(0.0, side * lift) - 0.03 * swing * swing
		return Transform3D(rotation, offset)

class Hit:
	var index: int
	var part: String
	var point: Vector3
	var ray: Vector3
	var fatal := false

var zombies: Array[Zombie] = []
var living := 0
var routes: Routes
var _wings: Array[Gallery] = []
var gallery: Node3D:
	set(dorm):
		gallery = dorm
		_wings.clear()
		if dorm:
			_wings.assign([Gallery.new(dorm, -1), Gallery.new(dorm, 1)])
var _first := PackedInt32Array()
var _starts := PackedInt32Array()
var _rng := RandomNumberGenerator.new()
var _windows: Array[Vector3]
var _next_window := 0
var _clock := 0.0
var _pending := 0
var _classic := false
var _wide := false
var _forms := 1
var deployed: int:
	get: return zombies.size() - _pending

func setup(campus: Node3D) -> void:
	prepare(campus, Routes.CAMPUS)
	_classic = true
	_deploy(240, START)

func prepare(campus: Node3D, bounds: Rect2) -> void:
	_prepare_routes(Routes.new(campus, bounds))
	_wide = bounds.get_area() >= 80.0 * 80.0

func _prepare_routes(shared_routes: Routes) -> void:
	zombies.clear()
	gallery = null
	living = 0
	_next_window = 0
	_clock = 0.0
	_pending = 0
	_classic = false
	_forms = 1
	routes = shared_routes
	_first.resize(routes.points.size())
	_starts.resize(routes.points.size())
	_rng.seed = 1904

func reinforce(count: int, player_position: Vector3, wave_number := 0) -> void:
	_forms = maxi(1, wave_number)
	_deploy(count, player_position)

func _deploy(count: int, player_position: Vector3) -> void:
	routes.chase(player_position)
	var player := Vector3(player_position.x, 0, player_position.z)
	_first.fill(-1)
	for i in deployed:
		var zombie := zombies[i]
		if zombie.arrival:
			continue
		var cell := routes.cell(zombie.position)
		for offset in routes.neighbors:
			_first[cell + offset] = 0
	var remaining := 0
	var distant := 0
	for i in range(0, routes.points.size(), 2 if _classic else 1):
		var p := routes.points[i]
		if routes.distance[i] < 0 or _first[i] >= 0 or p.distance_squared_to(player) < 36.0:
			continue
		if _classic and absf(p.x) < 1.2 and p.z > 15.0:
			continue
		if _wide and routes.distance[i] * Routes.CELL > 22.0:
			_starts[remaining] = _starts[distant]
			_starts[distant] = i
			distant += 1
		else:
			_starts[remaining] = i
		remaining += 1
	assert(remaining >= count - int(_classic), "Za mało miejsc dla hordy")
	var nearby := mini(remaining - distant, roundi(count * 2.0 / 3.0))
	var first := deployed
	for i in range(first, first + count):
		var zombie := Zombie.new()
		zombie.variant = (i - first) % _forms
		if _classic and i == 0:
			zombie.position = Vector3(0, 0, 18)
		else:
			remaining -= 1
			var index := _rng.randi_range(distant if i - first < nearby else 0, remaining)
			zombie.position = routes.points[_starts[index]]
			_starts[index] = _starts[remaining]
		var facing := player - zombie.position
		zombie.yaw = atan2(facing.x, facing.z)
		_recruit(zombie, i)
		zombies.insert(i, zombie)
	living += count

func _recruit(zombie: Zombie, i: int) -> void:
	zombie.stride = _rng.randf_range(0, TAU)
	zombie.speed = _rng.randf_range(1.25, 2.45)
	match zombie.variant:
		RUNNER:
			zombie.speed += 1.4
			zombie.width = 0.86
			zombie.power = 2
		ACID:
			zombie.width = 0.73
			zombie.reach_squared = 1.85 * 1.85
			zombie.interval = 1.65
		BRUTE:
			zombie.width = 1.36
			zombie.speed *= 0.68
			zombie.power = 8
			zombie.interval = 1.6
		CONVICT:
			zombie.interval = 0.52
			zombie.power = 3
		ASH:
			zombie.width = 1.15
			zombie.power = 5
	if i % 3 == 1:
		zombie.flank = 0.58 if i % 2 else -0.58

func stream(windows: Array[Vector3], count: int, pack: int, interval: float) -> void:
	_windows = windows
	var i := deployed
	for n in count:
		var zombie := Zombie.new()
		zombie.variant = n % _forms
		zombie.arrival = Arrival.new()
		zombie.arrival.at = _clock + (n / pack) * interval
		while i < zombies.size() and zombies[i].arrival.at <= zombie.arrival.at:
			i += 1
		zombies.insert(i, zombie)
		i += 1
	_pending += count
	living += count

func _descend(zombie: Zombie, delta: float) -> void:
	var window := zombie.arrival.window
	var t := minf(1.0, _clock - zombie.arrival.at)
	zombie.position = Vector3(window.x - signf(window.x) * 1.8 * t, window.y * (1.0 - t*t), window.z)
	zombie.stride += delta * 4.0
	if t == 1.0:
		zombie.arrival = null

func advance(delta: float, player: Vector3) -> void:
	_clock += delta
	while _pending and zombies[deployed].arrival.at <= _clock:
		var zombie := zombies[deployed]
		_recruit(zombie, deployed)
		zombie.arrival.window = _windows[_next_window]
		zombie.yaw = -signf(zombie.arrival.window.x) * PI / 2
		_next_window = (_next_window + 1) % _windows.size()
		_pending -= 1
	var target := Vector3(player.x, 0, player.z)
	var upstairs: Gallery
	for wing in _wings:
		wing.follow(player)
		if wing.climbing:
			upstairs = wing
	if upstairs:
		routes.chase(upstairs.foot(-1), upstairs.foot(1))
	else:
		routes.chase(player)
	_first.fill(-1)
	for i in deployed:
		var zombie := zombies[i]
		if zombie.arrival:
			_descend(zombie, delta)
			if zombie.arrival:
				continue
		if not zombie.dead:
			var cell := routes.cell(zombie.position)
			zombie.next = _first[cell]
			_first[cell] = i
	for i in deployed:
		var zombie := zombies[i]
		if zombie.dead or zombie.arrival:
			continue
		var p := zombie.position
		if upstairs and not zombie.upper and p.distance_squared_to(upstairs.entrance(p)) < 0.45 * 0.45:
			zombie.upper = upstairs
		var path: Routes = zombie.upper if zombie.upper else routes
		var flat := Vector3(p.x, 0, p.z)
		var direction := flat.direction_to(path.towards(flat, target))
		var gap := flat.distance_squared_to(target)
		if zombie.flank != 0 and gap > 2.25 and gap < 36 and path.open_space(flat):
			direction = (direction + direction.cross(Vector3.UP) * zombie.flank).normalized()
		zombie.yaw = lerp_angle(zombie.yaw, atan2(direction.x, direction.z), minf(1, delta * 10))
		var pace := zombie.speed
		if zombie.variant == ASH and gap < 25.0:
			pace *= 1.85
		var motion := direction * pace * delta
		if zombie.shove != Vector3.ZERO:
			motion = zombie.shove * delta
			zombie.shove = zombie.shove.move_toward(Vector3.ZERO, delta * 16)
		var next := _separate(zombie, p + motion)
		next.y = 0
		var away := next - target
		if away.length_squared() < 0.82 * 0.82 and absf(player.y - p.y) < 1.45:
			next = target + (away.normalized() if away != Vector3.ZERO else Vector3.BACK) * 0.82
		zombie.position = path.slide(flat, next - flat)
		var pressure := next - zombie.position
		if pressure.length_squared() > 0.0001:
			var side := pressure.cross(Vector3.UP).normalized()
			if side.dot(motion) < 0:
				side = -side
			zombie.position = path.slide(zombie.position, side * minf(delta * pace, pressure.length()))
		if zombie.upper:
			zombie.position = zombie.upper.on_ramp(zombie.position)
			if not zombie.upper.climbing and absf(zombie.position.z - 43) >= 28.5:
				zombie.upper = null
		zombie.stride += p.distance_to(zombie.position) * (5.0 if zombie.left_leg and zombie.right_leg else 9.0)
		zombie.cooldown -= delta
		var arms := int(zombie.left) + int(zombie.right)
		var reach := player - zombie.position
		if arms and zombie.cooldown <= 0 and absf(reach.y) < 1.0 and reach.x * reach.x + reach.z * reach.z < zombie.reach_squared:
			if routes.clear(zombie.position + Vector3.UP, player + Vector3.UP):
				zombie.cooldown = zombie.interval
				_bite(arms, zombie.power)

func _bite(arms: int, power := 4) -> void:
	damage.emit(power * arms)

func _separate(zombie: Zombie, next: Vector3) -> Vector3:
	var cell := routes.cell(zombie.position)
	for offset in routes.neighbors:
		var i := _first[cell + offset]
		while i >= 0:
			var other := zombies[i]
			if other != zombie:
				var gap := next - other.position
				if gap.length_squared() < SPACING * SPACING:
					next = other.position + (gap.normalized() if gap != Vector3.ZERO else Vector3.RIGHT) * SPACING
			i = other.next
	return next

func strike(origin: Vector3, direction: Vector3, nova: bool) -> String:
	if nova:
		return _pulse(origin)
	var hit := _aim(origin, direction.normalized(), REACH)
	return _impact(hit) if hit else ""

func spark(origin: Vector3, direction: Vector3) -> String:
	var hit := _aim(origin, direction.normalized(), 54.0)
	return _impact(hit) if hit else ""

func slash(origin: Vector3, direction: Vector3) -> String:
	var ray := direction.normalized()
	var flat := Vector3(ray.x, 0, ray.z)
	var result := ""
	for i in deployed:
		var zombie := zombies[i]
		if zombie.dead or zombie.arrival:
			continue
		var offset := zombie.position - origin
		offset.y = 0
		if offset.length_squared() > 3.2 * 3.2:
			continue
		var side := offset.normalized()
		if side.dot(flat.normalized()) < 0.5:
			continue
		var hit := _trace(i, origin, ray, 2.7)
		if not hit:
			var sweep := side * flat.length() + Vector3.UP * ray.y
			hit = _trace(i, origin, sweep, 2.7)
		if hit:
			result = _impact(hit)
	return result

func stars(origin: Vector3, direction: Vector3) -> String:
	var hit := _aim(origin, direction.normalized(), 24.0)
	if not hit:
		return ""
	var result := hit.part
	var marked: Array[int] = []
	while hit:
		_impact(hit)
		marked.append(hit.index)
		if marked.size() == 3:
			break
		var next: Hit
		var best := HOP
		for i in deployed:
			var zombie := zombies[i]
			if zombie.dead or zombie.arrival or i in marked:
				continue
			var target := zombie.position + (zombie.head_offset if hit.part == "head" else Vector3.UP * 1.2)
			if hit.point.distance_squared_to(target) > (best + 0.5) * (best + 0.5):
				continue
			var candidate := _trace(i, hit.point, hit.point.direction_to(target), best)
			if candidate:
				next = candidate
				best = hit.point.distance_to(next.point)
		hit = next
	return result

func _aim(origin: Vector3, ray: Vector3, reach: float) -> Hit:
	var nearest: Hit
	for i in deployed:
		var zombie := zombies[i]
		if zombie.dead or zombie.arrival:
			continue
		var offset := zombie.position + Vector3.UP - origin
		var along := offset.dot(ray)
		if along < -1.2 or along > reach + 1.2 or offset.cross(ray).length_squared() > 1.44:
			continue
		var hit := _trace(i, origin, ray, reach)
		if hit:
			nearest = hit
			reach = origin.distance_to(hit.point)
	return nearest

func _trace(i: int, origin: Vector3, ray: Vector3, reach: float) -> Hit:
	var zombie := zombies[i]
	var inverse := Basis(Vector3.UP, -zombie.yaw)
	if zombie.width != 1.0:
		inverse = inverse.scaled(Vector3(1.0 / zombie.width, 1, 1.0 / zombie.width))
	var a := inverse * (origin - zombie.position)
	var local_ray := inverse * ray
	var scale := local_ray.length()
	var b := a + local_ray * reach
	var part := ""
	var head := Geometry3D.segment_intersects_sphere(a, b, inverse * zombie.head_offset, 0.175)
	if not head.is_empty():
		reach = a.distance_to(head[0]) / scale
		part = "head"
	for zone: String in ZONES:
		if (zone == "left" and not zombie.left) or (zone == "right" and not zombie.right):
			continue
		var box := TORSO if _classic else CHEST
		if zone != "torso":
			box = LEFT if zone == "left" else RIGHT
		var point = box.intersects_segment(a, b)
		if point != null and a.distance_to(point) < reach * scale:
			reach = a.distance_to(point) / scale
			part = zone
	if not _classic and minf(a.y, b.y) < 0.86:
		var swing := sin(zombie.stride)
		var lift := cos(zombie.stride)
		for side: int in [-1, 1]:
			if not (zombie.left_leg if side == 1 else zombie.right_leg):
				continue
			var leg := zombie.step(side, swing, lift).inverse()
			var start := leg * a
			var end := leg * b
			start.x *= side
			end.x *= side
			var point = LEG.intersects_segment(start, end)
			if point != null and start.distance_to(point) < reach * scale:
				reach = start.distance_to(point) / scale
				part = "left_leg" if side == 1 else "right_leg"
	if part.is_empty() or not routes.clear(origin, origin + ray * reach):
		return null
	var hit := Hit.new()
	hit.index = i
	hit.part = part
	hit.point = origin + ray * reach
	hit.ray = ray
	return hit

func _impact(hit: Hit) -> String:
	var zombie := zombies[hit.index]
	if zombie.dead or (hit.part != "torso" and not zombie.get(hit.part)):
		return ""
	match hit.part:
		"left": zombie.left = false
		"right": zombie.right = false
		"torso":
			var force := 2.0 if zombie.variant == BRUTE else 6.5
			zombie.shove = Vector3(hit.ray.x, 0, hit.ray.z).normalized() * force
		"head": zombie.head = false
		"left_leg", "right_leg":
			zombie.set(hit.part, false)
			zombie.speed *= 0.36
	if hit.fatal or not zombie.head or not (zombie.left_leg or zombie.right_leg):
		zombie.dead = true
		living -= 1
	struck.emit(hit.index, hit.part, hit.point, hit.ray, zombie.dead)
	return hit.part

func _pulse(center: Vector3) -> String:
	var result := ""
	for i in deployed:
		var zombie := zombies[i]
		if zombie.dead or zombie.arrival:
			continue
		var target := zombie.position + Vector3.UP * 0.85
		var distance := Vector2(target.x - center.x, target.z - center.z)
		if distance.length_squared() > NOVA_RADIUS * NOVA_RADIUS:
			continue
		if routes.clear(center, target):
			var hit := Hit.new()
			hit.index = i
			hit.part = "head"
			hit.point = zombie.position + zombie.head_offset
			hit.ray = center.direction_to(target)
			result = _impact(hit)
	return result
