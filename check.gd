extends SceneTree

var failures := 0
var game

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _use(kind: String, from: Vector3, at: Vector3) -> StaticBody3D:
	game.player.position = from
	game.camera.look_at(at)
	game.cooldown = 0
	game._aim()
	var body: StaticBody3D = game.target
	_expect(body != null and body.get_meta("kind", "") == kind, "Cel interakcji: " + kind)
	game._act(KEY_E)
	return body

func _run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	var switch := InputEventKey.new()
	switch.keycode = KEY_H
	switch.pressed = true
	var local_model = game.model.visual.scene_file_path
	game._unhandled_input(switch)
	_expect(game.model.visual.scene_file_path != local_model and game.actors[0].visual.scene_file_path == game.model.visual.scene_file_path, "Zmiana modelu w galerii i grze")
	game._unhandled_input(switch)
	game._set_state("play")
	game._unhandled_input(switch)
	_expect(game.actors[0].visual.scene_file_path == local_model, "Blokada zmiany modeli podczas pościgu")
	game._act(KEY_3)
	_expect(game.slot == 0, "Supernowa przed przemianą")
	var pallet = _use("furniture", Vector3(-0.2,0,0.45), Vector3(-0.32,0.93,-1))
	game._act(KEY_F)
	_expect(pallet.get_meta("cracked", false) and not pallet.is_queued_for_deletion(), "Pęknięcie palety")
	game.cooldown = 0
	game._act(KEY_F)
	_expect(pallet.is_queued_for_deletion() and pallet.collision_layer == 0, "Rozbicie palety")
	game.camera.rotation = Vector3.ZERO
	game.cooldown = 0
	game.player.position = Vector3(0,0,-11.65)
	await physics_frame
	game._aim()
	game._act(KEY_E)
	_expect(game.state == "play" and game.hint.contains("klucza") and not game.dean, "Sala bez klucza")
	var panel = _use("power", Vector3(5,0,-5), Vector3(6.36,1.45,-5))
	_expect(not game.powered and not panel.get_node("Done").visible, "Zasilanie bez klucza")
	_use("exam", Vector3(5,0,-21), Vector3(6.7,1.4,-21))
	_expect(not game.exam, "Egzamin przed otwarciem sali")
	game.camera.rotation = Vector3.ZERO
	game.player.position = Vector3(-0.65,0,3)
	game.player.rotation.y = PI / 2
	game.actors[0].position = Vector3(-3.2,0,3)
	await physics_frame
	game._aim()
	var door = game.target
	game._fire()
	_expect(game.actors[0].stun == 0, "Błysk przez drzwi")
	game.cooldown = 0
	game.slot = 1
	game._fire()
	_expect(game.actors[0].stun == 0, "Projekcja przez drzwi")
	game.cooldown = 0
	game._slide(door)
	game.player.position = Vector3(-1.85,0,3)
	game._slide(door)
	_expect(door.collision_layer == 0, "Zamknięcie na graczu")
	game.player.position = Vector3(-4.95,0,3)
	game._aim()
	game.cooldown = 0
	game._act(KEY_F)
	_expect(not game.has_key, "Klucz przed rozbiciem skrzynki")
	game.cooldown = 0
	game._act(KEY_F)
	_expect(game.has_key, "Utrata klucza przy zniszczeniu skrzynki")
	var hall = _use("hall", Vector3(0,0,-11.65), Vector3(0,1.4,-13))
	game._act(KEY_F)
	game._act(KEY_F)
	_expect(not game.dean and hall.collision_layer == 1 and not hall.has_meta("cracked"), "Wyważenie drzwi sali lub wejście bez prądu")
	_use("power", Vector3(5,0,-5), Vector3(6.36,1.45,-5))
	_expect(game.powered and panel.get_node("Done").visible, "Włączenie zasilania")
	_use("hall", Vector3(0,0,-11.65), Vector3(0,1.4,-13))
	_expect(hall.is_queued_for_deletion() and hall.collision_layer == 0 and game.actors.size() == 5 and game.dean.identity == 4, "Otwarcie sali i pościg Dziekana")
	game._chase(game.dean, 1.0 / 60)
	var starting_speed: float = game.dean.velocity.length()
	_expect(starting_speed > 0, "Dziekan rusza zaraz po otwarciu drzwi")
	var terminal = _use("exam", Vector3(5,0,-21), Vector3(6.7,1.4,-21))
	game._advance_exam(1.0)
	game._act(KEY_E)
	_expect(game.exam_left == game.EXAM_TIME - 1 and not terminal.get_node("Done").visible, "Ponowne E nie resetuje egzaminu")
	game.player.position = Vector3(0,0,-21)
	game._advance_exam(game.EXAM_TIME)
	_expect(not game.exam and game.passed.is_empty(), "Odejście nie zalicza egzaminu")
	_use("exam", Vector3(5,0,-21), Vector3(6.7,1.4,-21))
	game._advance_exam(game.EXAM_TIME - 1)
	_expect(game.passed == ["II"] and terminal.get_node("Done").visible, "Wznowienie egzaminu II przed I")
	game._act(KEY_E)
	_expect(not game.exam and game.passed == ["II"], "Ponowne zaliczenie tego samego egzaminu")
	_use("exam", Vector3(-5,0,-25), Vector3(-6.7,1.4,-25))
	game._advance_exam(game.EXAM_TIME)
	_use("exit", Vector3(0,0,-27.5), Vector3(0,1.4,-29))
	_expect(game.passed.size() == 2 and game.state == "play", "Wyjście bez trzeciego egzaminu")
	game._chase(game.dean, 1.0 / 60)
	_expect(game.dean.velocity.length() > starting_speed, "Dziekan przyspiesza po egzaminach")
	game._freeze(game.actors[1], 4.8)
	game._freeze(game.dean, 4.8)
	_expect(game.dean.stun > 0 and game.dean.stun < game.actors[1].stun / 2, "Odporność Dziekana")
	game.player.position = Vector3(0,0,5)
	game.actors[0].position = Vector3(0,0,4.4)
	game.life = 20
	game.round_time = 5
	await physics_frame
	await physics_frame
	_expect(game.state == "lost" and game.life == 0, "Porażka po kontakcie")
	game._set_state("pause")
	game.round_time = 239.99
	await physics_frame
	await physics_frame
	_expect(game.round_time == 239.99, "Upływ czasu podczas pauzy")
	game.life = 100
	game._set_state("play")
	await physics_frame
	await physics_frame
	_expect(game.state == "lost" and game.round_time >= 240 and game.life == 100, "Koniec czasu po czterech minutach")
	game._enter_campus()
	var arena = game.finals
	var first = arena.court.panels[0]
	_expect(not arena.impact(first) and not arena.impact(arena.gate), "Przebicie przez zamknięte wejście")
	arena.interact(arena.gate, KEY_E)
	_expect(arena.impact(first) and not arena.impact(first) and arena.clubs[0].remaining == 2, "Dwa trafienia tego samego pola")
	for prop in arena.court.scenery:
		arena.interact(prop, KEY_F)
		_expect(prop.is_queued_for_deletion(), "Rozbicie elementu dziedzińca")
	arena.advance(3.0, Vector3(0,1.62,-5))
	_expect(arena.sparks.get_child_count() > 0, "Koła wysyłają kule")
	game.life = 20
	arena.sparks.launch(game.camera.global_position + Vector3.FORWARD * 0.2, game.camera.global_position, Color.WHITE)
	await physics_frame
	await physics_frame
	_expect(game.state == "lost" and game.life == 0, "Kontakt z kulą")
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	game._unhandled_input(enter)
	await physics_frame
	_expect(game.finals != arena and game.life == 100 and game.finals.gate and game.slot == 2 and game.round_time < 1 and game.finals.clubs[0].remaining == 3, "Odnowienie dziedzińca zamiast restartu kampanii")
	print("CHECK: failed=", failures)
	quit(1 if failures else 0)
