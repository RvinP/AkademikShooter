extends Node3D

signal damage(amount: int)
signal attack(cue: String)

const Routes = preload("res://swarm_routes.gd")
const Form = preload("res://outbreak_form.gd")
const WINDUP := 0.62
const CLEAVER_REACH := 2.12
const LIFT := 0.8
const CUT := 0.32
const RECOVER := 0.84
const LASH_RANGE := 3.5
const LASH_TIME := 0.28
const Worm = preload("res://worm.gd")

var title: String
var hint: String
var radius: float
var _wave: int
var _routes: Routes
var _form := Form.new()
var _foot: Vector3
var _time := 0.0
var _cooldown := 0.45
var _charge := 0.0
var _swing := 0.0
var _emerging := false
var _worm: Worm
var _aim: Vector3
var _mouth: Vector3
var _flight := 0.0
var _pool_life := [0.0, 0.0]
var _burn := 0.0
var _sites: Array[Transform3D] = []
var _roots := 0
var _next_spread := 0.0
var _planted := 0.0
var _burst := 0.0
var _exposed := false

func setup(wave: int, spawn: Vector3, routes: Routes, cave: Node3D) -> void:
	_wave = wave
	_routes = routes
	_foot = spawn
	var center := spawn + Vector3.UP * 1.65
	match wave:
		1:
			title = "Rzeźnik z głębin"
			hint = "Unikaj kwasu. Odskocz spod tasaka"
			radius = 0.9
		2:
			title = "Cmentarna Dżdżownica"
			hint = "Wyrwie się spod ziemi. Celuj w głowę"
			radius = 0.82
			center.y = -1.35
			_emerging = true
			_worm = Worm.new(routes, center)
			_worm.attack.connect(attack.emit)
		3:
			title = "Żywa skała"
			hint = "Omijaj macki. Strzelaj w rdzeń"
			radius = 0.83
			center.y = 1.45
			_cooldown = 1.0
			_find_surfaces(cave)
	add_child(_form)
	_form.setup(wave, center)
	_form.pose(0.0, 0.0, false, 0.0)

func target() -> Vector3:
	return Vector3.INF if _form.head.position.y < 0.25 else _form.head.position

func flash() -> void:
	_form.flash()

func advance(delta: float, player: Vector3) -> void:
	_time += delta
	if _worm:
		var harm := 0
		if _emerging:
			_emerge(delta, player)
		else:
			harm = _worm.advance(delta, player, _time)
		var direction := _worm.facing
		if _worm.head.y - _form.head.position.y > delta * 3.5:
			direction = (direction + Vector3.UP * 2.5).normalized()
		_form.head.position = _worm.head
		var up := Vector3.RIGHT if absf(direction.y) > 0.99 else Vector3.UP
		var facing := Basis.looking_at(direction, up, true)
		_form.head.basis = _form.head.basis.slerp(facing, minf(1, delta * 11.0))
		_form.coil(_worm.spine, _worm.barbs, _time)
		_form.pose(delta, _time, true, 0.72 if _emerging else _worm.charge)
		if not _emerging:
			hint = _worm.hint
		if harm:
			damage.emit(harm)
		return
	_cooldown -= delta
	var ground := Vector3(player.x, 0, player.z)
	var distance := _foot.distance_to(ground)
	var clear := distance <= 13.0 and _routes.clear(target(), player + Vector3.UP)
	var locked := _charge > 0 or _swing > 0 or _burst > 0
	var moving := not locked and (not clear or distance > 1.55)
	var direction := ground - _foot
	if moving:
		_routes.chase(player)
		var step := _routes.towards(_foot, ground) - _foot
		var speed := 11.6 if distance > 12.0 else 6.8
		if _wave == 1:
			speed = 5.2 if distance > 12.0 else 2.86
		_foot = _routes.slide(_foot, step.limit_length(speed * delta))
		if not clear:
			direction = step
	if not locked and direction.length_squared() > 0.0001:
		_form.head.rotation.y = atan2(direction.x, direction.z)
	_form.head.position.x = _foot.x
	_form.head.position.z = _foot.z
	match _wave:
		1: _butcher(delta, player, clear, distance)
		3: _infect(delta, player)
	_form.pose(delta, _time, moving, _charge)
	if not _exposed and _swing > LIFT and _swing <= LIFT + CUT:
		var blade := _form.butcher.blade
		_contact(player, target(), blade.to_global(Form.Butcher.HEEL), blade.to_global(Form.Butcher.TIP), 22)

func _contact(player: Vector3, source: Vector3, a: Vector3, b: Vector3, harm: int) -> void:
	var pair := Geometry3D.get_closest_points_between_segments(a, b, player + Vector3.UP * 0.28, player + Vector3.UP * 1.53)
	if pair[0].distance_squared_to(pair[1]) <= 0.16 and _routes.clear(source, pair[1]) and _routes.clear(pair[0], pair[1]):
		_exposed = true
		damage.emit(harm)

func _chop(delta: float) -> void:
	if _swing <= LIFT and _swing + delta > LIFT:
		attack.emit("heavy")
	_swing += delta
	var reset := 1.0 - smoothstep(LIFT + CUT + 0.11, LIFT + CUT + RECOVER, _swing)
	_form.butcher.lift = smoothstep(0.0, LIFT - 0.1, _swing) * reset
	_form.butcher.cut = smoothstep(LIFT, LIFT + CUT, _swing) * reset
	if reset <= 0:
		_swing = 0.0
		_cooldown = 0.31

func _butcher(delta: float, player: Vector3, clear: bool, distance: float) -> void:
	_burn -= delta
	for i in _form.pools.size():
		var pool := _form.pools[i]
		if not pool.visible:
			continue
		_pool_life[i] -= delta
		if _pool_life[i] <= 0:
			pool.hide()
			continue
		var size := minf(1, _pool_life[i] * 2.5)
		pool.scale = Vector3.ONE * size
		pool.rotation.y = _time * 0.35
		if _burn <= 0 and player.y < 0.32 and pool.position.distance_to(player) < 1.32 * size and _routes.clear(pool.position, player + Vector3.UP * 0.14):
			damage.emit(6)
			_burn = 0.8
	if _form.spit.visible:
		_fly(delta, player)
	elif _swing > 0:
		_chop(delta)
	elif _cooldown <= 0 and (_charge > 0 or clear):
		if _charge == 0 and distance <= CLEAVER_REACH:
			_exposed = false
			_chop(delta)
			return
		if _charge == 0:
			_aim = Vector3(player.x, 0.035, player.z)
		_charge += delta / WINDUP
		if _charge >= 1:
			_charge = 0.0
			_cooldown = 2.2
			_mouth = _form.butcher.mouth()
			if not _routes.clear(target(), _mouth):
				return
			_flight = 0.0
			_form.spit.position = _mouth
			_form.spit.show()
			attack.emit("spit")

func _fly(delta: float, player: Vector3) -> void:
	var spit := _form.spit
	_flight = minf(1.0, _flight + delta / maxf(0.42, _mouth.distance_to(_aim) / 9.5))
	var next := _mouth.lerp(_aim, _flight) + Vector3.UP * (2.1 * _flight * (1.0 - _flight))
	if not _routes.clear(spit.position, next):
		spit.hide()
		return
	var point := Geometry3D.get_closest_point_to_segment(player + Vector3.UP * 0.8, spit.position, next)
	var body := Vector3(player.x, clampf(point.y, player.y + 0.27, player.y + 1.54), player.z)
	var hit := body.distance_squared_to(point) < 0.25 and _routes.clear(point, body)
	if _flight == 1 or hit:
		spit.hide()
		if hit:
			damage.emit(13)
			_burn = 0.8
		var ground := Vector3(next.x, 0.035, next.z)
		if _routes.clear(next, ground):
			var i := 0 if _pool_life[0] < _pool_life[1] else 1
			_pool_life[i] = 3.4
			_form.pools[i].position = ground
			_form.pools[i].scale = Vector3.ONE
			_form.pools[i].show()
		return
	spit.look_at(next, Vector3.RIGHT if is_equal_approx(_mouth.x, _aim.x) else Vector3.UP, true)
	spit.position = next

func _emerge(delta: float, player: Vector3) -> void:
	var point := _worm.head
	var offset := Vector3(player.x - point.x, 0, player.z - point.z)
	if offset.length_squared() > 0.0001:
		_worm.facing = offset.normalized()
	if _time > 0.42 and offset.length_squared() > 4.0:
		point = _routes.slide(point, _worm.facing * (4.5 * delta))
	point.y = lerpf(-1.35, 2.45, smoothstep(0.0, 0.52, _time)) - 1.45 * smoothstep(0.56, 1.0, _time)
	_worm.follow(point)
	_emerging = _time < 1.0

func _find_surfaces(cave: Node3D) -> void:
	for collision: CollisionShape3D in cave.find_children("*", "CollisionShape3D", true, false):
		var box: BoxShape3D = collision.shape
		var bounds := collision.global_transform * AABB(-box.size * 0.5, box.size)
		if bounds.position.y > 0.05 or bounds.end.y < 2.6:
			continue
		for normal: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]:
			var face := Basis.looking_at(normal, Vector3.UP, true)
			var width := absf(bounds.size.dot(face.x))
			if width < 1.45:
				continue
			var count := maxi(1, floori(width / 2.2))
			var center := bounds.get_center() + normal * (absf(bounds.size.dot(normal)) * 0.5 + 0.04)
			center.y = 1.32
			for i in count:
				var p := center + face.x * (width * ((i + 0.5) / count - 0.5))
				_sites.append(Transform3D(face, p))

func _spread(player: Vector3) -> void:
	var best := 14.0 * 14.0
	var chosen := -1
	var torso := player + Vector3.UP
	for i in _sites.size():
		var site := _sites[i]
		var offset := torso - site.origin
		var score := offset.length_squared()
		if score < best and offset.dot(site.basis.z) > 0 and _routes.clear(torso, site.origin):
			best = score
			chosen = i
	if chosen >= 0:
		var root := _form.growths[_roots]
		root.transform = _sites[chosen]
		root.show()
		_planted = _time
		_sites.remove_at(chosen)
		_roots += 1

func _can_lash(point: Vector3) -> bool:
	for i in _roots + 1:
		var source := target() if i == 0 else _form.growths[i - 1].position
		if source.distance_squared_to(point) <= LASH_RANGE * LASH_RANGE and _routes.clear(source, point):
			return true
	return false

func _infect(delta: float, player: Vector3) -> void:
	if _burst <= 0 and _charge <= 0:
		_form.head.position.y = 1.4 + sin(_time * 2.9) * 0.17
	if _time >= _next_spread and _roots < _form.growths.size() and _burst <= 0 and _cooldown >= 0.8:
		_next_spread = _time + 1.23
		_spread(player)
	if _burst > 0:
		_burst += delta
		if _burst >= 0.68:
			_burst = 0.0
	elif _cooldown <= 0 and (_charge > 0 or _can_lash(player + Vector3.UP)):
		if _charge == 0:
			_aim = player + Vector3.UP
		_charge += delta / 0.84
		if _charge >= 1.0:
			_charge = 0.0
			_cooldown = 2.1
			_burst = delta
			_exposed = false
			attack.emit("snare")
	for i in _roots + 1:
		var source := target()
		if i > 0:
			var root := _form.growths[i - 1]
			var size := 1.0 if i < _roots else maxf(0.01, smoothstep(0.0, 0.87, _time - _planted))
			var pulse := sin(_time * 5.8 - i * 1.7)
			var breadth := 1.0 + _charge * 0.12 + pulse * 0.044
			var depth := 1.0 + 0.18 * pulse + 0.45 * _charge
			root.scale = Vector3(breadth, breadth, depth * size) * size
			if size < 1.0:
				continue
			source = root.position
		_lash(i, source, player)

func _lash(i: int, source: Vector3, player: Vector3) -> void:
	var lash := _form.lashes[i]
	if _charge <= 0 and _burst <= 0:
		lash.hide()
		return
	var distance := source.distance_to(_aim)
	if distance < 0.001 or distance > LASH_RANGE + 1.5 or not _routes.clear(source, _aim):
		lash.hide()
		return
	var axis := (_aim - source) / distance
	var reach := clampf(distance, 0.64, LASH_RANGE)
	var length := minf(reach, 0.67 + 0.52 * sin(PI * _charge))
	if _burst > 0:
		var stroke := smoothstep(0.0, LASH_TIME, _burst) - smoothstep(0.36, 0.68, _burst)
		length = lerpf(minf(0.67, reach), reach, stroke)
	var previous := _form.lash(i, source, axis, length, _time * 6.3 + i)
	if not _exposed and _burst > 0 and _burst < 0.36:
		_contact(player, source, previous, source + axis * length, 14)
