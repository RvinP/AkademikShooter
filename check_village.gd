extends SceneTree

const Village = preload("res://dark_village.gd")
const Waves = preload("res://waves.gd")
const Routes = preload("res://swarm_routes.gd")

var _failed := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failed += 1
		push_error(message)

func _run() -> void:
	var village := Village.new()
	root.add_child(village)
	await physics_frame
	var space := village.get_world_3d().direct_space_state
	var routes := Routes.new(village, Village.BOUNDS)
	var start := Vector3(0, 0, 36)
	var gate := Vector3(0, 0, -12)
	routes.chase(start)
	var body := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.29
	shape.height = 1.8
	body.shape = shape
	for group in Waves.VILLAGE.drops.values():
		for drop: Vector3 in group:
			body.transform.origin = drop + Vector3.UP * 0.91
			_expect(space.intersect_shape(body, 1).is_empty() and routes.distance[routes.cell(drop)] >= 0, "Zablokowany przedmiot: %s" % drop)
	for path in [[start, gate], [Vector3(-19, 0, 29), Vector3(19, 0, 29)], [Vector3(19, 0, 30), Vector3(19, 0, 12)], [Vector3(19, 0, 30), Vector3(0, 0, 30)], [Vector3(27, 0, 32), Vector3(27, 0, 9)]]:
		for i in 2:
			var a: Vector3 = path[i]
			var b: Vector3 = path[1 - i]
			body.transform.origin = a + Vector3.UP * 0.91
			body.motion = b - a
			_expect(space.cast_motion(body)[0] == 1.0 and routes.clear(a + Vector3.UP, b + Vector3.UP), "Zablokowane przejście: %s → %s" % [a, b])
			var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP, a + Vector3.DOWN))
			_expect(not floor_hit.is_empty() and is_zero_approx(floor_hit.position.y), "Brak gruntu: %s" % a)
	for axis: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var edge := Vector3(0, 1, 12) + axis * 36
		var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(edge - axis, edge + axis * 2))
		_expect(not wall.is_empty() and wall.position.is_equal_approx(edge), "Nieszczelna granica: %s" % edge)
	print("CHECK_VILLAGE: failed=%d" % _failed)
	quit(int(_failed != 0))
