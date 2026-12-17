@abstract
extends "res://horde_replay.gd"

var frames := OS.get_cmdline_user_args().has("--frames")

func _frame(label: String) -> void:
	if not frames:
		return
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	var path := "res://.ai/plaza-%s.png" % label
	_expect(image != null and not image.is_empty() and image.save_png(path) == OK,"Zapis klatki: " + path)

func _survive_plaza() -> bool:
	if game.scene_file_path != "res://plaza.tscn" or game.state != "play" or not game.testing or game.immortal:
		_expect(false,"Wejście na Złoty plac bez ochrony")
		return false
	if frames and (DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.ai")) != OK):
		_expect(false,"--frames wymaga renderowania z grafiką i zapisu do .ai/")
		return false
	await _look(Vector3(0,12,-36),0.65)
	await _hold(0.35)
	_frame("church")
	for number in range(1,8):
		if current_scene != game or game.peal != number:
			_expect(false,"Pominięta trąba: %d" % number)
			return false
		if not await _reach_refuge(number):
			return false
		if not await _weather_peal(number):
			return false
	if not await _defeat_queen():
		return false
	for tick in 60:
		if current_scene:
			break
		await physics_frame
	if not current_scene or current_scene.scene_file_path != "res://ocean.tscn":
		_expect(false,"Potop sam przenosi na ocean")
		return false
	game = current_scene
	await _hold(0.8)
	_expect(game.state == "play" and game.testing and not game.immortal,"Po lądowaniu i trąbach ocean bez ochrony")
	_expect(game.encounter == 0 and not game.deep and game.stage.health > 0,"Spotkanie z pierwszym lewiatanem na powierzchni")
	_frame("ocean")
	return true

func _reach_refuge(number: int) -> bool:
	var target: Vector3 = game.refuge
	target.y = game.camera.global_position.y
	await _look(target,0.55)
	_event(KEY_W,true)
	for tick in 300:
		if current_scene != game or game.player.position.distance_to(game.refuge) < 1.0:
			break
		await physics_frame
	_event(KEY_W,false)
	if current_scene != game or game.peal != number or game.player.position.distance_to(game.refuge) > game.radius:
		_expect(false,"Dobiegnięcie do schronienia: %d" % number)
		return false
	await _look(Vector3(0,5,-36),0.75)
	return true

func _weather_peal(number: int) -> bool:
	var warned := false
	var struck := false
	for tick in 900:
		if current_scene != game or game.flood > 0:
			_expect(false,"Brak potopu przed zabiciem królowej")
			return false
		if game.peal != number:
			_expect(warned and struck and number < 7,"Ostrzeżenie i uderzenie trąby %d" % number)
			return warned and struck and number < 7
		if game.state != "play" or game.immortal or game.life != 100:
			_expect(false,"Bez obrażeń i ochrony przy trąbie %d" % number)
			return false
		if not warned and game.warning >= 0.8 and game.surge == 0:
			warned = true
			if number == 2:
				_frame("shockwave")
			elif number == 3:
				_frame("fire")
		if not struck and game.surge > 0:
			_expect(warned,"Ostrzeżenie przed uderzeniem %d" % number)
			struck = true
			print("PLAZA: %d | t=%.2f | hp=%d" % [number,game.elapsed,game.life])
		if game.duel:
			_expect(struck and number == 7 and game.gear.visible,"Broń dopiero po siódmej trąbie")
			return struck and number == 7
		await physics_frame
	_expect(false,"Brak przejścia po trąbie %d" % number)
	return false

func _defeat_queen() -> bool:
	var boss = game.queen
	await _look(Vector3(0,5.6,-16),1.55)
	_frame("judgement")
	await _look(boss.to_global(boss.HEAD),0.3)
	_primary(true)
	var strafe := 0
	var stings := 0
	var swarms := 0
	var heated := false
	var recovered := false
	var salvo := false
	for tick in 1000:
		if current_scene != game or game.state != "play" or game.flood > 0 or boss.health == 0:
			break
		if not salvo and game.hit_time > 0:
			salvo = true
			_expect(boss.health == boss.HEALTH-3,"Celny strzał w twarz")
			_frame("salvo")
		if boss.cooling:
			heated = true
		elif heated and boss.kick > 0.9:
			recovered = true
		if boss.impact_in > 0 and strafe == 0:
			strafe = KEY_A if game.player.position.x > -2 else KEY_D
			_event(strafe,true)
			if boss.swarm:
				swarms += 1
			else:
				stings += 1
		elif boss.impact_in <= 0 and strafe != 0:
			_event(strafe,false)
			strafe = 0
		if boss.swarm and swarms == 1 and boss.impact_in > 0.44 and boss.impact_in <= 0.46:
			_frame("swarm")
		if not boss.swarm and stings == 1 and boss.impact_in > 0 and boss.impact_in <= 0.017:
			_frame("sting")
		await _look(boss.to_global(boss.HEAD),1.0/60)
	_primary(false)
	if strafe:
		_event(strafe,false)
	if current_scene != game or boss.health > 0 or game.state != "play":
		_expect(false,"Zabicie królowej z karabinu bez ochrony")
		return false
	_expect(salvo and heated and recovered,"Seria, przegrzanie i ponowne otwarcie ognia")
	_expect(stings > 0 and swarms > 0 and game.life == 100,"Unik żądła i roju w bok")
	print("JUDGEMENT: t=%.2f | hp=%d | stings=%d | swarms=%d" % [game.elapsed,game.life,stings,swarms])
	await _hold(0.85)
	_frame("death")
	_expect(game.flood == 0,"Śmierć królowej przed zalaniem")
	if frames:
		_expect(not game.sound._players.deluge.playing,"Słychać jeszcze tylko pękanie pancerza, nie falę")
	var flooded := false
	for tick in 360:
		if current_scene != game:
			return flooded
		if not flooded and game.flood >= 0.5:
			flooded = true
			if frames:
				_expect(game.sound._players.deluge.playing,"Huk potopu towarzyszy fali")
			_frame("flood")
		await physics_frame
	_expect(false,"Potop po śmierci królowej")
	return false
