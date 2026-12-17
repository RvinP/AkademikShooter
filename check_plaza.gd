extends "res://plaza_route.gd"

func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await _hold(0.2)
	if not await _select_plaza():
		quit(1)
		return
	_press(KEY_ESCAPE)
	if not await _enter(KEY_M) or game.scene_file_path != "res://main.tscn" or game.state != "title":
		_expect(false,"Powrót z placu do menu")
		quit(1)
		return
	if not await _select_plaza() or not await _lose_and_retry() or not await _survive_plaza():
		quit(1)
		return
	print("PLAZA: failed=",failures)
	quit(int(failures != 0))

func _select_plaza() -> bool:
	_press(KEY_T)
	if not await _enter(KEY_6):
		return false
	if game.scene_file_path != "res://plaza.tscn" or not game.testing or game.immortal:
		_expect(false,"T i 6 otwierają Złoty plac bez ochrony")
		return false
	return true

func _lose_and_retry() -> bool:
	_press(KEY_I)
	_expect(game.immortal,"I włącza ochronę na placu")
	_event(KEY_S,true)
	_event(KEY_SHIFT,true)
	_press(KEY_Q)
	await _hold(0.15)
	_expect(game.player.position.z > 11.5,"Unik do tyłu")
	_press(KEY_SPACE)
	await _hold(0.25)
	_expect(game.player.position.y > 0.4,"Skok w biegu na placu")
	await _hold(3.6)
	_event(KEY_SHIFT,false)
	_event(KEY_S,false)
	_expect(absf(game.player.position.z-22) < 0.1,"Krawędź placu zatrzymuje gracza poza schronieniem")
	_press(KEY_ESCAPE)
	var clock: float = game.elapsed
	var warning: float = game.warning
	var spot: Vector3 = game.player.position
	_press(KEY_I)
	_event(KEY_W,true)
	await _hold(0.65)
	_event(KEY_W,false)
	_expect(game.state == "pause" and game.elapsed == clock and game.warning == warning,"Pauza zatrzymuje trąbę")
	_expect(game.player.position == spot and game.immortal,"Pauza blokuje ruch i przełącznik ochrony")
	_press(KEY_ESCAPE)
	_press(KEY_ENTER)
	await _hold(0.2)
	if current_scene != game or game.state != "play" or game.peal != 1 or game.elapsed <= clock:
		_expect(false,"Wznowienie i Enter nie pomijają placu")
		return false
	for tick in 600:
		if game.surge > 0:
			break
		await physics_frame
	_expect(game.peal == 1 and game.surge > 0 and game.life == 100,"Ochrona przed pierwszym uderzeniem poza kręgiem")
	await _hold(2.0)
	_press(KEY_I)
	_expect(not game.immortal,"I wyłącza ochronę bez zmiany poziomu")
	var hits := 0
	var life: int = game.life
	for tick in 2400:
		if current_scene != game:
			break
		if game.life < life:
			hits += 1
			_expect(game.peal == hits+1 and life-game.life >= mini(life,34) and life-game.life <= 48,"Jedna rana na trąbę poza kręgiem")
			life = game.life
		if game.state != "play":
			break
		await physics_frame
	if current_scene != game or game.state != "lost" or game.life != 0 or game.peal != 4 or hits != 3:
		_expect(false,"Trzy trafienia bez ochrony kończą próbę")
		return false
	if not await _enter(KEY_ENTER):
		return false
	if game.scene_file_path != "res://plaza.tscn" or game.peal != 1 or game.life != 100 or game.elapsed >= 0.1:
		_expect(false,"Enter powtarza tylko plac od pierwszej trąby z pełnym zdrowiem")
		return false
	return true
