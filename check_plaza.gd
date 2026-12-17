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
	if not await _select_plaza() or not await _pursuit() or not await _counterattacks() or not await _plagues() or not await _survive_plaza(KEY_A):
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

func _plagues() -> bool:
	var times := [1.09,0.89,1.31,1.26,1.09,0.99,1.49]
	for trial in 11:
		var number := mini(trial+1,7)
		var boss = game.queen
		var point: Vector3 = game.player.position
		await _look(boss.to_global(boss.HEAD),0.2)
		game.peal = number-1
		boss.health = (8-number)*60+1
		_click()
		await _hold(0.1)
		if not game.plague or game.peal != number:
			_expect(false,"Brak plagi %d po strzale" % number)
			return false
		var start: float = game.plague_age
		var title: String = game.plague.TITLE
		_press(KEY_ESCAPE)
		await _hold(1.0)
		_expect(game.plague_age == start and game.life == 100,"Pauza wstrzymuje plagę: "+title)
		_press(KEY_ENTER)
		var jump := trial == 7 or trial >= 9
		if trial >= 8:
			_event(KEY_S,true)
			await _hold(0.38 if trial == 8 else 1.31)
			_event(KEY_S,false)
		if jump:
			var jump_at := 1.27 if trial == 7 else 1.55
			if trial == 10:
				jump_at = 1.75
			await _hold(jump_at-game.plague_age)
			var warning: float = game.plague.time_to_impact(game.player.position,game.plague_age)
			if trial == 10:
				_expect(not game.player.is_on_floor() and warning > 0 and warning < 0.1,"Ostatnia chwila na skok po zapadnięciu płyty")
			else:
				_expect(warning > 0.2 and warning < 0.32,"Ostrzeżenie o skoku podąża za graczem")
			_press(KEY_SPACE)
		elif trial < 7:
			await _look(boss.to_global(boss.BODY)-Vector3.UP,times[trial]-start)
			_frame("plague-%d" % number)
			if number == 4:
				await _hold(0.15)
				_frame("sky")
		await _hold(2.74-game.plague_age)
		var depth: float = -game.ground.height_at(point)
		print("PLAGUE: %s | hp=%d | crater=%.2f" % [title,game.life,depth])
		_expect(depth > 0.08 and game.flood == 0 and boss.health > 0,"Plaga niszczy grunt przed potopem: "+title)
		if jump:
			_expect(game.life == 100,"Skok nad wstrząsem")
		else:
			_expect(game.life < 100 and game.life > 0,"Plaga rani nieruchomego gracza: "+title)
		await _hold(0.25)
		_expect(not game.plague and game.flood == 0,"Koniec plagi bez potopu: "+title)
		_press(KEY_ESCAPE)
		if not await _enter(KEY_ESCAPE) or not await _select_plaza():
			return false
	return true

func _run_to_rim(seconds: float) -> void:
	for tick in roundi(60*seconds):
		await _look(game.camera.global_position+Vector3.BACK,1.0/60)

func _pursuit() -> bool:
	var start: Vector3 = game.player.position
	var point := Vector3(start.x,0,0)
	_expect(game.gear.visible and game.queen.visible and game.peal == 0,"Pojedynek z karabinem od wejścia na plac")
	await _look(point,0.18)
	_click()
	await _hold(0.2)
	var depth: float = -game.ground.height_at(point)
	_expect(depth > 0.1 and game.queen.health == game.queen.HEALTH,"Strzał w płytę wyrywa kawał gruntu, a nie trafia królowej")
	_frame("crater")
	_event(KEY_W,true)
	var bottom := 0.0
	for tick in 72:
		await _look(game.camera.global_position+Vector3.BACK,1.0/60)
		bottom = minf(bottom,game.player.position.y)
	_expect(bottom < -0.07 and game.player.position.z > point.z+1.6 and absf(game.player.position.y) < 0.1,"Zejście na dno i wyjście z wyrwy w biegu")
	_press(KEY_I)
	_expect(game.immortal,"I włącza ochronę na placu")
	_event(KEY_SHIFT,true)
	var z: float = game.player.position.z
	_press(KEY_Q)
	await _run_to_rim(0.15)
	_expect(game.player.position.z-z > 2.5,"Unik w kierunku sprintu")
	_press(KEY_SPACE)
	await _run_to_rim(0.25)
	_expect(game.player.position.y > 0.4,"Skok w biegu na placu")
	await _run_to_rim(11.5)
	_event(KEY_SHIFT,false)
	_event(KEY_W,false)
	var spot: Vector3 = game.player.position
	_expect(absf(Vector2(spot.x,spot.z).length()-100) < 0.1 and spot.z > 97,"Sprint do odległej krawędzi placu")
	_expect(game.ground.height_at(point) <= -depth+0.01,"Pierwsza wyrwa nie zniknęła po biegu")
	_expect(game.life == 100 and game.peal == 0,"Trąby nie następują z upływem czasu")
	print("PURSUIT: crater=%.2f | foot=%.2f | rim=%s | queen=%s" % [depth,bottom,spot,game.queen.position])
	var rim := Vector3(spot.x+6,0,96)
	await _look(rim,0.3)
	_primary(true)
	await _hold(1.25)
	_primary(false)
	_frame("barrage")
	var ray := PhysicsRayQueryParameters3D.create(rim+Vector3.UP,rim-Vector3.UP*2,1)
	var hit: Dictionary = game.player.get_world_3d().direct_space_state.intersect_ray(ray)
	_expect(not hit.is_empty() and hit.position.y < -0.1 and absf(hit.position.y-game.ground.height_at(rim)) < 0.05,"Seria przy krawędzi zmienia wysokość podłoża i jego kolizji")
	await _look(game.queen.to_global(game.queen.HEAD),0.3)
	_frame("pursuit")
	_press(KEY_ESCAPE)
	var clock: float = game.elapsed
	spot = game.player.position
	_press(KEY_I)
	_event(KEY_W,true)
	await _hold(0.65)
	_event(KEY_W,false)
	_expect(game.state == "pause" and game.elapsed == clock and game.player.position == spot and game.immortal,"Pauza blokuje ruch i przełącznik ochrony")
	_press(KEY_ENTER)
	_press(KEY_ENTER)
	await _hold(0.2)
	_expect(game.state == "play" and game.peal == 0 and game.elapsed > clock,"Wznowienie i Enter nie pomijają placu")
	_press(KEY_I)
	_expect(not game.immortal,"I wyłącza ochronę bez zmiany poziomu")
	for tick in 900:
		if game.state != "play":
			break
		await physics_frame
	if game.state != "lost" or game.queen.position.distance_to(spot) > 22 or game.flood > 0:
		_expect(false,"Królowa dopada i zabija gracza na krańcu placu, bez potopu")
		return false
	if not await _enter(KEY_ENTER):
		return false
	_expect(game.testing and game.life == 100 and game.peal == 0 and is_zero_approx(game.ground.height_at(point)),"Powtórka przywraca zdrowie i cały plac w trybie testowym")
	return true

func _counterattacks() -> bool:
	var boss = game.queen
	await _look(Vector3(0,14,12),1.6)
	_click()
	await _hold(0.2)
	_expect(boss.health == boss.HEALTH and boss.heat > 0,"Pudło rozgrzewa lufę bez obrażeń")
	await _look(boss.to_global(boss.BODY)-Vector3.UP*1.6,0.5)
	_click()
	for tick in 120:
		await physics_frame
		if boss.impact_in > 0:
			break
	_expect(boss.health == boss.HEALTH-1,"Strzał w pancerz słabszy od trafienia w głowę")
	var remaining: float = boss.impact_in
	var strike: Vector3 = boss.target
	_press(KEY_ESCAPE)
	_primary(true)
	await _hold(1.3)
	_expect(not boss.swarm and remaining > 0 and boss.impact_in == remaining and game.life == 100,"Pauza wstrzymuje atak")
	_press(KEY_ENTER)
	await _hold(1.1)
	_primary(false)
	_expect(game.life < 100 and boss.health == boss.HEALTH-1,"Żądło trafia po wznowieniu, bez zaległego strzału")
	_expect(game.ground.height_at(strike) < -0.3,"Żądło wbija się w posadzkę i zostawia lej")
	await _look(boss.to_global(boss.HEAD),1.65)
	var life: int = game.life
	_event(KEY_S,true)
	await _hold(1.25)
	_event(KEY_S,false)
	_expect(game.life < life and game.life > 0,"Wycofanie wzdłuż toru roju nie chroni")
	await _hold(3.0)
	if game.state != "lost" or game.flood > 0:
		_expect(false,"Bez uników królowa zabija, a woda nie nadchodzi")
		return false
	return await _enter(KEY_ENTER)
