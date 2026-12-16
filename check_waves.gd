extends "res://horde_replay.gd"

func _accessible() -> int:
	var routes = game.swarm.routes
	for item in game.props.drops:
		_expect(routes.distance[routes.cell(item.position)] >= 0, "Dojście do przedmiotu %s" % item.position)
	return routes.distance.size() - routes.distance.count(-1)

func _loss() -> bool:
	for tick in 2400:
		if game.state == "lost":
			return await _enter(KEY_ENTER)
		await physics_frame
	_expect(false, "Przegrana gracza, który stoi bezczynnie")
	return false

func _ring(count: int) -> void:
	var index := 0
	for zombie in game.swarm.zombies:
		if zombie.dead:
			continue
		var radius := 2.0 if index < count else 8.0
		zombie.position = Vector3(0,0,game.player.position.z - signf(game.player.position.z)*radius)
		index += 1
	game.charges += 1
	game._supernova()
	await physics_frame

func _camp_gate() -> void:
	game.player.position = game.course.gate
	game.player.velocity = Vector3.ZERO
	await physics_frame
	await _ring(20)
	var victim: Vector3 = game.swarm.zombies[60].position
	var hit: String = game.swarm.spark(victim + Vector3(0,1.63,0.3),Vector3.FORWARD)
	_expect(hit == "head" and game.bodies._remnants.back().start.distance_to(victim + Vector3.UP*1.63) < 0.6, "Pierwsze trafienie posiłków przy postaci")
	await _ring(35)
	await _ring(50)
	await _hold(0.1)
	_expect(current_scene == game and game.state == "play" and game.props.exit_light.visible and game.must_reenter, "Odblokowanie bramy pod graczem wymaga ponownego wejścia")

func _two_actions() -> void:
	await _ring(19)
	game.unlocked[5] = true
	_press(KEY_6)
	game.charges = 1
	game.swarm.zombies[19].position = game.player.position + Vector3.FORWARD*2
	game.swarm.zombies[20].position = game.player.position + Vector3.FORWARD*5
	_primary(true)
	await _pulse()
	_primary(false)
	_expect(game.previous == 20 and game.defeated() == 21, "Dzwon domyka falę, Supernowa liczy się do nowej w tej samej klatce")

func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	if not await _enter(KEY_N):
		quit(1)
		return
	var sprint := _accessible()
	_press(KEY_ESCAPE)
	if not await _enter(KEY_M) or not await _enter(KEY_F):
		quit(1)
		return
	var dorm := _accessible()
	_press(KEY_7)
	_expect(game.slot == 0 and not game.unlocked[6], "Blokada sprzętu przed zebraniem")
	_event(KEY_SHIFT, true)
	await _dash(0,0)
	await _dash(0,-19)
	await _dash(0,game.course.gate.z)
	_event(KEY_SHIFT, false)
	_expect(not game.checkpoint and game.state == "play" and not game.props.exit_light.visible and game.player.position.distance_to(game.course.gate) < game.REACH, "Bieg na skróty nie otwiera bramy")
	await _camp_gate()
	if not await _loss():
		quit(1)
		return
	_expect(game.wave == 0 and game.life == 100 and not game.unlocked.has(true) and not game.bars and not game.charges, "Porażka w akademiku zeruje sprzęt")
	await _ring(19)
	_expect(game.wave == 0 and game.swarm.living == 41, "Jeden przed progiem pierwszej fali")
	_press(KEY_ESCAPE)
	var time: float = game.elapsed
	var pos: Vector3 = game.swarm.zombies.back().position
	_click()
	await _hold(0.7)
	_expect(game.elapsed == time and game.swarm.zombies.back().position == pos and game.wave == 0 and game.swarm.living == 41, "Pauza przed zmianą fali")
	_press(KEY_ESCAPE)
	await _ring(4)
	_expect(game.wave == 1 and game.previous == 23 and game.swarm.living == 117, "Nadwyżka nie przechodzi na drugą falę, pozostali nadal żyją")
	await _ring(34)
	_expect(game.wave == 1 and game.swarm.living == 83, "Jeden przed progiem drugiej fali")
	await _ring(1)
	_expect(game.wave == 2 and game.swarm.living == 182, "Trzecia fala dodaje stu nieumarłych")
	await _ring(49)
	_expect(not game.props.exit_light.visible, "Jeszcze jeden przed otwarciem bramy")
	await _ring(1)
	_expect(game.props.exit_light.visible and game.swarm.living == 132 and game.state == "play", "Próg 50 odblokowuje wyjście, ale nie kończy gry")
	_event(KEY_SHIFT, true)
	_event(KEY_W, true)
	for tick in 420:
		await physics_frame
		if current_scene != game:
			break
	_event(KEY_W, false)
	_event(KEY_SHIFT, false)
	await _hold(0.15)
	game = current_scene
	if not game or not game.checkpoint:
		_expect(false, "Dotarcie na kampus")
		quit(1)
		return
	var plaza := _accessible()
	print("CHECK_WAVES: grid 0.75 m | N=%d | F dorm=%d | F plaza=%d" % [sprint,dorm,plaza])
	_expect(plaza > sprint and not game.unlocked[5] and game.unlocked[4], "Większy plac i wyposażenie wyłącznie z trasy głównej")
	var bars: int = game.bars
	var charges: int = game.charges
	_event(KEY_SHIFT, true)
	await _dash(0, 29)
	await _dash(-19, 28, false, KEY_6)
	_event(KEY_SHIFT, false)
	await _pulse()
	_expect(game.unlocked[5] and bars < game.bars and charges > game.charges, "Zmiany po punkcie kontrolnym")
	await _camp_gate()
	if not await _loss():
		quit(1)
		return
	_expect(game.checkpoint != null and game.life == 100 and not game.unlocked[5] and game.unlocked[4] and game.charges == charges and game.bars == bars and game.swarm.living == 60 and game.wave == 0, "Odtworzenie dokładnie stanu wejścia na kampus")
	_press(KEY_ESCAPE)
	if await _enter(KEY_M) and await _enter(KEY_F):
		_expect(not game.checkpoint and not game.unlocked.has(true) and not game.bars and not game.charges, "Porzucenie punktu kontrolnego w menu")
		await _two_actions()
	print("CHECK_WAVES: failed=%d" % failures)
	quit(int(failures != 0))
