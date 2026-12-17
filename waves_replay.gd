extends "res://check_titans.gd"

func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await _hold(1.0)
	if not await _enter(KEY_F) or not await _prologue():
		quit(1)
		return
	_expect(game.state == "play" and game.swarm.living == 60 and not game.unlocked.has(true), "Pierwsza fala w akademiku bez ekwipunku")
	var start: Vector3 = game.player.position
	_press(KEY_Q)
	await _hold(0.2)
	_expect(start.z - game.player.position.z > 2.5, "Unik w przód na początku biegu")
	_event(KEY_SHIFT, true)
	await _dash(0, 9, false, KEY_5)
	await _dash(0, 0)
	await _dash(-11, 0, false, KEY_6)
	_click()
	await _dash(-36, 0, false, KEY_2)
	_click()
	await _dash(-11, 0)
	await _dash(11, 0, false, KEY_7)
	await _dash(36, 0, false, KEY_8)
	await _dash(11, 0)
	await _dash(0, 0)
	await _dash(0, -11, true)
	_expect(not game.unlocked.has(false), "Osiem rodzajów broni z akademika")
	if not await _fight(1):
		quit(1)
		return
	await _escape_dorm()
	await _dash(-6,-19)
	await _dash(0,-11)
	_expect(game.player.position.z > -17, "Powrót do środka przed atakiem robaka")
	if not await _fight(2):
		quit(1)
		return
	_expect(game.dorm.panels.is_empty(), "Drugi wyłom zostawia dżdżownica")
	await _dash(0, -33)
	if not await _fight(3):
		quit(1)
		return
	var charges: int = game.charges
	var level: int = game.gear.sword_level
	var selected: int = game.slot
	var bullets := _bullets()
	await _leave()
	if not current_scene or not current_scene.checkpoint:
		_expect(false, "Przejście do wsi")
		quit(1)
		return
	game = current_scene
	_expect(game.life == 100 and game.swarm.living == 120 and game.wave == 3 and not game.props.exit_light.visible, "Czwarta fala we wsi")
	_expect(not game.unlocked.has(false) and game.slot == selected and game.charges == charges and game.gear.sword_level == level and bullets == _bullets(), "Sprzęt i naboje z akademika")
	await _look(Vector3(0, 10, 0), 0.35)
	await _hold(0.32)
	await _dash(0, 30)
	await _dash(19, 28, true)
	if not await _fight(4):
		quit(1)
		return
	await _dash(19, 12)
	await _dash(19, 30)
	await _dash(0, 31)
	if not await _fight(5):
		quit(1)
		return
	await _dash(0, 10, true)
	if not await _fight(6):
		quit(1)
		return
	await _dash(0,1)
	var before: int = game.checkpoint.score + game.defeated()
	await _leave()
	_event(KEY_SHIFT,false)
	game = current_scene
	if not game or game.state != "choose":
		_expect(false,"Brama wsi prowadzi do wyboru broni w stoczni")
		quit(1)
		return
	_expect(game.previous_score == before,"Wynik przeniesiony do stoczni")
	await _titan_run(0)
	await _hold(26.5)
	var result: String = game.state
	var total: int = game.previous_score + game.giants.defeated
	var time: float = game.previous_time + game.elapsed
	if not OS.get_cmdline_user_args().has("--film"):
		if await _enter(KEY_ENTER):
			_expect(game.scene_file_path == "res://prologue.tscn", "Po wygranej Enter rozpoczyna prolog")
			_press(KEY_ESCAPE)
			if await _enter(KEY_ENTER):
				_expect(not game.checkpoint and game.swarm.living == 60 and not game.unlocked.has(true), "Po pominięciu prologu zaczynamy bez sprzętu")
	print("WAVES: %s | seconds=%.2f | defeated=%d | failed=%d" % [result,time,total,failures])
	quit(int(failures != 0))

func _prologue() -> bool:
	await _hold(5.8)
	_expect(game.outside < 0 and game.watchers.is_empty(),"W kapsule czas do spotkania nie upływa")
	_event(KEY_W,true)
	await _hold(1.3)
	_event(KEY_W,false)
	await _look(game.Elders.POSITIONS[0]+Vector3.UP*30,2.5)
	await _look(game.Elders.POSITIONS[0]+Vector3.UP*16,2.9)
	await _look(Vector3(0,1.3,5),1.6)
	await _hold(2.0)
	await _look(game.Elders.POSITIONS[2]+Vector3.UP*22,2.0)
	await _look(game.Elders.POSITIONS[1]+Vector3.UP*30,2.7)
	await _look(Vector3(0,1.4,-12),2.9)
	await _hold(2.0)
	_expect(game.elders.is_visible_in_tree() and game.life == 100 and game.outside > 19 and game.outside < 20 and game.watchers.is_empty(),"Olbrzymy obserwują, ale do 20 sekund od wyjścia nikt nie podbiega")
	if not OS.get_cmdline_user_args().has("--film"):
		_press(KEY_ESCAPE)
		var clock: float = game.outside
		await _hold(1.1)
		_expect(game.outside == clock and game.watchers.is_empty(),"Pauza nie przyspiesza spotkania")
		_press(KEY_ESCAPE)
	await _hold(0.65)
	_expect(game.outside >= 20 and game.watchers.size() == 7,"Postacie za drzewami po 20 sekundach od wyjścia")
	var first: Vector3 = game.watchers[0].position
	await _hold(2.3)
	_expect(game.watchers[0].position.distance_to(first) > 0.45,"Pierwszy łowca wychyla się zza pnia")
	await _look(game.watchers[1].position+Vector3.UP*1.63,1.1)
	await _hold(0.75)
	await _look(game.watchers[0].position+Vector3.UP*1.63,1.4)
	await _hold(1.5)
	_expect(game.life == 100 and game.hurt == 0,"Obserwatorzy nie atakują")
	return await _enter(KEY_E)

func _bullets() -> Array:
	var result := []
	for slot in [game.Props.PISTOLS,game.Props.STAKE]:
		result.append(game.ammo[slot].magazine)
		result.append(game.ammo[slot].reserve)
	return result

func _escape_dorm() -> void:
	await _dash(0, -19)
	_expect(game.has_rune, "Podniesienie runy przy wyjściu")
	await _dash(-6, -19)
	await _look(Vector3(-6, 1.5, -22), 0.27)
	await _hold(0.17)
	_press(KEY_E)
	await _hold(0.24)
	_expect(game.dorm.panels.size() == 1, "Wyłom w zachodniej ścianie")
	await _dash(-6, -26)
	_expect(game.player.position.z < -24, "Ucieczka przez wyłom na podwórze")
	await _look(Vector3(-6, 9, -46), 0.36)
	await _hold(0.34)
	for tick in 160:
		for zombie in game.swarm.zombies:
			if not zombie.arrival or zombie.arrival.window == Vector3.ZERO:
				continue
			var window: Vector3 = zombie.arrival.window
			if zombie.position.y < window.y * 0.65:
				continue
			await _look(window - Vector3.UP, 0.29)
			await _hold(0.65)
			print("WAVES: window | t=%.2f | from=%s" % [game.elapsed, window])
			return
		await physics_frame
	_expect(false, "Kolejna grupa wychodzi z okien nad podwórzem")

func _ready_to_use(key: int) -> bool:
	var i := key - KEY_1
	return game.unlocked[i] and game.elapsed >= game.next_use[i]

func _shoot(aim: Vector3) -> void:
	var code := KEY_3
	if _ready_to_use(KEY_8) and game.ammo[game.Props.STAKE].magazine:
		code = KEY_8
	elif _ready_to_use(KEY_4) and game.ammo[3].magazine:
		code = KEY_4
	elif _ready_to_use(KEY_7):
		code = KEY_7
	_press(KEY_1 + game.hotbar.find(code-KEY_1))
	await _look(aim, 0.1)
	_click()
	await _hold(0.09)

func _fight(goal: int) -> bool:
	var start: int = game.previous
	var boss_seen := false
	var reached_roof := false
	for turn in 240:
		if game.state != "play":
			break
		if game.wave >= goal or game.props.exit_light.visible:
			if goal == 2:
				_expect(reached_roof and game.player.position.y < 1 and not game.roof,"Druga faza nad akademikiem, potem powrót do środka")
			var score: int = game.defeated()
			_expect(boss_seen and score - start >= [20, 35, 50, 55, 60, 70][goal-1], "Próg i boss fali %d" % goal)
			_expect(game.swarm.zombies.size() == [140, 240, 240, 260, 420, 420][goal-1], "Skład hordy po fali %d" % goal)
			print("WAVES: %d | t=%.2f | hp=%d | defeated=%d | living=%d" % [goal,game.elapsed,game.life,score,game.swarm.living])
			return true
		var eye: Vector3 = game.camera.global_position
		var best := INF
		var aim := Vector3.ZERO
		if game.roof and not reached_roof:
			reached_roof = true
			print("WAVES: roof | t=%.2f | hp=%d" % [game.elapsed,game.life])
			await _hold(1.35)
		for zombie in [] if game.roof else game.swarm.zombies:
			if zombie.dead or zombie.arrival:
				continue
			var point: Vector3 = zombie.position + Vector3.UP*1.25
			var gap := eye.distance_to(point)
			if gap < best and game.swarm.routes.clear(eye,point):
				aim = point
				best = gap
		var boss = game.hunt.boss
		if boss and not boss_seen:
			boss_seen = true
			print("WAVES: %s | t=%.2f | hp=%d" % [boss.title,game.elapsed,game.life])
		if best < 3.8 and _ready_to_use(KEY_6):
			_press(KEY_1 + game.hotbar.find(game.Props.FLAIL))
			_click()
			await _hold(0.14)
		elif best < 1.6 and game.charges:
			await _pulse()
		elif boss and boss.target().is_finite() and game.swarm.routes.clear(eye,boss.target()):
			await _shoot(boss.target())
		elif best < INF:
			var code := KEY_5
			if _ready_to_use(KEY_7) and (best > 8 or not _ready_to_use(KEY_5)):
				code = KEY_7
			elif not _ready_to_use(KEY_5):
				code = KEY_3
			_press(KEY_1 + game.hotbar.find(code-KEY_1))
			await _look(aim, 0.12)
			_click()
			await _hold(0.12)
		else:
			await _hold(0.2)
	_expect(false,"Nieukończona fala %d | %s | hp=%d | wynik=%d | cel=%s" % [goal,game.player.position,game.life,game.defeated(),game.waypoint])
	return false

func _leave() -> void:
	var gate: Vector3 = game.course.gate
	await _look(gate + Vector3.UP*1.62, 0.28)
	_event(KEY_W, true)
	for tick in 150:
		await physics_frame
		if game != current_scene or not is_instance_valid(game) or game.state != "play":
			break
	_event(KEY_W, false)
	await _hold(0.25)
