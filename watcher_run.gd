extends RefCounted

const Trail = preload("res://pilgrimage.gd")
const Forest = preload("res://primeval.gd")
const Watcher = preload("res://watcher.gd")
const REACH := 5.0
const STRIDE := 2.5

var hidden_from: Vector3
var health := 52
var _recover := 0.0
var _side: float
var _phase: float
var _heading := Vector3.ZERO
var _left := 0.0
var _speed := 0.0
var _sweep := PhysicsShapeQueryParameters3D.new()
var _gaze := PhysicsRayQueryParameters3D.new()

func _init(index: int) -> void:
	_side = 1.0 if index % 2 else -1.0
	_phase = index * 2.4
	var shape := SphereShape3D.new()
	shape.radius = 0.52
	_sweep.shape = shape
	_sweep.collision_mask = 1
	_gaze.collision_mask = 1

func conceal(body: Watcher, trees: PackedVector4Array, center: Vector3, forward: Vector3, pack: Array[Watcher], space: PhysicsDirectSpaceState3D) -> bool:
	var aim := center + forward.rotated(Vector3.UP,_side * (0.46 + _phase * 0.13)) * 17.0
	var best := INF
	var origin := Vector3.ZERO
	_sweep.motion = Vector3.ZERO
	for tree in trees:
		var trunk := Vector3(tree.x,0,tree.z)
		var rank := trunk.distance_squared_to(aim)
		if rank >= best or trunk.distance_squared_to(center) < 100:
			continue
		var spot := trunk + center.direction_to(trunk) * (1.21 * tree.w + 0.65)
		if absf(spot.x) > Trail.BORDER-1 or spot.z < Trail.NORTH+1 or spot.z > Trail.SOUTH-1 or _reserved(spot):
			continue
		var occupied := false
		for other in pack:
			if other != body and other.position.distance_squared_to(spot) < 9:
				occupied = true
				break
		if occupied:
			continue
		_sweep.transform = Transform3D(Basis.IDENTITY,spot + Vector3.UP)
		if not space.intersect_shape(_sweep,1).is_empty():
			continue
		origin = spot
		best = rank
	if best == INF:
		return false
	body.position = origin
	hidden_from = center
	_heading = Vector3.ZERO
	_left = 0.0
	return true

func alert() -> void:
	_left = 0
	_heading = Vector3.ZERO

func _in_reach(body: Watcher, center: Vector3, game, space: PhysicsDirectSpaceState3D) -> bool:
	_gaze.from = body.position + Vector3.UP*1.3
	_gaze.to = game.player.position + Vector3.UP
	return _gaze.from.distance_squared_to(_gaze.to) <= 2.45*2.45 and body.basis.z.dot(center-body.position) > 0 and space.intersect_ray(_gaze).is_empty()

func _attack(body: Watcher, delta: float, center: Vector3, game, space: PhysicsDirectSpaceState3D) -> bool:
	if body.strike > 0:
		var before: float = body.strike
		body.strike += delta
		if before < 0.6 and body.strike >= 0.6 and _in_reach(body,center,game,space):
			game._hurt(14)
		if body.strike >= 1:
			body.strike = 0
			_recover = 0.8 + 0.35*cos(_phase)
		return true
	_recover = maxf(0,_recover-delta)
	if _recover > 0 or body.throw_phase >= 0 or body.position.distance_squared_to(center) > 2.15*2.15:
		return false
	var aim := center - body.position
	body.rotation.y = atan2(aim.x,aim.z)
	if not _in_reach(body,center,game,space):
		return false
	body.strike = delta
	_left = 0
	game.sound.watcher(body.position+Vector3.UP,true)
	return true

func advance(body: Watcher, delta: float, time: float, center: Vector3, velocity: Vector3, game, space: PhysicsDirectSpaceState3D) -> void:
	var viewer: Vector3 = game.camera.global_position
	if game.hunting and _attack(body,delta,center,game,space):
		body.pose(time,0,viewer)
		return
	if _left <= _speed * delta:
		body.position += _heading * _left
		if _speed > 0:
			delta -= _left / _speed
		var wish: Vector3
		if game.hunting:
			wish = _pursue(body,center,velocity,time,game.watchers)
			_speed = clampf(wish.length(),3.4,11.0 - 3.2*smoothstep(15,27,time))
		else:
			wish = _course(body,center,velocity,time,game.watchers)
			_speed = clampf(wish.length(),7.4,18.0)
		_gaze.from = viewer
		_steer(space,body.position,wish.normalized(),sin(time*2.7 + _phase) > 0,game.hunting)
		if game.hunting:
			_left = minf(_left,maxf(0.58,body.position.distance_to(center)-1.5))
		if not body.visible:
			body.rotation.y = atan2(_heading.x,_heading.z)
			body.show()
	var distance := minf(_left,_speed * delta)
	body.position += _heading * distance
	_left -= distance
	body.rotation.y = rotate_toward(body.rotation.y,atan2(_heading.x,_heading.z),delta * 13.0)
	body.pose(time,minf(_speed/14.0,1.0),viewer)

func _pursue(body: Watcher, center: Vector3, velocity: Vector3, time: float, pack: Array[Watcher]) -> Vector3:
	var gap := body.position.distance_to(center)
	var lead := smoothstep(2.2,12,gap)
	var toward := body.position.direction_to(center + velocity*lead*0.55)
	var flank := toward.cross(Vector3.UP)*_side
	var wish := toward*(10.3 + sin(time+_phase)) + flank*lead*(3.8+2.6*sin(_phase))
	if _recover > 0 and gap < 3.8:
		wish = flank*3.5 + toward*(gap-2.7)*3.0
	for other in pack:
		if other == body or not other.visible or other.fallen > 0:
			continue
		var apart := body.position-other.position
		if apart.length_squared() < 1.8*1.8:
			wish += apart.normalized()*(1.8-apart.length())*6.0
	return wish

func _course(body: Watcher, center: Vector3, velocity: Vector3, time: float, pack: Array[Watcher]) -> Vector3:
	var at := body.position
	var focus := center
	for town: Vector3 in Trail.TOWNS:
		if absf(center.x-town.x) < 46 and absf(center.z-town.z) < 88:
			var flank := 48.0 if at.x > town.x else -48.0
			focus.x = lerpf(center.x,town.x + flank,1.0 - smoothstep(41,88,absf(center.z-town.z)))
	var offset := at - focus
	var radial := offset.normalized()
	var radius := 17.5 + 3.5 * sin(_phase) + 3.0 * sin(time * 0.81 + _phase)
	var wish := velocity + radial.cross(Vector3.UP) * _side * (8.5 + 1.5 * cos(time + _phase))
	wish += radial * clampf((radius - offset.length()) * 1.6,-21,21)
	var passing := center + velocity * 0.35
	var gap := at.distance_to(passing)
	if gap < 11:
		wish += passing.direction_to(at) * (11.0-gap) * 5.0
	for other in pack:
		if other == body:
			continue
		var apart := at - other.position
		if apart.length_squared() < 12.25:
			wish += apart.normalized() * (3.5-apart.length()) * 3.0
	return wish

func _reserved(point: Vector3) -> bool:
	return Trail.clear_land(point) or Forest.CLIFF.has_point(Vector2(point.x,point.z))

func _steer(space: PhysicsDirectSpaceState3D, at: Vector3, wish: Vector3, seek_gap: bool, hunting: bool) -> void:
	_sweep.transform = Transform3D(Basis.IDENTITY,at + Vector3.UP)
	var best := -INF
	var chosen := _heading
	_left = 0
	var reach := 2.8 if hunting else REACH
	for i in 24:
		var angle := ceili(i * 0.5) * PI / 12.0
		var direction := wish.rotated(Vector3.UP,angle * (_side if i % 2 else -_side))
		var score := direction.dot(wish) + (0.25 if hunting else 0.55) * direction.dot(_heading)
		if score + 0.25 <= best:
			continue
		_sweep.motion = direction * reach
		var clear := space.cast_motion(_sweep)[0] * reach
		if clear < 0.55:
			continue
		var length := minf(STRIDE,clear - 0.3)
		var end := at + direction * length
		if not hunting and (_reserved(end) or _reserved(at.lerp(end,0.5))):
			continue
		score -= (reach - clear) * 0.24 + (STRIDE - length)
		if not hunting and score + 0.25 > best:
			_gaze.to = end + Vector3.UP * 1.4
			if space.intersect_ray(_gaze).is_empty() == seek_gap:
				score += 0.25
		if score > best:
			best = score
			chosen = direction
			_left = length
	_heading = chosen
