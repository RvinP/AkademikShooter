extends "res://horde_replay.gd"

var last_score := 0

func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await _hold(1.0)
	if not await _enter(KEY_F):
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
	if not await _fight(1):
		quit(1)
		return
	await _dash(-11, 0, false, KEY_6)
	_click()
	await _hold(0.35)
	await _dash(11, 0, false, KEY_7)
	await _dash(0, 0)
	await _dash(0, -11, true)
	await _escape_dorm()
	if not await _fight(2):
		quit(1)
		return
	await _dash(0, -33)
	if not await _fight(3):
		quit(1)
		return
	_expect(not game.unlocked.has(false), "Siedem rodzajów sprzętu z akademika")
	var charges: int = game.charges
	var bars: int = game.bars
	var selected: int = game.slot
	await _leave()
	if not current_scene or not current_scene.checkpoint:
		_expect(false, "Przejście na kampus")
		quit(1)
		return
	game = current_scene
	last_score = 0
	_expect(game.life == 100 and game.swarm.living == 60 and game.wave == 0 and not game.props.exit_light.visible, "Nowe fale na kampusie")
	_expect(not game.unlocked.has(false) and game.slot == selected and game.charges == charges and game.bars == bars, "Sprzęt i zapas z akademika")
	await _look(Vector3(0, 10, 0), 0.35)
	await _hold(0.32)
	await _dash(0, 30)
	await _dash(19, 28, true)
	if not await _fight(1):
		quit(1)
		return
	await _dash(19, 12)
	await _dash(19, 30)
	await _dash(0, 31)
	if not await _fight(2):
		quit(1)
		return
	await _dash(0, 10, true)
	if not await _fight(3):
		quit(1)
		return
	await _dash(0, 1)
	await _leave()
	_event(KEY_SHIFT, false)
	await _hold(1.7)
	var result: String = game.state
	_expect(result == "won" and game.life > 0, "Ucieczka z kampusu po sześciu falach")
	var total: int = game.checkpoint.score + game.defeated()
	var time: float = game.checkpoint.time + game.elapsed
	if not OS.get_cmdline_user_args().has("--film"):
		if await _enter(KEY_ENTER):
			_expect(not game.checkpoint and game.swarm.living == 60 and not game.unlocked.has(true), "Po wygranej Enter zaczyna w akademiku bez sprzętu")
	print("WAVES: %s | seconds=%.2f | defeated=%d | failed=%d" % [result,time,total,failures])
	quit(int(failures != 0))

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
	await _watch_windows()
	print("WAVES: courtyard | t=%.2f | hp=%d | position=%s" % [game.elapsed, game.life, game.player.position])

func _watch_windows() -> void:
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

func _fight(goal: int) -> bool:
	var thresholds := [20, 35, 50]
	for turn in 110:
		if game.state != "play":
			break
		if game.wave >= goal or game.props.exit_light.visible:
			var score: int = game.defeated()
			_expect(score - last_score >= thresholds[goal-1], "Wymagany wynik fali %d" % goal)
			last_score = score
			_expect(game.swarm.zombies.size() == (140 if goal == 1 else 240), "Liczba przywołanych po fali %d" % goal)
			print("WAVES: %s %d | t=%.2f | hp=%d | defeated=%d | living=%d" % ["PG" if game.checkpoint else "DS",goal,game.elapsed,game.life,score,game.swarm.living])
			return true
		var eye: Vector3 = game.camera.global_position
		var best := INF
		var aim := Vector3.ZERO
		for zombie in game.swarm.zombies:
			if zombie.dead or zombie.arrival:
				continue
			var point: Vector3 = zombie.position + Vector3.UP*1.25
			var gap := eye.distance_to(point)
			if gap < best and game.swarm.routes.clear(eye,point):
				aim = point
				best = gap
		if best == INF:
			await _hold(0.2)
			continue
		var code := KEY_5
		if best < 3.6 and game.unlocked[5] and game.elapsed >= game.next_use[5]:
			code = KEY_6
		elif game.unlocked[6] and game.elapsed >= game.next_use[6] and (best > 8 or game.elapsed < game.next_use[4]):
			code = KEY_7
		_press(code)
		await _look(aim, 0.19)
		if best < 2 and game.charges and game.elapsed < game.next_use[game.slot]:
			await _pulse()
		else:
			_click()
		await _hold(0.19)
	_expect(false,"Nieukończona fala %d | %s | hp=%d | wynik=%d" % [goal,game.player.position,game.life,game.defeated()])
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
