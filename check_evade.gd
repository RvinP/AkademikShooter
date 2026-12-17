extends "res://horde_replay.gd"

func _ground() -> void:
	var start: Vector3 = game.player.position
	var strafe := InputEventKey.new()
	strafe.physical_keycode = KEY_A
	strafe.keycode = KEY_Q
	strafe.pressed = true
	root.push_input(strafe,true)
	await physics_frame
	_expect(game.evade_wait == 0 and not game.evade_queued, "Fizyczne A na AZERTY nie uruchamia uniku")
	_press(KEY_Q)
	_press(KEY_ESCAPE)
	_press(KEY_Q)
	_press(KEY_ESCAPE)
	await _hold(0.05)
	_expect(game.player.position.distance_to(start) < 0.01, "Pauza kasuje oczekujący unik i nie przyjmuje nowego")
	_press(KEY_Q)
	await _hold(0.05)
	var paused: Vector3 = game.player.position
	_expect(paused.distance_to(start + Vector3.FORWARD) < 0.02, "Pierwszy metr uniku do przodu bez WASD")
	_press(KEY_ESCAPE)
	await _hold(1.6)
	_expect(game.player.position == paused, "Pauza zatrzymuje trwający unik")
	_press(KEY_ESCAPE)
	await _hold(0.1)
	var end: Vector3 = game.player.position
	_expect(end.distance_to(start + Vector3.FORWARD*3) < 0.02 and game.unlocked[game.Props.CLAWS], "Trzy metry w 0,15 s i podniesienie szponów")
	_event(KEY_Q, true)
	await _hold(1.45)
	var echo := InputEventKey.new()
	echo.keycode = KEY_Q
	echo.physical_keycode = KEY_Q
	echo.pressed = true
	echo.echo = true
	root.push_input(echo, true)
	await physics_frame
	_event(KEY_Q, false)
	_expect(game.player.position.distance_to(end) < 0.01, "Wciśnięcie podczas odnowienia, przytrzymanie i powtórzenie nie uruchamiają uniku")
	await _look(game.camera.global_position + Vector3.RIGHT, 0.05)
	_event(KEY_SHIFT, true)
	_event(KEY_W, true)
	_event(KEY_A, true)
	_press(KEY_Q)
	await _hold(0.15)
	_event(KEY_A, false)
	_event(KEY_W, false)
	_event(KEY_SHIFT, false)
	var diagonal := Vector3(1,0,-1).normalized()*3
	_expect(game.player.position.distance_to(end + diagonal) < 0.03, "Po obrocie W+A i sprint dają trzy metry po skosie")

func _wall() -> void:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6,3,1)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0,1.5,22.5)
	game.cave.add_child(wall)
	game.player.position = Vector3(0,0,20.8)
	_event(KEY_S, true)
	_event(KEY_D, true)
	_press(KEY_Q)
	await _hold(0.1)
	_event(KEY_D, false)
	_event(KEY_S, false)
	var pos: Vector3 = game.player.position
	_expect(pos.z > 21.65 and pos.z < 21.73 and pos.x > 1.35, "Unik w tył i w prawo ślizga się wzdłuż przeszkody")
	game.swarm.damage.emit(100)
	_expect(game.state == "lost", "Unik nie chroni przed obrażeniami")

func _air() -> void:
	_event(KEY_SHIFT, true)
	_event(KEY_W, true)
	await _hold(0.1)
	_press(KEY_SPACE)
	await _hold(0.05)
	_event(KEY_W, false)
	var takeoff: Vector3 = game.player.position
	_event(KEY_D, true)
	_press(KEY_Q)
	await physics_frame
	_event(KEY_D, false)
	await _hold(8.0/60)
	var offset: Vector3 = game.player.position - takeoff
	_expect(absf(offset.x-3) < 0.02 and absf(offset.z) < 0.02, "Po restarcie od razu działa unik w bok w locie")
	_expect(offset.y > 0.5 and game.player.velocity.y > 0, "Unik zachowuje wznoszenie w skoku")
	_event(KEY_A, true)
	await _hold(0.05)
	_event(KEY_A, false)
	_event(KEY_SHIFT, false)
	var velocity: Vector3 = game.player.velocity
	_expect(velocity.x < -1 and velocity.z < -10 and Vector2(velocity.x,velocity.z).length() < 13, "Po uniku można skręcać bez utraty pędu ani stałego przyspieszenia")
	await _hold(77.0/60)
	var landed: Vector3 = game.player.position
	_press(KEY_Q)
	await physics_frame
	_expect(game.player.position.distance_to(landed) < 0.01, "Unik niedostępny klatkę przed upływem 1,5 s")
	_press(KEY_Q)
	await physics_frame
	_expect(landed.z - game.player.position.z > 0.3, "Kolejny unik dokładnie po 1,5 s")

func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	if await _siege():
		await _ground()
		_press(KEY_ESCAPE)
		if await _enter(KEY_M) and await _siege():
			await _wall()
			if await _enter(KEY_ENTER):
				await _air()
	print("CHECK_EVADE: failed=%d" % failures)
	quit(int(failures != 0))
