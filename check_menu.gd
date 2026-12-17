extends "res://horde_replay.gd"

func _select(position: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = position
		event.pressed = down
		root.push_input(event,true)
	await _hold(0.15)

func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await _hold(0.2)
	game = current_scene
	var hud = game.hud
	_press(KEY_N)
	await _select(Vector2(930,617))
	_expect(current_scene == game and game.state == "title","Usunięty tryb i kliknięcie poza menu nie uruchamiają rozgrywki")
	await _select(hud.menu.get_child(1).get_global_rect().get_center())
	_expect(game.state == "help" and hud.back.is_visible_in_tree() and not hud.menu.visible,"Kliknięcie Pomocy")
	await _select(hud.back.get_global_rect().get_center())
	_expect(game.state == "title" and hud.menu.visible,"Powrót do menu myszą")
	_press(KEY_F1)
	_expect(game.state == "help","F1 otwiera pomoc")
	_press(KEY_ESCAPE)
	await _hold(0.1)
	_press(KEY_UP)
	await _hold(0.1)
	_expect(root.gui_get_focus_owner() == hud.menu.get_child(0),"Strzałka do góry ustawia Nową grę")
	_press(KEY_DOWN)
	await _hold(0.1)
	_expect(root.gui_get_focus_owner() == hud.menu.get_child(1),"Strzałka w dół ustawia Pomoc")
	_press(KEY_ENTER)
	await _hold(0.1)
	_expect(game.state == "help","Strzałki i Enter wybierają Pomoc")
	_press(KEY_ESCAPE)
	await _select(hud.menu.get_child(0).get_global_rect().get_center())
	game = current_scene
	_expect(game.scene_file_path == "res://prologue.tscn" and game.state == "play","Kliknięcie Nowej gry rozpoczyna prolog")
	_press(KEY_ESCAPE)
	await _hold(0.1)
	_expect(game.state == "pause" and game.hud.actions.is_visible_in_tree(),"Pauza działa już przy otwieraniu kapsuły")
	await _select(game.hud.actions.get_child(0).get_global_rect().get_center())
	_expect(game.state == "play" and not game.hud.actions,"Wznowienie myszą")
	_press(KEY_ESCAPE)
	await _hold(0.1)
	await _select(game.hud.actions.get_child(1).get_global_rect().get_center())
	game = current_scene
	_expect(game.scene_file_path == "res://waves.tscn", "Pominięcie prologu myszą")
	_press(KEY_ESCAPE)
	await _hold(0.1)
	await _select(Vector2(100,50))
	_expect(game.state == "pause","Kliknięcie obok nie wznawia gry")
	await _select(game.hud.actions.get_child(0).get_global_rect().get_center())
	_expect(game.state == "play" and not game.attacking,"Kliknięcie Wznów nie wyprowadza ataku")
	game._hurt(100)
	_expect(game.state == "lost","Porażka przed wyjściem")
	if await _enter(KEY_ESCAPE) and await _enter(KEY_ENTER):
		_expect(game.scene_file_path == "res://prologue.tscn" and game.outside < 0,"Domyślne zatwierdzenie uruchamia kapsułę")
		_press(KEY_ESCAPE)
		if await _enter(KEY_M):
			await _select(game.hud.menu.get_child(2).get_global_rect().get_center())
			_expect(game.state == "play" and game.scene_file_path == "res://main.tscn","Student uruchamia osobną kampanię")
			_press(KEY_ESCAPE)
			_press(KEY_TAB)
			_expect(game.state == "lab","Tab na pauzie Studenta otwiera galerię")
			_press(KEY_TAB)
			_expect(game.state == "pause","Z galerii wracasz do pauzy Studenta")
			_press(KEY_ESCAPE)
			game.life = 0
			game._set_state("lost")
			await _hold(0.1)
			await _select(game.hud.actions.get_child(0).get_global_rect().get_center())
			game = current_scene
			_expect(game.state == "play" and not game.finals and game.life == 100,"Powtórz poziom zaczyna Studenta od nowa, bez menu")
			_press(KEY_ESCAPE)
			if await _enter(KEY_M):
				_expect(game.state == "title","M z pauzy Studenta wraca do menu")
				_press(KEY_TAB)
				await _hold(0.1)
				await _select(game.hud.back.get_global_rect().get_center())
				_expect(game.state == "title","Wyjście z galerii myszą")
				if await _siege():
					_press(KEY_ESCAPE)
					await _hold(0.15)
					await _select(game.hud.actions.get_child(1).get_global_rect().get_center())
					_expect(current_scene.state == "title","Wyjście z oblężenia przyciskiem menu")
	print("CHECK_MENU: failed=",failures)
	quit(int(failures != 0))
