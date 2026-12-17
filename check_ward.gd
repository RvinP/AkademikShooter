extends "res://check_routes.gd"

const Waves = preload("res://waves.gd")

func _run() -> void:
	var first := await _layout(217)
	var other := await _layout(9041)
	_expect(first != other, "Nowa runda zmienia przeszkody i trasy pościgu")
	_expect(first == await _layout(217), "Ten sam układ odtwarza drogi i przeszkody")
	print("CHECK_WARD: failed=", failures)
	quit(int(failures != 0))

func _layout(seed_value: int) -> PackedInt32Array:
	var dorm := Waves.Dorm.new()
	dorm.layout_seed = seed_value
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
	var walkable := routes.distance.count(0)
	routes.chase(Waves.DORM.start)
	var paths := routes.distance.duplicate()
	_expect(paths.size() - paths.count(-1) == walkable, "Brak odciętych pól pościgu: %d" % seed_value)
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
	var blind := 0
	var corner: Vector3
	for side: int in [-1, 1]:
		_lane(dorm, query, Vector3(side * 54, 0, -45), Vector3(side * 54, 0, 72))
		_lane(dorm, query, Vector3(side * 36, 0, -45), Vector3(side * 36, 0, 72))
		_lane(dorm, query, Vector3(side * 15, 0, -34.35), Vector3(side * 54, 0, -34.35))
		var weapon := Vector3(side * 36, 0, 0)
		_lane(dorm, query, weapon, weapon + Vector3.BACK * 12)
		for supply: Vector3 in [weapon, weapon + Vector3.RIGHT * side * 3, weapon + Vector3.BACK * 12]:
			var steps := routes.distance[routes.cell(supply)]
			var via_hall: float = Waves.DORM.start.z + absf(supply.x) + supply.z
			_expect(steps * Routes.CELL <= via_hall + Routes.CELL, "Droga do zapasów nie dłuższa niż przez hol %s" % supply)
			print("CHECK_WARD: ", supply, " | route=", steps * Routes.CELL, " m")
		for x in [4.5, 7.5]:
			for z in [-8, 5, 11]:
				var point := Vector3(x * side, 0, z)
				_expect(paths[routes.cell(point)] >= 0, "Pokoje przy holu %s" % point)
		for x in [9, 27, 45]:
			for z in ([31, 47, 63] if x == 9 else [-40.5, -28.3, -9, 9, 27, 45, 63]):
				var left := Vector3(x * side - 3, 0, z)
				var right := left + Vector3.RIGHT * 6
				for point in [left, right]:
					_expect(paths[routes.cell(point)] >= 0, "Wnętrze sali %s" % point)
				if not routes.clear(left + Vector3.UP * 1.6, right + Vector3.UP * 1.6):
					blind += 1
					corner = left
					query.transform.origin = left + Vector3.UP * 0.91
					query.motion = right - left
					_expect(dorm.get_world_3d().direct_space_state.cast_motion(query)[0] < 1.0, "Osłona zatrzymuje gracza %s" % left)
	_expect(routes.distance[routes.cell(dorm.GATE)] > 0 and routes.distance[routes.cell(dorm.RUNE)] > 0, "Brama i runa dostępne przed wyłomem")
	for window in dorm.windows:
		var landing := Vector3(window.x - signf(window.x) * 1.8, 0, window.z)
		_expect(routes.distance[routes.cell(landing)] > 0, "Droga do gracza po skoku z okna %s" % window)
	_expect(blind >= 12, "Osłonięte wnętrza wymagają zmiany pozycji")
	if blind:
		routes.chase(corner)
		var walk := routes.distance[routes.cell(corner + Vector3.RIGHT * 6)] * Routes.CELL
		_expect(walk > 6, "Horda musi obejść osłonę w sali %s" % corner)
		print("CHECK_WARD: seed=", seed_value, " | blind=", blind, " | detour=", walk, " m")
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
	return paths

func _lane(dorm: Node3D, query: PhysicsShapeQueryParameters3D, start: Vector3, end: Vector3) -> void:
	query.transform.origin = start + Vector3.UP * 0.91
	query.motion = end - start
	var travel := dorm.get_world_3d().direct_space_state.cast_motion(query)
	_expect(travel[0] == 1.0, "Droga gracza %s → %s" % [start, end])
