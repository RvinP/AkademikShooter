extends "res://horde_replay.gd"

func _select(position: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = position
		event.pressed = down
		root.push_input(event,true)
	await _hold(0.15)

func _gallery() -> void:
	var hud = game.hud
	var gallery = hud.menu.get_child(3)
	await _select(gallery.get_global_rect().get_center())
	_expect(game.state == "lab" and game.model.is_visible_in_tree(),"Galeria pokazuje postać po kliknięciu")
	_press(KEY_SPACE)
	_press(KEY_C)
	_press(KEY_L)
	_expect(game.state == "lab" and not game.moving and not game.model.shadow.visible and game.neutral,"Spacja zatrzymuje postać, a C i L zmieniają podgląd")
	var original: String = game.model.visual.scene_file_path
	_press(KEY_H)
	_expect(game.model.visual.scene_file_path != original,"H przełącza modele")
	_press(KEY_H)
	_press(KEY_1)
	_press(KEY_LEFT)
	_expect(game.model.identity == game.Figure.CAST.size()-1 and game.distance_index == 0,"Zbliżenie i przejście do ostatniej postaci")
	_press(KEY_RIGHT)
	_expect(game.model.identity == 0 and game.model.visual.scene_file_path == original,"Powrót do pierwszej postaci")
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.position = Vector2(640,360)
	drag.relative.x = 50
	root.push_input(drag,true)
	_expect(is_equal_approx(game.model.turn,0.5) and not game.moving,"Obrót zatrzymanej postaci myszą")
	_press(KEY_3)
	_event(KEY_D,true)
	await _hold(0.1)
	_event(KEY_D,false)
	var turn: float = game.model.turn
	_expect(turn > 0.5 and game.distance_index == 2,"D obraca postać z daleka")
	_press(KEY_2)
	_event(KEY_A,true)
	await _hold(0.1)
	_event(KEY_A,false)
	_expect(game.model.turn < turn and game.distance_index == 1,"A obraca postać w drugą stronę")
	_press(KEY_ESCAPE)
	_expect(game.state == "title" and not game.model.visible and root.gui_get_focus_owner() == gallery,"Esc przywraca wybór galerii")
	_press(KEY_TAB)
	_expect(game.state == "lab" and game.model.visible,"Tab otwiera galerię")
	await _select(hud.back.get_global_rect().get_center())
	_expect(game.state == "title","Wyjście z galerii myszą")
	_press(KEY_TAB)
	_press(KEY_TAB)
	_expect(game.state == "title" and hud.menu.visible,"Ponowny Tab zamyka galerię")

func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await _hold(0.2)
	game = current_scene
	var hud = game.hud
	_press(KEY_N)
	await _select(Vector2(930,617))
	_expect(current_scene == game and game.state == "title","Usunięty tryb i kliknięcie poza menu nie uruchamiają rozgrywki")
	await _select(hud.menu.get_child(2).get_global_rect().get_center())
	_expect(game.state == "help" and hud.back.is_visible_in_tree() and not hud.menu.visible,"Kliknięcie Pomocy")
	await _select(hud.back.get_global_rect().get_center())
	_expect(game.state == "title" and hud.menu.visible,"Powrót do menu myszą")
	_press(KEY_F1)
	_expect(game.state == "help","F1 otwiera pomoc")
	_press(KEY_ESCAPE)
	await _hold(0.1)
	_press(KEY_UP)
	await _hold(0.1)
	_expect(root.gui_get_focus_owner() == hud.menu.get_child(1),"Z pomocy strzałka wraca do wyboru poziomu")
	_press(KEY_UP)
	await _hold(0.1)
	_expect(root.gui_get_focus_owner() == hud.menu.get_child(0),"Strzałka do góry ustawia Nową grę")
	_press(KEY_DOWN)
	await _hold(0.1)
	_expect(root.gui_get_focus_owner() == hud.menu.get_child(1),"Strzałka w dół ustawia wybór poziomu")
	_press(KEY_DOWN)
	await _hold(0.1)
	_press(KEY_ENTER)
	await _hold(0.1)
	_expect(game.state == "help","Strzałki i Enter wybierają Pomoc")
	_press(KEY_ESCAPE)
	await _gallery()
	await _select(hud.menu.get_child(0).get_global_rect().get_center())
	game = current_scene
	_expect(game.scene_file_path == "res://prologue.tscn" and game.state == "play","Kliknięcie Nowej gry rozpoczyna prolog")
	_press(KEY_ESCAPE)
	await _hold(0.1)
	_expect(game.state == "pause" and game.hud.actions.is_visible_in_tree(),"Pauza działa od początku prologu")
	await _select(game.hud.actions.get_child(0).get_global_rect().get_center())
	_expect(game.state == "play" and not game.hud.actions,"Wznowienie myszą")
	_press(KEY_ESCAPE)
	await _hold(0.1)
	await _select(game.hud.actions.get_child(1).get_global_rect().get_center())
	game = current_scene
	_expect(game.scene_file_path == "res://descent.tscn", "Pominięcie prologu myszą prowadzi do podziemnego lasu")
	_press(KEY_ESCAPE)
	await _hold(0.1)
	await _select(Vector2(100,50))
	_expect(game.state == "pause","Kliknięcie obok nie wznawia gry")
	await _select(game.hud.actions.get_child(0).get_global_rect().get_center())
	_expect(game.state == "play" and not game.attacking,"Kliknięcie Wznów nie wyprowadza ataku")
	game._hurt(100)
	_expect(game.state == "lost","Porażka przed wyjściem")
	if await _enter(KEY_ESCAPE) and await _enter(KEY_ENTER):
		_expect(game.scene_file_path == "res://prologue.tscn" and game.state == "play","Domyślne zatwierdzenie uruchamia prolog")
		_press(KEY_ESCAPE)
		if await _enter(KEY_M):
			_expect(game.state == "title","M z pauzy wraca do menu")
			if await _siege():
				_expect(game.scene_file_path == "res://waves.tscn" and game.state == "play","Pominięcie obu tras prowadzi do próby fal")
				_press(KEY_ESCAPE)
				await _hold(0.15)
				await _select(game.hud.actions.get_child(1).get_global_rect().get_center())
				_expect(current_scene.state == "title","Wyjście z jaskini przyciskiem menu")
	print("CHECK_MENU: failed=",failures)
	quit(int(failures != 0))
