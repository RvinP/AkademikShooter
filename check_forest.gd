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
	_event(KEY_W,true)
	await _hold(7.5)
	if current_scene != game:
		_event(KEY_W,false)
		_expect(false,"Gra czeka na przekroczenie progu pod skałą")
		return
	var foot: Vector3 = game.player.position
	var gate: AABB = game.forest.Mouth.THRESHOLD
	_expect(foot.distance_to(Vector3(0,0,-43)) < 0.3 and not gate.has_point(foot),"Z kapsuły można przejść prosto pod łuk")
	_press(KEY_ESCAPE)
	await _hold(0.3)
	_expect(game.player.position == foot,"Pauza zatrzymuje marsz przed progiem")
	_press(KEY_ESCAPE)
	game.set_physics_process(false)
	for tick in 15:
		game._move(1.0/60)
		await physics_frame
	_event(KEY_W,false)
	_expect(gate.has_point(game.player.position),"Kolejne kroki w głąb jaskini przekraczają próg")
	_expect(not gate.has_point(Vector3(25,0,-45)) and not gate.has_point(Vector3(0,0,-65)),"Można obejść skały bez zmiany mapy")
	print("CHECK_FOREST: W=7.5s | foot=",foot," | W=7.75s | exit=",game.player.position)
