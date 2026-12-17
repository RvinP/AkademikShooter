extends "res://horde_replay.gd"

func _hidden(where: Vector3) -> bool:
	var gaze := PhysicsRayQueryParameters3D.create(game.camera.global_position,where+Vector3.UP*1.6,1)
	return not game.get_world_3d().direct_space_state.intersect_ray(gaze).is_empty()

func _run() -> void:
	for site: Vector3 in [Vector3.ZERO,Vector3(-76,0,-76),Vector3(76,0,76)]:
		change_scene_to_file("res://prologue.tscn")
		await scene_changed
		game = current_scene
		await _hold(5.2)
		_event(KEY_W,true)
		await _hold(0.65)
		_event(KEY_W,false)
		game.player.position = site
		game.player.velocity = Vector3.ZERO
		await _hold(19.65)
		_expect(game.watchers.size() == 7,"Siedem postaci w lesie przy %s" % site)
		var origins := PackedVector3Array()
		for hunter in game.watchers:
			origins.append(hunter.position)
			_expect(_hidden(hunter.position),"Pień zasłania postać, zanim się wychyli")
		await _hold(5.0)
		for i in game.watchers.size():
			var watcher = game.watchers[i]
			var motion: Vector3 = watcher.position-origins[i]
			var side: Vector3 = origins[i] - game.player.position
			_expect(watcher.visible and not _hidden(watcher.position),"Po wychyleniu można zobaczyć twarz")
			_expect(motion.length() > 0.4 and motion.length() < 1.7 and absf(motion.dot(side.normalized())) < 0.06,"Łowca wychodzi o krok w bok, nie rusza na gracza")
			origins[i] = watcher.position
		game.player.position = Vector3(0,0,3)
		await _hold(2.0)
		for i in game.watchers.size():
			_expect(origins[i].is_equal_approx(game.watchers[i].position),"Obserwator zostaje przy drzewie")
		_expect(game.life == 100,"Nikt nie atakuje")
	_press(KEY_E)
	await physics_frame
	_expect(current_scene == game,"Po spotkaniu E nie przenosi do jaskini")
	await _approach()
	print("CHECK_FOREST: failed=",failures)
	quit(int(failures != 0))

func _approach() -> void:
	change_scene_to_file("res://prologue.tscn")
	await scene_changed
	game = current_scene
	await _hold(5.2)
	var start: Vector3 = game.player.position
	var mouth: Vector3 = game.forest.Mouth.EXIT
	var gate: AABB = game.forest.Mouth.THRESHOLD
	var dawn: float = game.forest._env.ambient_light_energy
	var original := _hidden(Vector3(-3.1,0,-5))
	_event(KEY_SHIFT,true)
	_event(KEY_W,true)
	await _hold(21.3)
	_event(KEY_W,false)
	_event(KEY_SHIFT,false)
	_expect(current_scene == game and game.player.position.z < -208 and game.watchers.size() == 7,"Nawet sprintem najpierw spotykasz obserwatorów, nie jaskinię")
	_expect(start.distance_to(mouth)>2400 and game.Trail.NORTH < mouth.z and game.Trail.NORTH > mouth.z-20, "Jaskinia leży dopiero na końcu mapy")
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	for center: Vector3 in game.Trail.TOWNS:
		var solid := false
		for dz in range(-28,29,4):
			var origin := center + Vector3(0,1.2,dz)
			var wall := PhysicsRayQueryParameters3D.create(origin,origin+Vector3.RIGHT*40,1)
			if not space.intersect_ray(wall).is_empty():
				solid = true
				break
		_expect(solid,"We wsi stoi zabudowa: %s" % center)
	for center: Vector3 in game.Trail.LAKES:
		var bank := Vector3(game.Trail.road(center.z),0.38,center.z)
		var cast := PhysicsRayQueryParameters3D.create(bank,center+Vector3.UP*0.38,1)
		_expect(not space.intersect_ray(cast).is_empty(),"Nie można chodzić po głębokiej wodzie: %s" % center)
	for index in range(3,6):
		var base: Vector3 = game.Elders.POSITIONS[index]
		var approach := base.z+53
		game.player.position = Vector3(game.Trail.road(approach),0,approach)
		await _hold(1.5)
		_expect(not _hidden(base+Vector3.UP*30),"Widać olbrzyma ze szlaku w %s" % base)
		_expect(game.forest._env.ambient_light_energy < dawn, "Las jest coraz ciemniejszy")
		dawn = game.forest._env.ambient_light_energy
	game.player.position = start
	await _hold(1.5)
	_expect(original and _hidden(Vector3(-3.1,0,-5)),"Po powrocie te same drzewa mają kolizje")
	game.player.position = mouth + Vector3.BACK
	await _hold(1.5)
	var foot: Vector3 = game.player.position
	_expect(not gate.has_point(foot),"Przed progiem nadal jesteś w lesie")
	_press(KEY_ESCAPE)
	_event(KEY_W,true)
	await _hold(0.3)
	_expect(game.player.position == foot,"Pauza zatrzymuje marsz przed progiem")
	_press(KEY_ESCAPE)
	game.set_physics_process(false)
	for tick in 15:
		game._move(1.0/60)
		await physics_frame
	_event(KEY_W,false)
	_expect(gate.has_point(game.player.position),"Kolejne kroki w głąb jaskini przekraczają próg")
	_expect(not gate.has_point(mouth+Vector3.RIGHT*25) and not gate.has_point(mouth+Vector3.FORWARD*12),"Można obejść skały bez zmiany mapy")
