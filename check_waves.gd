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
		if zombie.dead or zombie.arrival:
			continue
		var radius := 2.0 if index < count else 8.0
		zombie.position = Vector3(0,0,game.player.position.z - signf(game.player.position.z)*radius)
		index += 1
	game.charges += 1
	game._supernova()
	if game.hunt.boss:
		_beat_boss()
	await physics_frame

func _beat_boss() -> void:
	var hunt = game.hunt
	_expect(not game.props.exit_light.visible and hunt.health > 0, "Próg przywołał żywego bossa, nie otworzył bramy")
	for step in 480:
		if hunt.boss.target().is_finite():
			break
		hunt.boss.advance(1.0/60,game.player.position)
	var point: Vector3 = hunt.boss.target()
	if not point.is_finite():
		_expect(false, "Boss musi wyjść z ukrycia")
		return
	var before: int = hunt.health
	_expect(not hunt.strike(game.Props.PISTOLS,point+Vector3.BACK,Vector3.BACK) and hunt.health == before, "Strzał w drugą stronę nie rani bossa")
	var start: Vector3 = game.player.position
	var rooftop := false
	var worm: bool = game.wave == 1
	for n in 16:
		if not hunt.boss:
			break
		var aim: Vector3 = hunt.boss.target()
		var eye: Vector3 = game.camera.global_position
		if game.wave == 1:
			eye = aim + Vector3.BACK
		var phase_change: bool = worm and not rooftop and (hunt.health - 6)*2 <= hunt.maximum
		if phase_change:
			game.pulse = true
			game.swing = 0.9
		hunt.strike(game.Props.STAKE,eye,eye.direction_to(aim))
		if phase_change:
			_expect(not game.pulse and not game.swing,"Bez drugiego ataku po przeniesieniu na dach")
		if game.roof:
			if not rooftop and not game.unlocked[game.Props.HARPOON]:
				game.player.position += Vector3.FORWARD*4
				game._collect()
				_expect(game.unlocked[game.Props.HARPOON],"Na dachu bez amunicji można zdobyć kotwę")
			rooftop = true
			_expect(game.player.position.y == hunt.ROOF.y and hunt.health <= hunt.maximum/2 and not game.bodies.visible,"W drugiej fazie gracz walczy na dachu bez ataków przez strop")
	if worm:
		_expect(rooftop and not game.roof and game.player.position == start and game.bodies.visible,"Po robaku powrót z dachu w miejsce walki")
	_expect(not hunt.boss, "Śmierć bossa kończy falę")

func _camp_gate() -> void:
	game.player.position = game.course.gate
	game.player.velocity = Vector3.ZERO
	await physics_frame
	await _ring(55 if game.checkpoint else 20)
	var victim: Vector3 = game.swarm.zombies[120 if game.checkpoint else 60].position
	var hit: String = game.swarm.spark(victim + Vector3(0,1.63,0.3),Vector3.FORWARD)
	_expect(hit == "head" and game.bodies._remnants.back().start.distance_to(victim + Vector3.UP*1.63) < 0.6, "Pierwsze trafienie posiłków przy postaci")
	await _ring(60 if game.checkpoint else 35)
	await _ring(70 if game.checkpoint else 50)
	await _hold(0.1)
	_expect(current_scene == game and game.state == "play" and game.props.exit_light.visible and game.must_reenter, "Odblokowanie bramy pod graczem wymaga ponownego wejścia")

func _two_actions() -> void:
	await _ring(19)
	game._pickup(game.Props.PISTOLS)
	_press(KEY_1 + game.hotbar.find(game.Props.PISTOLS))
	game.charges = 1
	game.swarm.zombies[19].position = game.player.position + Vector3.FORWARD*7
	game.swarm.zombies[20].position = game.player.position + Vector3.RIGHT*2
	_primary(true)
	await _pulse()
	_primary(false)
	_expect(game.swarm.zombies[19].dead and game.swarm.zombies[20].dead and game.hunt.boss and game.wave == 0 and game.defeated() == 21, "Strzał poza zasięg Supernowej i wybuch w tej samej klatce przywołują tylko jednego bossa")
	_press(KEY_ESCAPE)
	var target: Vector3 = game.hunt.boss.target()
	var hp: int = game.hunt.health
	_click()
	await _hold(0.75)
	_expect(game.hunt.boss.target() == target and game.hunt.health == hp, "Pauza zatrzymuje walkę z bossem")
	_press(KEY_ESCAPE)
	_beat_boss()
	_expect(game.previous == 21 and game.wave == 1, "Nadwyżka z walki nie przechodzi do następnej fali")

func _gun_line() -> void:
	game._pickup(game.Props.PISTOLS)
	game._pickup(game.Props.STAKE)
	game.hunt.summon(1,18,game.player.position,Vector3.FORWARD,game.dorm)
	var boss: Vector3 = game.hunt.boss.target()
	var eye: Vector3 = game.camera.global_position
	var ray := eye.direction_to(boss)
	game.player.rotation.y = atan2(-ray.x,-ray.z)
	game.camera.rotation.x = asin(ray.y)
	for zombie in game.swarm.zombies:
		zombie.position = Vector3(11,0,16)
	var front = game.swarm.zombies[0]
	var next = game.swarm.zombies[1]
	front.position = eye + ray*2.0 - Vector3.UP*1.63
	next.position = eye + ray*3.2 - Vector3.UP*1.63
	game._contact(game.Props.PISTOLS)
	_expect(front.dead and not next.dead and game.hunt.health == 18,"Pistolet zatrzymuje się na pierwszym celu przed rzeźnikiem")
	game._contact(game.Props.STAKE)
	_expect(next.dead and game.hunt.health == 12,"Gwoździarka przebija przeciwnika i rani rzeźnika")

func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	if not await _siege():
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
	_expect(game.wave == 0 and game.life == 100 and not game.unlocked.has(true) and not game.gear.sword_level and not game.charges, "Porażka w akademiku zeruje sprzęt")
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
	_expect(game.props.exit_light.visible and game.swarm.living == 132 and game.state == "play", "Trzeci boss odblokowuje wyjście, ale nie kończy gry")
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
		_expect(false, "Dotarcie do wsi")
		quit(1)
		return
	var village := _accessible()
	print("CHECK_WAVES: grid 0.75 m | dorm=%d | village=%d" % [dorm,village])
	_expect(village > 3600 and not game.unlocked[5] and game.unlocked[4], "Co najmniej 2000 m² grywalnej wsi i wyposażenie wyłącznie z trasy głównej")
	var level: int = game.gear.sword_level
	var charges: int = game.charges
	_event(KEY_SHIFT, true)
	await _dash(0, 29)
	await _dash(-19, 28, false, KEY_6)
	_event(KEY_SHIFT, false)
	await _pulse()
	_expect(game.unlocked[5] and level < game.gear.sword_level and charges > game.charges, "Zmiany po punkcie kontrolnym")
	await _camp_gate()
	if not await _loss():
		quit(1)
		return
	_expect(game.checkpoint != null and game.life == 100 and not game.unlocked[5] and game.unlocked[4] and game.charges == charges and game.gear.sword_level == level and game.swarm.living == 120 and game.wave == 3 and not game.props.exit_light.visible, "Porażka we wsi przywraca czwartą falę i zamyka wyjście do stoczni")
	_press(KEY_ESCAPE)
	if await _enter(KEY_M) and await _siege():
		_expect(not game.checkpoint and not game.unlocked.has(true) and not game.gear.sword_level and not game.charges, "Porzucenie punktu kontrolnego w menu")
		await _two_actions()
		change_scene_to_file("res://waves.tscn")
		await scene_changed
		game = current_scene
		_gun_line()
	print("CHECK_WAVES: failed=%d" % failures)
	quit(int(failures != 0))
