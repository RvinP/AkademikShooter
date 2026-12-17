extends "res://horde_replay.gd"

func _collect_boots() -> void:
	_event(KEY_SHIFT, true)
	_event(KEY_W, true)
	for tick in 180:
		await physics_frame
		if game.giants.boots:
			break
	_event(KEY_W, false)
	_event(KEY_SHIFT, false)
	await physics_frame
	_expect(game.giants.boots, "Podniesienie butów w biegu")

func _titan_run(index: int) -> void:
	await _hold(1.0)
	_press(KEY_1 + index)
	_expect(game.state == "play" and game.slot == index, "Wybór superbroni z klawiatury")
	await _collect_boots()
	var giants = game.giants
	var boss_time := 0.0
	_event(KEY_SPACE, true)
	await _hold(1.6)
	_event(KEY_SPACE, false)
	_expect(game.airborne() and game.player.position.y > 55, "Lot na wysokość rdzeni")
	var strafe := KEY_D
	_event(strafe, true)
	for turn in 900:
		if game.state != "play":
			break
		if giants.remaining == 0:
			await physics_frame
			continue
		if giants.bosses and boss_time == 0:
			boss_time = game.elapsed
			_expect(giants.defeated == 24 and giants.remaining == 2 and giants.hp.size() == 2, "Dwaj władcy po pokonaniu 24 tytanów")
			_event(KEY_SHIFT, true)
			_event(KEY_SPACE, true)
		if giants.bosses and Input.is_key_pressed(KEY_SPACE) and game.player.position.y >= 146:
			_event(KEY_SPACE, false)
			_event(KEY_SHIFT, false)
		if (strafe == KEY_D and game.player.position.x > 36) or (strafe == KEY_A and game.player.position.x < -36):
			_event(strafe, false)
			strafe = KEY_A if strafe == KEY_D else KEY_D
			_event(strafe, true)
		await _look(game.nearest(), 0.07)
		if game.airborne() and game.cooldown == 0:
			_click()
			await physics_frame
	_event(strafe, false)
	_event(KEY_SPACE, false)
	_event(KEY_SHIFT, false)
	_expect(boss_time > 0 and giants.defeated == 26 and giants.remaining == 0 and game.state == "won" and game.life > 0, "Ocalenie stoczni: " + game.Gear.NAMES[index])
	print("TITANS: %s | %s | bosses=%.2f | seconds=%.2f | hp=%d | defeated=%d" % [game.Gear.NAMES[index],game.state,boss_time,game.elapsed,game.life,giants.defeated])

func _ground_shot(label: String) -> void:
	await _look(game.nearest(), 0.07)
	var core: Vector3 = game.camera.to_local(game.nearest())
	var aimed: bool = core.z < 0 and Vector2(core.x,core.y).length() < game.giants.radius
	var health: Array = game.giants.hp.duplicate()
	_click()
	await physics_frame
	_expect(aimed and game.cooldown > 0 and game.giants.hp == health, label)

func _flight() -> void:
	await _look(game.camera.global_position + Vector3.FORWARD, 0.07)
	_event(KEY_SPACE, true)
	await _hold(1.5)
	var position: Vector3 = game.player.position
	_expect(position.y > 50 and game.airborne(), "Trzymanie Spacji wznosi w locie ciągłym")
	_press(KEY_ESCAPE)
	_event(KEY_SPACE, false)
	await _hold(0.5)
	_expect(game.state == "pause" and game.player.position == position, "Pauza w czasie wznoszenia")
	_press(KEY_ESCAPE)
	await _hold(2)
	_expect(game.state == "play" and game.player.position == position, "Puszczenie Spacji na pauzie utrzymuje zawis")
	_event(KEY_D, true)
	await _hold(0.5)
	var normal: float = game.player.position.x - position.x
	_expect(normal > 10 and game.player.position.y == position.y, "Skręt w zawisie bez utraty wysokości")
	_event(KEY_SHIFT, true)
	await _hold(0.5)
	_event(KEY_SHIFT, false)
	_event(KEY_D, false)
	var boosted: float = game.player.position.x - position.x - normal
	_expect(boosted > normal * 1.7, "Dopalacz w poziomie")
	position = game.player.position
	_event(KEY_A, true)
	_press(KEY_Q)
	await _hold(0.15)
	_event(KEY_A, false)
	_expect(game.evade_wait > 0 and position.x - game.player.position.x > 15 and position.y == game.player.position.y, "Unik w locie")
	_event(KEY_SHIFT, true)
	_event(KEY_W, true)
	_event(KEY_SPACE, true)
	await _hold(2.7)
	_event(KEY_W, false)
	_event(KEY_SPACE, false)
	position = game.player.position
	_expect(absf(position.y - game.Field.CEILING) < 0.1 and position.z < -53 and position.z > -54, "Dopalacz nie przebija granicy ani pułapu")
	_event(KEY_CTRL, true)
	await _hold(1.0)
	_event(KEY_CTRL, false)
	_event(KEY_SHIFT, false)
	var hover: float = game.player.position.y
	await _hold(0.5)
	_expect(hover < position.y - 65 and game.player.position.y == hover and game.airborne(), "Ctrl obniża lot i pozwala znów zawisnąć")
	_event(KEY_SHIFT, true)
	_event(KEY_CTRL, true)
	await _hold(2.5)
	_event(KEY_CTRL, false)
	_event(KEY_SHIFT, false)
	_expect(game.player.is_on_floor() and not game.airborne() and game.giants.boots, "Lądowanie w butach")
	_event(KEY_SPACE, true)
	await _hold(0.25)
	_event(KEY_SPACE, false)
	_expect(game.airborne() and game.player.position.y > 8, "Ponowny start po lądowaniu")

func _trial() -> void:
	await _hold(1.0)
	_expect(game.state == "choose" and game.elapsed == 0 and game.giants.grace == 8.0, "Czas nie płynie podczas wyboru broni")
	var center: Vector2 = game.hud.menu.get_child(2).get_global_rect().get_center()
	for down in [true, false]:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.position = center
		button.pressed = down
		root.push_input(button, true)
	if game.state != "play" or game.slot != 2:
		_expect(false, "Wybór Burznika myszą")
		return
	await _ground_shot("Odporność tytanów przed zdobyciem butów")
	_press(KEY_ESCAPE)
	var time: float = game.elapsed
	var cooldown: float = game.cooldown
	await _hold(0.5)
	_expect(game.state == "pause" and game.elapsed == time and game.cooldown == cooldown, "Pauza w stoczni zatrzymuje czas i ładowanie")
	_press(KEY_ESCAPE)
	await _look(game.camera.global_position + Vector3.FORWARD, 0.07)
	await _collect_boots()
	await _ground_shot("Odporność tytanów na strzał z ziemi w butach")
	await _flight()
	await _hold(0.7)
	game._hurt(100)
	_expect(game.state == "lost" and game.life == 0, "Śmierć w stoczni")

func _load_titans() -> void:
	change_scene_to_file("res://titans.tscn")
	await scene_changed
	game = current_scene

func _run() -> void:
	await _load_titans()
	await _trial()
	var restored: bool = game.state == "lost" and await _enter(KEY_ENTER)
	_expect(restored and game.state == "choose" and game.hud.menu.visible and game.life == 100 and not game.giants.boots and game.elapsed == 0, "Enter po porażce przywraca wybór broni")
	for index in 3:
		if index > 0 or not restored:
			await _load_titans()
		await _titan_run(index)
	var finish: float = game.elapsed
	await _hold(10)
	_expect(game.camera.global_position.y > 24 and not game.gear.visible,"Fala unosi gracza nad stocznię")
	await _hold(14.5)
	_expect(game.camera.global_position.y < 24 and game.flood.deep.visible and game.elapsed == finish and game.giants.defeated == 26,"Zanurzenie nie zmienia wyniku bitwy")
	if await _enter(KEY_M):
		_expect(game.state == "title","Z potopu można wrócić do menu")
	print("CHECK_TITANS: failed=%d" % failures)
	quit(int(failures != 0))
