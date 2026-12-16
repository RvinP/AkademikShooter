extends "res://replay.gd"

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("%s | %s" % [label, current_scene])

func _enter(code: int) -> bool:
	var before := current_scene
	_press(code)
	for frame in 6:
		await process_frame
		if current_scene and current_scene != before:
			game = current_scene
			await physics_frame
			return true
	_expect(false, "Brak przejścia po " + OS.get_keycode_string(code))
	return false

func _approach() -> void:
	_event(KEY_W, true)
	for tick in 60:
		await physics_frame
		if game.bars:
			break
	_event(KEY_W, false)
	_expect(game.bars > 0, "Pierwszy łom na trasie")
	var nearest
	for tick in 320:
		var distance := INF
		for zombie in game.swarm.zombies:
			var gap: float = zombie.position.distance_to(game.player.position)
			if gap < distance:
				nearest = zombie
				distance = gap
		if distance < 1.55:
			break
		await physics_frame
	await _look(nearest.position + Vector3(0.32, 1.21, 0).rotated(Vector3.UP, nearest.yaw), 0.05)
	_click()
	await _hold(0.15)
	_expect(not nearest.left and nearest.right and nearest.head and not nearest.dead, "Trafienie tylko w lewą rękę")
	print("NIGHT: contact | t=%.2f | hp=%d" % [game.elapsed, game.life])
	_press(KEY_ESCAPE)
	var paused: Vector3 = nearest.position
	var time: float = game.elapsed
	var health: int = game.life
	_click()
	await _hold(0.55)
	_expect(game.state == "pause" and nearest.position == paused and game.elapsed == time and game.life == health, "Pauza zatrzymuje hordę i gracza")
	_press(KEY_ESCAPE)
	await _hold(0.55)
	await _look(nearest.position + Vector3.UP * 1.63, 0.07)
	_click()
	await _hold(0.26)
	_expect(nearest.dead and not nearest.head and game.swarm.living < 240, "Zatrzymanie trafionego zombie")
	for tick in 480:
		if game.life <= 75:
			break
		await physics_frame
	_event(KEY_SHIFT, true)
	await _dash(0, 12)
	health = game.life
	await _dash(0, 10)
	_expect(game.life > health and game.life <= 100, "Apteczka w biegu")
	await _dash(-3, 10)
	_event(KEY_SHIFT, false)
	_expect(game.bars == 2, "Drugi łom w ekwipunku")
	for tick in 1200:
		if game.state != "play":
			break
		await physics_frame
	_expect(game.state == "lost" and game.life == 0, "Horda dopada stojącego studenta")
	print("NIGHT: %s | t=%.2f" % [game.state, game.elapsed])

func _pulse() -> void:
	var before: int = game.charges
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_RIGHT
	button.pressed = true
	root.push_input(button, true)
	await physics_frame
	button.pressed = false
	root.push_input(button, true)
	await physics_frame
	_expect(game.charges < before, "Zużycie ładunku Supernowej")

func _primary(down: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = down
	root.push_input(mouse, true)

func _dash(x: float, z: float, jump := false, equip := 0) -> void:
	if game.state != "play":
		return
	await _look(Vector3(x, game.camera.global_position.y, z), 0.13)
	_event(KEY_W, true)
	var height := 0.0
	var switched := false
	var strafe := 0.0
	for tick in 200:
		var offset: Vector3 = Vector3(x, 0, z) - game.player.position
		if game.state != "play" or Vector2(offset.x, offset.z).length() < 0.82:
			break
		if jump and tick == 6:
			_event(KEY_SPACE, true)
		if jump and tick == 10:
			_event(KEY_SPACE, false)
		if equip == KEY_2:
			if tick == 11:
				_event(KEY_A, true)
			if tick == 17:
				_event(KEY_A, false)
		if equip and not switched and game.unlocked[equip - KEY_1]:
			_press(equip)
			switched = true
		if not game.player.is_on_floor():
			strafe = maxf(strafe, absf(game.player.velocity.x))
		var mouse := InputEventMouseMotion.new()
		mouse.relative.x = angle_difference(atan2(-offset.x, -offset.z), game.player.rotation.y) / 0.0025
		root.push_input(mouse, true)
		await physics_frame
		height = maxf(height, game.player.position.y)
	_event(KEY_W, false)
	if jump:
		_event(KEY_SPACE, false)
		_expect(height > 0.35, "Skok w biegu")
	if equip == KEY_2:
		_event(KEY_A, false)
		_expect(strafe > 0.3 and -game.player.velocity.z > 8.0, "Skręt w powietrzu z zachowaniem pędu")
	if equip:
		_expect(switched and game.slot == equip - KEY_1, "Zmiana sprzętu w biegu: " + OS.get_keycode_string(equip))
	print("NIGHT: %s | t=%.2f | hp=%d | seals=%d | charges=%d | living=%d" % [game.player.position, game.elapsed, game.life, game.seals, game.charges, game.swarm.living])

func _escape() -> void:
	_event(KEY_SHIFT, true)
	await _dash(0, 19)
	_expect(game.bars > 0 and game.charges > 0 and not game.seals, "Wyposażenie po restarcie i blokada bramy")
	_press(KEY_4)
	await physics_frame
	_expect(game.slot == 0, "Brak dostępu do niepodniesionego wyposażenia")
	await _pulse()
	await _dash(0, 10, true, KEY_2)
	var living: int = game.swarm.living
	_click()
	_press(KEY_1)
	await physics_frame
	_expect(game.slot == 0 and game.swarm.living < living - 1, "Zamach mieczem przed zmianą na łom")
	_press(KEY_2)
	await _dash(0, 2, false, KEY_3)
	_click()
	await _dash(-4, -4)
	_expect(game.seals == 1, "Zachodnia pieczęć")
	if game.charges:
		await _pulse()
	await _dash(0, -8, false, KEY_4)
	_primary(true)
	await _dash(0, -11)
	_expect(game.seals == 2, "Północna pieczęć")
	await _dash(4, -4, true)
	_expect(game.seals == 3 and game.state == "play", "Trzy pieczęcie bez powrotu do bramy")
	await _dash(0, 4)
	_primary(false)
	if game.charges:
		await _pulse()
	await _dash(0, 9, false, KEY_1)
	await _dash(0, 25, true)
	_event(KEY_SHIFT, false)
	await _hold(1.65)
	_expect(game.state == "won" and game.life > 0, "Powrót do bramy")

func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await _hold(1.0)
	if not await _enter(KEY_N):
		quit(1)
		return
	_expect(game.swarm.living == 240 and game.state == "play" and not game.bars, "Początek próby bez wyposażenia")
	await _approach()
	await _hold(1.0)
	if not await _enter(KEY_ENTER):
		quit(1)
		return
	_expect(game.state == "play" and game.life == 100 and not game.seals and not game.charges and not game.bars and not game.unlocked.has(true) and game.swarm.living == 240, "Pełny reset rundy")
	await _escape()
	print("NIGHT: %s | seconds=%.2f | failed=%d" % [game.state, game.elapsed, failures])
	if await _enter(KEY_M):
		_press(KEY_ENTER)
		await physics_frame
		_expect(game.state == "play" and game.scene_file_path == "res://main.tscn", "Powrót do kampanii")
	print("NIGHT: failed=%d" % failures)
	quit(int(failures != 0))
