extends "res://check_menu.gd"

func _test_fight() -> void:
	game.swarm.damage.emit(150)
	game.hunt.damage.emit(150)
	_expect(game.life == 100 and game.state == "play","Nieśmiertelność chroni przed hordą i bossem po przejściu z lasu")
	var victim = game.swarm.zombies[0]
	victim.position = game.player.position+Vector3.FORWARD*14
	_press(KEY_B)
	await _hold(0.1)
	_expect(game.hole.visible and game.hole.position.distance_to(Vector3(0,1.1,19)) < 0.1,"Celowanie w osi widoku")
	_press(KEY_ESCAPE)
	var saved: Vector3 = victim.position
	_press(KEY_I)
	await _hold(0.4)
	_expect(game.immortal and saved == victim.position,"Pauza zatrzymuje grawitację i przełącznik")
	_press(KEY_ESCAPE)
	await _hold(2.4)
	_expect(victim.dead and not game.hole.visible and game.hotbar.is_empty(),"Wciągnięta ofiara bez użycia slotu broni")
	_press(KEY_B)
	await _hold(0.1)
	_expect(not game.hole.visible,"Odnowienie po zapadnięciu blokuje kolejny strzał")
	await _hold(1.0)
	_expect(game.wave == 1 and game.swarm.deployed == 140,"Zapadnięcie wiru zabija pierwszego bossa i uruchamia drugą falę")
	await _look(game.player.position+Vector3.FORWARD*4.5,0.2)
	_press(KEY_B)
	await _hold(0.1)
	_expect(game.hole.visible and absf(game.hole.position.z - 24.5) < 0.1,"Po odnowieniu celowanie w ziemię ustawia wir na drodze szarży")
	_press(KEY_I)
	game.swarm.damage.emit(150)
	_expect(game.state == "lost","Wyłączenie ochrony przywraca śmiertelne obrażenia")
	if await _enter(KEY_ENTER):
		_expect(game.testing and not game.immortal and not game.hole.visible,"Powtórka zachowuje tryb, ale nie stary wir")

func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	game = current_scene
	await _hold(0.2)
	await _select(game.hud.menu.get_child(1).get_global_rect().get_center())
	_expect(game.state == "levels","Kliknięcie otwiera listę")
	await _select(game.hud.immunity.get_global_rect().get_center())
	if await _enter(KEY_1):
		_expect(game.scene_file_path == "res://prologue.tscn" and game.immortal,"Start w lesie z wybraną opcją")
		_press(KEY_ESCAPE)
		if await _enter(KEY_ENTER):
			await _test_fight()
	_press(KEY_ESCAPE)
	if await _enter(KEY_M):
		_press(KEY_T)
		if await _enter(KEY_2):
			_expect(game.scene_file_path == "res://waves.tscn" and game.testing and not game.immortal,"Bezpośredni start w jaskini")
			_press(KEY_I)
			_expect(game.immortal,"Przełączenie ochrony w grze")
			_press(KEY_ESCAPE)
	if await _enter(KEY_M):
		_press(KEY_T)
		if await _enter(KEY_3):
			_event(KEY_W,true)
			await _hold(2.15)
			_event(KEY_W,false)
			_expect(game.wings and game.pitch > 0.4,"Wyjście na wyspy odsłania niebo i odblokowuje lot")
			_press(KEY_ESCAPE)
	if await _enter(KEY_M):
		_press(KEY_T)
		_press(KEY_I)
		_press(KEY_ESCAPE)
		if await _siege():
			_press(KEY_I)
			_press(KEY_B)
			await _hold(0.1)
			game.hunt.damage.emit(150)
			_expect(not game.hole and game.state == "lost","Nowa gra nie dziedziczy testowej broni ani ochrony")
	print("TRIALS: failed=",failures)
	quit(int(failures != 0))
