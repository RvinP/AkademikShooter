extends "res://horde_replay.gd"

func _hidden(where: Vector3) -> bool:
	var gaze := PhysicsRayQueryParameters3D.create(game.camera.global_position,where+Vector3.UP*1.6,1)
	return not game.get_world_3d().direct_space_state.intersect_ray(gaze).is_empty()

func _run() -> void:
	for site: Vector3 in [Vector3.ZERO,Vector3(-76,0,-76),Vector3(76,0,76)]:
		change_scene_to_file("res://prologue.tscn")
		await scene_changed
		game = current_scene
		game.immortal = true
		_press(KEY_SPACE)
		await _hold(0.2)
		_event(KEY_W,true)
		await _hold(0.65)
		_event(KEY_W,false)
		game.player.position = site
		game.player.velocity = Vector3.ZERO
		while game.outside < game.SILENCE:
			await physics_frame
		_expect(game.watchers.size() == 7,"Siedem postaci w lesie przy %s" % site)
		var origins := PackedVector3Array()
		for hunter in game.watchers:
			origins.append(hunter.position)
			_expect(_hidden(hunter.position),"Pień zasłania postać, zanim się wychyli")
		var running := 0
		var seen := 0
		for sample in 8:
			await _hold(0.9)
			for i in game.watchers.size():
				var hunter = game.watchers[i]
				if hunter.visible and not _hidden(hunter.position):
					seen += 1
				if sample >= 3 and origins[i].distance_to(hunter.position) > 0.9:
					running += 1
				origins[i] = hunter.position
		_expect(seen > 0 and running >= 28,"Widać łowców w ciągłym biegu między drzewami: %d / %d" % [seen,running])
		var stone = game.echoes.stone
		_expect(stone.landed == 1 and (stone.target-site).dot(-game.player.basis.z) > 4,"Ostrzeżenie ląduje przed graczem")
		_expect(game.life == 100,"Ochrona działa od wyjścia z kapsuły")
	await _encounters()
	_press(KEY_E)
	await physics_frame
	_expect(current_scene == game,"Po spotkaniu E nie przenosi do jaskini")
	await _approach()
	print("CHECK_FOREST: failed=",failures)
	quit(int(failures != 0))

func _encounters() -> void:
	var echo = game.echoes
	game.player.position = Vector3(0,0,-103)
	await _hold(10.3)
	_expect(echo.sky.visible,"Po przerwie nad drzewami widać olbrzyma")
	var height: float = echo.sky.position.y
	_press(KEY_ESCAPE)
	await _hold(0.5)
	_expect(echo.sky.position.y == height,"Pauza zatrzymuje nalot")
	_press(KEY_ESCAPE)
	await _hold(6.6)
	_expect(echo.sky.position.y < height-50 and game.life == 100,"Nieśmiertelność chroni przy nurkowaniu")
	await _hold(4.0)
	_expect(not echo.sky.visible and game.life == 100,"Istota odlatuje po nalocie")
	for site in game.Trail.TOWNS.size():
		game.player.position = game.Trail.TOWNS[site]+Vector3.BACK*16
		await _hold(1.2)
		_expect(echo.camps.visible and echo.kind == echo.CAMP and echo.index == site,"Aktywna osada %d" % site)
		var before: Vector3 = echo.camps.tribe[3].position
		_press(KEY_E)
		await _hold(2.8)
		_expect(echo.camps.called >= 0 and before.distance_to(echo.camps.tribe[3].position)>0.3,"Interwencja w polowanie, walkę lub ratunek")
		if site == 0:
			_expect(echo.camps.mammoth.position.z < -8,"Mamut wyrwał się z okrążenia")
	for i in 2:
		var center: Vector3 = game.Trail.LAKES[i]
		game.player.position = Vector3(game.Trail.road(center.z),0,center.z)
		await _hold(1.5)
		var gap: float = game.choir.position.distance_to(game.player.position)
		_expect(echo.kind == echo.LAKE,"Brzeg ma własną akcję")
		_press(KEY_E)
		await _hold(1.2)
		_expect(echo.flock.visible if i == 0 else game.choir.position.distance_to(game.player.position)<gap*0.52,"Płoszenie lub wezwanie chóru")
		await _hold(3.1)
	for i in echo.GIANTS.size():
		var point: Vector3 = echo.GIANTS[i]
		game.player.position = point+Vector3.BACK*26
		await _hold(0.42)
		_expect(echo.kind == echo.GIANT and echo.index == i,"Budzenie olbrzyma %d" % i)
		var chest: Node3D = game.elders._elders[i].chest if i < 6 else echo.gods._gods[i-6].chest
		var angle := chest.rotation.x
		_press(KEY_E)
		await _hold(1.03)
		_expect(chest.rotation.x > angle+0.12,"Olbrzym pochyla się wskutek zawołania")
		await _hold(3)
	game.player.position = game.Trail.Mouth.EXIT+Vector3.BACK*36
	await _hold(0.5)
	_press(KEY_E)
	await _hold(0.6)
	_expect(echo.flock.visible and game.life == 100,"Jaskinia odpowiada rojem, nie przenosi gracza")

func _approach() -> void:
	change_scene_to_file("res://prologue.tscn")
	await scene_changed
	game = current_scene
	game.immortal = true
	await _hold(game.OPEN+0.2)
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
		_expect(solid,"W obozie stoją szałasy: %s" % center)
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
