extends RefCounted

const Trail = preload("res://pilgrimage.gd")
const Forest = preload("res://primeval.gd")
const Watcher = preload("res://watcher.gd")
const REACH := 5.0
const STRIDE := 2.5

var hidden_from: Vector3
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

func advance(body: Watcher, delta: float, time: float, center: Vector3, velocity: Vector3, viewer: Vector3, pack: Array[Watcher], space: PhysicsDirectSpaceState3D) -> void:
	if _left <= _speed * delta:
		body.position += _heading * _left
		if _speed > 0:
			delta -= _left / _speed
		var wish := _course(body,center,velocity,time,pack)
		_speed = clampf(wish.length(),7.4,18.0)
		_gaze.from = viewer
		_steer(space,body.position,wish.normalized(),sin(time*2.7 + _phase) > 0)
		if not body.visible:
			body.rotation.y = atan2(_heading.x,_heading.z)
			body.show()
	var distance := minf(_left,_speed * delta)
	body.position += _heading * distance
	_left -= distance
	body.rotation.y = rotate_toward(body.rotation.y,atan2(_heading.x,_heading.z),delta * 13.0)
	body.pose(time,minf(_speed/14.0,1.0),viewer)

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

func _steer(space: PhysicsDirectSpaceState3D, at: Vector3, wish: Vector3, seek_gap: bool) -> void:
	_sweep.transform = Transform3D(Basis.IDENTITY,at + Vector3.UP)
	var best := -INF
	var chosen := -_heading
	_left = STRIDE
	for i in 24:
		var angle := ceili(i * 0.5) * PI / 12.0
		var direction := wish.rotated(Vector3.UP,angle * (_side if i % 2 else -_side))
		var score := direction.dot(wish) + 0.55 * direction.dot(_heading)
		if score + 0.25 <= best:
			continue
		_sweep.motion = direction * REACH
		var clear := space.cast_motion(_sweep)[0] * REACH
		if clear < 0.55:
			continue
		var length := minf(STRIDE,clear - 0.3)
		var end := at + direction * length
		if _reserved(end) or _reserved(at.lerp(end,0.5)):
			continue
		score -= (REACH - clear) * 0.24 + (STRIDE - length)
		if score + 0.25 <= best:
			continue
		_gaze.to = end + Vector3.UP * 1.4
		if space.intersect_ray(_gaze).is_empty() == seek_gap:
			score += 0.25
		if score > best:
			best = score
			chosen = direction
			_left = length
	_heading = chosen
