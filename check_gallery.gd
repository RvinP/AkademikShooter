extends "res://check_ascent.gd"

func _run() -> void:
	var dorm := Dorm.new()
	dorm.layout_seed = 217
	root.add_child(dorm)
	root.add_child(swarm)
	swarm.prepare(dorm, Dorm.BOUNDS)
	swarm.gallery = dorm
	swarm.reinforce(1, Vector3.ZERO)
	swarm.damage.connect(func(amount: int): damage += amount)
	await physics_frame
	var routes := swarm.routes
	var zombie := swarm.zombies[0]
	zombie.speed = 3
	for side: int in [-1, 1]:
		for edge: int in [-1, 1]:
			var player := Vector3(side * (36 + edge * 1.48), 0, 43 + edge * 21)
			zombie.position = Vector3(side * 36, 0, player.z)
			_chase(player, 0)
			var low := player + Vector3.BACK * edge * 4
			_expect(routes.distance[routes.cell(low)] < 0, "Brak przejścia pod niskimi stopniami %s" % low)
			_expect(not routes.clear(player + Vector3.UP, player + Vector3.UP * 5), "Schody zatrzymują strzał od dołu %s" % player)
			var gap := player + Vector3.UP * 3.84
			_expect(routes.clear(gap, gap - Vector3.RIGHT * side * edge * 2), "Strzał między słupkami schodów %s" % gap)
	var eye := Vector3(36.65, 6.42, 31)
	var target := Vector3(38.6, 1.3, 31)
	_expect(routes.clear(eye, target), "Strzał z galerii przez prześwit balustrady")
	_expect(not routes.clear(eye + Vector3.BACK * 0.4, target + Vector3.BACK * 0.4), "Słupek balustrady zatrzymuje pocisk")
	_expect(not routes.clear(eye, Vector3(37.8, 2.5, 31)), "Dolna poprzeczka zatrzymuje pocisk")
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.29
	capsule.height = 1.8
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform.origin = Vector3(36, Dorm.HEIGHT + 0.91, 31)
	query.motion = Vector3.RIGHT * 2
	var travel := dorm.get_world_3d().direct_space_state.cast_motion(query)
	_expect(travel[0] < 0.5, "Balustrada chroni gracza przed upadkiem")
	print("CHECK_GALLERY: failed=", failures)
	quit(int(failures != 0))
