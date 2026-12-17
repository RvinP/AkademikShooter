extends SceneTree

const Field = preload("res://titan_field.gd")
const Routes = preload("res://swarm_routes.gd")

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _run() -> void:
	var field := Field.new()
	root.add_child(field)
	await physics_frame
	var space := field.get_world_3d().direct_space_state
	var routes := Routes.new(field, Field.BOUNDS)
	routes.chase(Field.START)
	var area := PhysicsShapeQueryParameters3D.new()
	var interior := BoxShape3D.new()
	var roof := Field.CEILING + 1.8
	interior.size = Vector3(107.98, roof - 0.02, 107.98)
	area.shape = interior
	area.transform.origin.y = roof / 2
	_expect(space.intersect_shape(area).is_empty(), "Nad płytą doku można swobodnie latać")
	var points := [Field.START, Vector3(0, 0, 29), Vector3.ZERO]
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var cross := side.cross(Vector3.UP)
		for along: float in [-53.8, 0.0, 53.8]:
			var foot := side * 53.8 + cross * along
			points.append(foot)
			for y: float in [0.1, 12.0, 21.99, 150.0, roof - 0.01]:
				var from := foot + Vector3.UP * y
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + side * 2))
				_expect(not hit.is_empty() and is_equal_approx(hit.position.dot(side), 54.0), "Granica pola przy %s" % from)
				_expect(not routes.clear(from, from + side * 2), "Pościg uwzględnia ogrodzenie przy %s" % from)
	for p: Vector3 in points:
		var top := p + Vector3.UP * roof
		var cap := space.intersect_ray(PhysicsRayQueryParameters3D.create(top + Vector3.DOWN, top + Vector3.UP))
		_expect(not cap.is_empty() and cap.position.is_equal_approx(top), "Górna granica lotu przy %s" % p)
		var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.DOWN))
		_expect(not floor_hit.is_empty() and floor_hit.position.is_equal_approx(p), "Płyta doku na poziomie stóp przy %s" % p)
		_expect(routes.distance[routes.cell(p)] >= 0 and routes.clear(p + Vector3.UP, Field.START + Vector3.UP), "Prosty pościg od %s do startu" % p)
	field.free()
	print("CHECK_TITAN_FIELD: failed=", failures)
	quit(int(failures != 0))
