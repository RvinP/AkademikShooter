extends SceneTree

var game
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("%s: %s, %s, %s" % [label,game.player.position,game.hint,game.state])

func _event(code: int, down: bool) -> void:
	var input := InputEventKey.new()
	input.keycode = code
	input.physical_keycode = code
	input.pressed = down
	Input.parse_input_event(input)
	Input.flush_buffered_events()

func _press(code: int) -> void:
	_event(code, true)
	_event(code, false)

func _click() -> void:
	for down in [true, false]:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = down
		Input.parse_input_event(button)
		Input.flush_buffered_events()

func _hold(seconds: float) -> void:
	for n in roundi(60 * seconds):
		await physics_frame

func _look(at: Vector3, seconds: float) -> void:
	var line: Vector3 = at - game.camera.global_position
	var yaw: float = game.player.rotation.y
	var tilt: float = game.pitch
	var steps := roundi(60 * seconds)
	for n in steps:
		var f := smoothstep(0.0, 1.0, (n + 1.0) / steps)
		var h := lerp_angle(yaw, atan2(-line.x, -line.z), f)
		var v := lerpf(tilt, asin(line.normalized().y), f)
		var mouse := InputEventMouseMotion.new()
		mouse.relative = Vector2(angle_difference(h,game.player.rotation.y), game.pitch - v) / 0.0025
		root.push_input(mouse, true)
		await physics_frame

func _go(x: float, z: float, run := false) -> void:
	var destination := Vector3(x, 1.62, z)
	await _look(destination, 0.52)
	_event(KEY_SHIFT, run)
	_event(KEY_W, true)
	for n in 180:
		var pos: Vector3 = game.player.position
		if Vector2(pos.x - x, pos.z - z).length() < 0.09:
			break
		await physics_frame
	_event(KEY_W, false)
	_event(KEY_SHIFT, false)
	await _hold(0.1)
	_expect(game.player.position.distance_to(Vector3(x,0,z)) < 0.22, "Trasa do " + str(destination))

func _campus() -> void:
	var arena = game.finals
	_expect(game.slot == 2 and game.life == 100 and arena.gate != null, "Punkt kontrolny z Supernową")
	await _go(0, 12, true)
	await _go(0, 8.5, true)
	await _look(Vector3(0,1.65,7), 0.24)
	_press(KEY_E)
	await _hold(0.35)
	_expect(not arena.gate, "Otwarcie gmachu")
	await _go(0, -5, true)
	_press(KEY_1)
	for index in 9:
		var panel = arena.court.panels[index]
		if index % 3 == 0:
			await _look(panel.global_position + Vector3.UP * 3.6, 0.38)
			await _hold(0.25)
		await _look(panel.global_position, 0.28)
		_click()
		await _hold(0.22)
		_expect(not is_instance_valid(panel), "Rozbicie pola %d" % index)
		if index == 5:
			_press(KEY_R)
			await _hold(0.65)
		if index < 8:
			_expect(not arena.rector, "Rektor przed upadkiem galerii")
	_press(KEY_R)
	await _look(Vector3(0, 3, -13), 0.65)
	await _hold(1.7)
	_expect(arena.fallen == 3 and arena.rector != null, "Pojawienie się Rektora")
	for gallery in arena.court.galleries:
		_expect(is_equal_approx(gallery.position.y, 0.38), "Krużganek na posadzce")
	if not arena.rector:
		return
	for index in 6:
		await _look(arena.boss_body.global_position, 0.21)
		_click()
		await _hold(0.25)
		_expect(arena.health == 5 - index, "Trafienie Rektora %d" % index)
	await _hold(2.4)

func _turntable() -> void:
	_event(KEY_D, true)
	await _hold(1.0)
	_expect(absf(angle_difference(PI, game.model.turn)) < 0.08, "Tył nieruchomej postaci")
	await _hold(1.0)
	_event(KEY_D, false)
	_expect(absf(angle_difference(0, game.model.turn)) < 0.08, "Pełny obrót klawiszem D")
	_event(KEY_A, true)
	await _hold(0.5)
	_event(KEY_A, false)
	_expect(absf(angle_difference(-PI/2, game.model.turn)) < 0.08, "Obrót w lewo")
	for n in 30:
		var mouse := InputEventMouseMotion.new()
		mouse.button_mask = MOUSE_BUTTON_MASK_LEFT
		mouse.relative.x = (PI/2) / 0.01 / 30
		root.push_input(mouse, true)
		await physics_frame
	_expect(absf(angle_difference(0, game.model.turn)) < 0.08 and not game.moving, "Obrót myszą bez wznawiania ruchu")

func _exam(title: String, x: float, z: float) -> void:
	await _go(0, z, true)
	await _go(x, z, true)
	await _look(Vector3(signf(x)*6.7, 1.4, z), 0.18)
	_press(KEY_E)
	await physics_frame
	_expect(game.exam and game.exam.get_meta("title") == title, "Start egzaminu " + title)
	await _look(game.dean.position + Vector3.UP * 1.3, 0.3)
	_click()
	await _hold(0.85)
	await _look(game.dean.position + Vector3.UP * 1.3, 0.2)
	_click()
	await _hold(0.1)
	_press(KEY_R)
	await physics_frame
	for frame in 120:
		if game.reload_left <= 0 or game.state != "play":
			break
		await physics_frame
	await _look(game.dean.position + Vector3.UP * 1.3, 0.15)
	_click()
	for frame in 90:
		if not game.exam or game.state != "play":
			break
		await physics_frame
	_expect(title in game.passed, "Zaliczenie egzaminu " + title)
	_press(KEY_R)
	await _go(0, z, true)

func _run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await _hold(2.1)
	_press(KEY_TAB)
	await _hold(0.5)
	_press(KEY_SPACE)
	await _hold(0.85)
	_expect(game.state == "lab" and not game.moving, "Tryb porównania")
	await _turntable()
	_press(KEY_L)
	_press(KEY_C)
	await _hold(1.05)
	_expect(game.neutral and not game.model.shadow.visible, "Porównanie światła i cienia")
	_press(KEY_L)
	_press(KEY_C)
	_press(KEY_SPACE)
	_press(KEY_1)
	await _hold(1.4)
	for i in 4:
		_press(KEY_RIGHT)
		await _hold(1.15)
		_expect(game.model.identity == i+1 and game.distance_index == 0, "Zbliżenie na kolejną postać")
		_press(KEY_2)
		_event(KEY_D, true)
		await _hold(2.0)
		_event(KEY_D, false)
		_expect(absf(angle_difference(0, game.model.turn)) < 0.08, "Pełny obrót w ruchu")
		if i < 3:
			_press(KEY_1)
	_press(KEY_3)
	await _hold(1.0)
	_expect(game.model.identity == 4 and game.distance_index == 2, "Dziekan z daleka")
	_press(KEY_RIGHT)
	_expect(game.model.identity == 0, "Powrót do pierwszej postaci")
	_press(KEY_LEFT)
	_expect(game.model.identity == 4, "Ostatnia postać")
	_press(KEY_TAB)
	_press(KEY_ENTER)
	await _hold(0.85)
	await _look(game.actors[0].position + Vector3.UP * 1.38, 0.4)
	_click()
	await _hold(0.58)
	_expect(game.actors[0].stun > 0, "Błysk aparatu")
	await _go(0, 3.0)
	await _look(Vector3(-1.85,1.34,3),0.52)
	await _hold(0.38)
	_press(KEY_E)
	await _hold(0.45)
	await _go(-5.0, 3)
	await _look(Vector3(-6.5,1.45,3),0.3)
	await _hold(0.4)
	_press(KEY_E)
	await _hold(0.7)
	_press(KEY_E)
	await _hold(0.48)
	_expect(game.has_key, "Otwieranie skrzynki i zabranie klucza")
	_press(KEY_2)
	await _look(Vector3(0,1.42,3),0.88)
	await _hold(0.45)
	_click()
	await _hold(0.5)
	_expect(game.stunned_count > 1, "Błysk projektora")
	_press(KEY_R)
	await _go(-0.2, 3)
	_expect(game.charges[1] == 2, "Przeładowanie")
	await _go(-0.2, 0.45, true)
	await _look(Vector3(-0.32,0.93,-1),0.36)
	if game.target and game.target.get_meta("title","") == "Paleta":
		_press(KEY_F)
		await _hold(0.32)
		if game.target:
			_press(KEY_F)
			await _hold(0.32)
	_expect(not game.dorm.get_children().any(func(b): return b.get_meta("title","") == "Paleta"), "Rozbicie palety")
	await _look(Vector3(0,1.4,-5.5),0.38)
	_click()
	await _hold(0.1)
	_press(KEY_R)
	await _go(0,-5,true)
	await _look(Vector3(2,1.4,-5),0.38)
	if game.target and game.target.get_meta("kind", "") == "door" and not game.target.get_meta("open", false):
		_press(KEY_E)
		await _hold(0.35)
	_click()
	await _go(5,-5,true)
	await _look(Vector3(6.36,1.45,-5),0.25)
	_press(KEY_E)
	await physics_frame
	_expect(game.powered, "Zasilanie w 218")
	await _look(Vector3(0,1.3,-5),0.32)
	_click()
	await _hold(0.1)
	_press(KEY_R)
	await _go(0,-5,true)
	await _look(Vector3(0,1.3,-11),0.38)
	_click()
	await _hold(0.1)
	_press(KEY_R)
	await _go(0,-11.65,true)
	_press(KEY_E)
	await physics_frame
	_expect(game.dean != null and game.actors.size() == 5, "Wejście do sali")
	if game.dean:
		await _exam("I", -5.1, -17)
		await _exam("II", 5.1, -21)
		await _exam("III", -5.1, -25)
		_expect(game.beast != null and game.slot == 2 and game.beast.seals.size() == 3, "Przemiana i nagroda")
		await _go(0,-27.5,true)
		await _look(Vector3(0,1.4,-29),0.18)
		_press(KEY_E)
		await physics_frame
		_expect(game.state == "play", "Pieczęcie blokują schody")
		for i in 3:
			await _look(game.dean.position + Vector3.UP * 1.35, 0.36)
			_click()
			await _hold(0.65)
		_expect(not game.dean and not game.beast, "Pokonanie bestii")
		await _look(Vector3(0,1.4,-29),0.4)
		_press(KEY_E)
		await _hold(2.1)
	_expect(game.state == "play" and game.finals != null and game.passed.size() == 3, "Przejście na politechnikę")
	if game.finals:
		await _campus()
	_expect(game.state == "won", "Koniec kampanii")
	print("REPLAY: ", game.state, " | seconds=", snappedf(game.first_time + game.round_time,0.01), " | uses=", game.uses, " | stuns=", game.stunned_count, " | failed=", failures)
	quit(1 if failures else 0)
