extends "res://check_routes.gd"

const Waves = preload("res://waves.gd")

func _run() -> void:
	var dorm := Waves.Dorm.new()
	root.add_child(dorm)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Waves.DORM.start + Vector3.UP * 1.62
	await physics_frame
	dorm.advance(1.0 / 60)
	camera.rotate_y(PI / 2)
	camera.rotate_object_local(Vector3.RIGHT, 0.21)
	var beams := camera.find_children("*", "SpotLight3D", true, false)
	_expect(beams.size() == 1 and beams[0].global_basis.z.is_equal_approx(camera.global_basis.z), "Latarka śledzi obrót i pochylenie wzroku")
	var routes := Routes.new(dorm, Waves.DORM.bounds)
	routes.chase(Waves.DORM.start)
	for drops in Waves.DORM.drops.values():
		for drop in drops:
			_expect(routes.distance[routes.cell(drop)] >= 0, "Dojście do przedmiotu %s" % drop)
	var shape := CapsuleShape3D.new()
	shape.radius = 0.29
	shape.height = 1.8
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	_lane(dorm, query, Waves.DORM.start, Waves.DORM.gate)
	_lane(dorm, query, Vector3(-39, 0, 0), Vector3(39, 0, 0))
	for side: int in [-1, 1]:
		_lane(dorm, query, Vector3(side * 54, 0, -45), Vector3(side * 54, 0, 72))
		_lane(dorm, query, Vector3(side * 15, 0, -34.35), Vector3(side * 54, 0, -34.35))
		var weapon := Vector3(side * 36, 0, 0)
		_lane(dorm, query, weapon, weapon + Vector3.BACK * 12)
		for supply: Vector3 in [weapon, weapon + Vector3.RIGHT * side * 3, weapon + Vector3.BACK * 12]:
			var steps := routes.distance[routes.cell(supply)]
			var offset: Vector3 = (Waves.DORM.start - supply).abs()
			_expect(absf(steps * Routes.CELL - (offset.x + offset.z)) < Routes.CELL, "Bezpośrednie dojście do zapasów %s" % supply)
			print("CHECK_WARD: ", supply, " | route=", steps * Routes.CELL, " m")
		for x in [24, 30, 42, 48]:
			for z in [-40.5, -28.3, -9, 9, 27, 45, 63]:
				var point := Vector3(x * side, 0, z)
				_expect(routes.distance[routes.cell(point)] >= 0, "Wnętrze sali %s" % point)
	_expect(routes.distance[routes.cell(dorm.GATE)] > 0 and routes.distance[routes.cell(dorm.RUNE)] > 0, "Brama i runa dostępne przed wyłomem")
	for window in dorm.windows:
		var landing := Vector3(window.x - signf(window.x) * 1.8, 0, window.z)
		_expect(routes.distance[routes.cell(landing)] > 0, "Droga do gracza po skoku z okna %s" % window)
	for panel in dorm.panels.duplicate():
		var inside := Vector3(panel.position.x, 1, -19)
		var outside := Vector3(panel.position.x, 1, -25)
		_expect(not routes.clear(inside, outside), "Nienaruszona ściana zatrzymuje pocisk")
		var collision: CollisionShape3D = panel.get_child(0)
		var size: Vector3 = collision.shape.size
		routes.open_panel(collision.global_transform * AABB(-size / 2, size), Waves.DORM.start)
		dorm.break_panel(panel)
		await physics_frame
		_expect(routes.clear(inside, outside), "Okno strzału po wyłomie")
		_lane(dorm, query, inside - Vector3.UP, outside - Vector3.UP)
	camera.free()
	dorm.free()
	print("CHECK_WARD: failed=", failures)
	quit(int(failures != 0))

func _lane(dorm: Node3D, query: PhysicsShapeQueryParameters3D, start: Vector3, end: Vector3) -> void:
	query.transform.origin = start + Vector3.UP * 0.91
	query.motion = end - start
	var travel := dorm.get_world_3d().direct_space_state.cast_motion(query)
	_expect(travel[0] == 1.0, "Droga gracza %s → %s" % [start, end])
