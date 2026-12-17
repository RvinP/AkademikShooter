extends RefCounted

signal attack(cue: String)

const Routes = preload("res://swarm_routes.gd")
const LENGTH := 22
const WINDUP := 0.87
const STRIKE := 0.29
const RECOVER := 1.12
const OPENINGS := [Vector3(38, 0, 31), Vector3(33.9, 0, 43.5), Vector3(38, 0, 54)]

var head: Vector3
var facing := Vector3.BACK
var spine := PackedVector3Array()
var charge := 0.0
var barbs := 0.0
var hint := "Odetnie odwrót. Omijaj rozżarzone kolce"
var _routes: Routes
var _trail := PackedVector3Array()
var _last := 0
var _previous := Vector3.INF
var _velocity := Vector3.ZERO
var _side := 1.0
var _station := Vector3.INF
var _flank := Vector3.INF
var _predicted := Vector3.INF
var _plan_in := 0.0
var _circling := 0.0
var _anchor: Vector3
var _peak: Vector3
var _bite: Vector3
var _elapsed := -1.0
var _hit := false

func _init(routes: Routes, start: Vector3) -> void:
	_routes = routes
	_trail.resize(96)
	_trail.fill(start)
	spine.resize(LENGTH)
	_side = -signf(start.x)
	follow(start)

static func girth(i: int) -> float:
	return 1.0 - 0.78 * pow(float(i) / (LENGTH - 1), 3)

func follow(point: Vector3) -> void:
	head = point
	if _elapsed < 0 and head.distance_squared_to(_trail[_last]) >= 0.0225:
		_last = (_last + 1) % _trail.size()
		_trail[_last] = head
	var p := head
	var j := 0
	if _elapsed >= 0:
		j = -2 if _elapsed >= WINDUP and _elapsed < WINDUP + STRIKE + 0.62 * RECOVER else -1
	for i in LENGTH:
		var size := girth(i)
		var gap := 0.5 * size
		while j < _trail.size():
			var next := _trail[_last - j] if j >= 0 else (_peak if j == -2 else _anchor)
			var length := p.distance_to(next)
			if length > gap:
				p = p.move_toward(next, gap)
				break
			gap -= length
			p = next
			j += 1
		if j == _trail.size():
			spine[i] = spine[i - 1] if i > 0 else head
			continue
		var center := p
		if j >= 0:
			center.y = maxf(0.54 * size, center.y - minf(i * 0.095, 0.54 + 0.56 * (1.0 - size)))
		spine[i] = center

func _walkable(a: Vector3, b: Vector3) -> bool:
	return _routes.clear(a, b) and _routes.clear(a - Vector3.UP * 0.82, b - Vector3.UP * 0.82)

func _opening(player: Vector3) -> Vector3:
	var chosen := Vector3.INF
	for point: Vector3 in OPENINGS:
		point.x *= signf(player.x)
		var base := point + Vector3.UP
		var top := point + Vector3.UP * 6.46
		if base.distance_squared_to(player) < chosen.distance_squared_to(player) and _walkable(head, base) and _routes.clear(base, top) and _routes.clear(top, player + Vector3.UP * 1.36):
			chosen = base
	return chosen

func _plan(player: Vector3, center: Vector3) -> void:
	_station = Vector3.INF
	_flank = Vector3.INF
	_predicted = center
	_plan_in = 0.24
	if player.y > 3.5:
		_station = _opening(player)
		return
	var intercept := _routes.landing(center, center + (_velocity * 0.56).limit_length(2.6))
	var retreat := head.direction_to(intercept)
	var lateral := retreat.cross(Vector3.UP) * _side
	var lead := _velocity.limit_length(6.0) / 6.0
	var best := -INF
	for i in 16:
		var direction := Vector3.BACK.rotated(Vector3.UP, i * TAU / 16)
		var exit := _routes.landing(intercept, intercept + direction * 5.2)
		var room := intercept.distance_to(exit)
		if room < 2.0:
			continue
		var post := intercept + direction * minf(3.9, room - 0.43)
		var score := direction.dot(lead) * 4.0 + direction.dot(lateral) * 1.45 + direction.dot(retreat) * 0.8
		var across := direction.cross(Vector3.UP) * 2.45
		if not _routes.clear(post, post + across) and not _routes.clear(post, post - across):
			score += 1.65
		if score <= best or not _routes.clear(post, center) or _routes.distance[_routes.cell(post)] < 0:
			continue
		var via := Vector3.INF
		var nearest := Geometry3D.get_closest_point_to_segment(intercept, head, post)
		if nearest.distance_squared_to(intercept) < 6.25 and head.distance_to(intercept) > 2.5:
			via = intercept + lateral * 3.45
			if not _walkable(head, via) or not _walkable(via, post):
				continue
		elif not _walkable(head, post):
			continue
		best = score
		_station = post
		_flank = via

func _stalk(delta: float, player: Vector3, center: Vector3, time: float) -> void:
	var distance := head.distance_to(center)
	_plan_in -= delta
	if distance < 6.0:
		_circling += delta
	else:
		_circling = 0.0
	if _plan_in <= 0 and (not _station.is_finite() or _predicted.distance_squared_to(center) > 6.25):
		if distance < 18.0 or _walkable(head, center):
			_plan(player, center)
		else:
			_plan_in = 0.36
			_station = Vector3.INF
			_flank = Vector3.INF
	var high := player.y > 3.5
	var ready := head.distance_squared_to(_station) < (0.004 if high else 0.16)
	ready = ready or (not high and _circling > 1.25 and distance < 5.35)
	if ready:
		var peak := Vector3(head.x, 6.46 if high else 1.56, head.z)
		var aim := player + Vector3.UP * (1.36 if high else 0.95)
		if _routes.clear(head, peak) and _routes.clear(peak, aim):
			_anchor = head
			_peak = peak
			var lead := aim + (_velocity * 0.34).limit_length(2.1)
			if _routes.clear(peak, lead):
				aim = lead
			_bite = aim.move_toward(peak, 0.83)
			_facing_to(aim - peak)
			_elapsed = 0.0
			_hit = false
			hint = "W bok! Przeskocz rozżarzone kolce"
			return
		_station = Vector3.INF
	var goal := _station
	if _flank.is_finite():
		if head.distance_squared_to(_flank) < 0.22:
			_flank = Vector3.INF
		else:
			goal = _flank
	if not goal.is_finite():
		_routes.chase_ground(player)
		goal = _routes.towards(head - Vector3.UP, center - Vector3.UP) + Vector3.UP
	var step := goal - head
	var speed := 11.6 if distance > 7.0 else 9.0
	if step.length_squared() > 1.0 and _routes.open_space(head):
		step += step.cross(Vector3.UP) * (0.25 * sin(time * 5.1))
	step = step.limit_length(delta * speed)
	var next := _routes.slide(head, step)
	if next.distance_squared_to(head) < step.length_squared() * 0.1 or not _routes.clear(head, next):
		_station = Vector3.INF
		_flank = Vector3.INF
		_plan_in = 0.33
		return
	_facing_to(next - head)
	head = next

func _facing_to(direction: Vector3) -> void:
	if direction.length_squared() > 0.0001:
		facing = direction.normalized()

func _ambush(delta: float) -> void:
	var previous := _elapsed
	_elapsed += delta
	var rush := _elapsed - WINDUP
	if rush < 0.0:
		charge = smoothstep(0.0, WINDUP, _elapsed)
		barbs = charge
		head = _anchor.lerp(_peak, smoothstep(0.0, 0.66, _elapsed))
	elif rush < STRIKE:
		if previous < WINDUP:
			attack.emit("stomp")
		barbs = 1.0
		charge = 1.0 - smoothstep(0.16, STRIKE, rush)
		head = _peak.lerp(_bite, smoothstep(0.0, STRIKE, rush))
	else:
		charge = 0.0
		var rest := (rush - STRIKE) / RECOVER
		barbs = 1.0 - smoothstep(0.79, 1.0, rest)
		head = _bite.lerp(_peak, smoothstep(0.13, 0.62, rest))
		if rest > 0.62:
			head = _peak.lerp(_anchor, smoothstep(0.62, 1.0, rest))
		if rest >= 1.0:
			_elapsed = -1.0
			_station = Vector3.INF
			_flank = Vector3.INF
			_side *= -1.0
			_circling = 0.0
			hint = "Celuj w głowę. Zajdzie cię z drugiej strony"

func advance(delta: float, player: Vector3, time: float) -> int:
	var center := Vector3(player.x, 1, player.z)
	if _previous.is_finite():
		_velocity = _velocity.lerp(((center - _previous) / delta).limit_length(10.2), minf(1, delta * 8.0))
	_previous = center
	if _elapsed < 0:
		_stalk(delta, player, center, time)
	else:
		_ambush(delta)
	follow(head)
	if _hit or _elapsed < WINDUP:
		return 0
	var torso := player + Vector3.UP * 0.95
	if _elapsed <= WINDUP + STRIKE + 0.07 and (head + facing * 0.78).distance_squared_to(torso) < 1.36 and _routes.clear(head, torso):
		_hit = true
		return 16
	if barbs > 0.7:
		var shins := player + Vector3.UP * 0.42
		for i in LENGTH:
			var reach := 0.34 + 0.79 * girth(i)
			if spine[i].distance_squared_to(shins) < reach * reach and _routes.clear(spine[i], shins):
				_hit = true
				return 10
	return 0
