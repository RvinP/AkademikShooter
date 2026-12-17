extends RefCounted

var hit: Callable
var point: Vector3
var _origin: Vector3
var _forward: Vector3
var _width: float
var _nearest: float
var _space: PhysicsDirectSpaceState3D
var _ray := PhysicsRayQueryParameters3D.new()

func _init(camera: Camera3D, reach: float, width: float) -> void:
	_origin = camera.global_position
	_forward = -camera.global_basis.z
	_width = width
	_nearest = reach
	point = _origin + _forward*reach
	_space = camera.get_world_3d().direct_space_state
	_ray.from = _origin
	_ray.collision_mask = 1
	_ray.hit_from_inside = true

func offer(center: Vector3, radius: float, strike: Callable) -> void:
	var offset := center - _origin
	var along := offset.dot(_forward)
	if along <= 0 or along - radius > _nearest:
		return
	var lateral := (offset - _forward*along).length_squared()
	if lateral > (radius+_width)*(radius+_width):
		return
	var direction := _forward
	var distance: float
	if _width > 0:
		distance = offset.length() - radius
		direction = offset.normalized()
	else:
		distance = along - sqrt(maxf(0,radius*radius-lateral))
	if distance > _nearest:
		return
	var surface := _origin + direction*maxf(0.01,distance)
	_ray.to = surface
	while true:
		var obstruction := _space.intersect_ray(_ray)
		if obstruction.is_empty():
			break
		if not obstruction.collider.is_in_group(&"giant_footprint"):
			return
		var ignored := _ray.exclude
		ignored.append(obstruction.rid)
		_ray.exclude = ignored
	point = surface
	_nearest = maxf(distance,0)
	hit = strike
