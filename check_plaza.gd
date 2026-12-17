extends "res://plaza_route.gd"

func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await _hold(0.2)
	if not await _select_plaza():
		quit(1)
		return
	_press(KEY_ESCAPE)
	_expect(game.state == "pause" and game.hud.actions.is_visible_in_tree(),"Pierwszy Esc wstrzymuje grę")
	if not await _enter(KEY_ESCAPE) or game.scene_file_path != "res://main.tscn" or game.state != "title":
		_expect(false,"Drugi Esc wraca z placu do menu")
		quit(1)
		return
	if not await _duel_checkpoint() or not await _select_plaza() or not await _lose_and_retry() or not await _survive_plaza():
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

func _duel_checkpoint() -> bool:
	if not await _select_plaza():
		return false
	_press(KEY_ESCAPE)
	if not await _enter(KEY_N) or not game.duel:
		return false
	var boss = game.queen
	await _look(Vector3(0,14,12),1.6)
	_click()
	await _hold(0.2)
	_expect(boss.health == boss.HEALTH and boss.heat > 0,"Pudło rozgrzewa lufę bez obrażeń")
	await _look(boss.to_global(boss.BODY)-Vector3.UP*1.6,0.5)
	_click()
	await _hold(0.5)
	_expect(boss.health == boss.HEALTH-1,"Strzał w pancerz słabszy od trafienia w głowę")
	var remaining: float = boss.impact_in
	_press(KEY_ESCAPE)
	_primary(true)
	await _hold(1.3)
	_expect(remaining > 0 and boss.impact_in == remaining and game.life == 100,"Pauza wstrzymuje atak")
	_press(KEY_ENTER)
	await _hold(1.1)
	_primary(false)
	_expect(game.life < 100 and boss.health == boss.HEALTH-1,"Żądło trafia po wznowieniu, bez zaległego strzału")
	await _look(boss.to_global(boss.HEAD),1.65)
	var life: int = game.life
	_event(KEY_S,true)
	await _hold(1.25)
	_event(KEY_S,false)
	_expect(game.life < life and game.life > 0,"Wycofanie wzdłuż toru roju nie chroni")
	await _hold(3.0)
	if current_scene != game or game.state != "lost" or game.flood > 0:
		_expect(false,"Bez uników królowa zabija, a woda nie nadchodzi")
		return false
	if not await _enter(KEY_ENTER):
		return false
	_expect(game.duel and game.life == 100 and game.queen.health == game.queen.HEALTH,"Powtórka od pojedynku")
	_press(KEY_ESCAPE)
	return await _enter(KEY_ESCAPE)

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
	_press(KEY_ENTER)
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
