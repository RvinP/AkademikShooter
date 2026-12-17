extends "res://horde_replay.gd"

func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await _hold(1.0)
	_press(KEY_T)
	_press(KEY_I)
	if not await _enter(KEY_1) or not await _prologue() or not await _descent():
		quit(1)
		return
	_press(KEY_I)
	_expect(game.state == "play" and game.swarm.living == 60 and not game.immortal and game.unlocked.has(true), "Pierwsza fala z bronią ze szlaku, bez ochrony")
	_press(KEY_Q)
	await _hold(0.2)
	_event(KEY_SHIFT,true)
	await _dash(0,3,false,KEY_2)
	_expect(not game.unlocked.has(false), "Osiem rodzajów broni na szlaku")
	for wave in range(1,7):
		if wave == 2:
			await _dash(0,-8,true)
		if wave == 4:
			await _dash(0,-15)
		if wave == 5:
			await _dash(0,-23.5)
		if not await _fight(wave):
			quit(1)
			return
	var score: int = game.defeated()
	if not await _cross(game.Grotto.GATE):
		quit(1)
		return
	_event(KEY_SHIFT,false)
	_expect(not game.wings and game.score >= score,"Wylot jaskini przed przyznaniem lotu, wynik przeniesiony")
	await _ascent()
	var result: String = game.state
	var time: float = game.fight_time + game.elapsed
	var total: int = game.score
	_expect(result == "won", "Lądowanie pod zamkiem: %s" % game.player.position)
	if not OS.get_cmdline_user_args().has("--film") and result == "won":
		if await _enter(KEY_ENTER):
			_expect(game.scene_file_path == "res://ocean.tscn" and game.state == "play" and game.testing and not game.immortal, "Po lądowaniu Enter prowadzi na ocean bez ochrony")
			_press(KEY_ESCAPE)
			if await _enter(KEY_M) and await _siege():
				_expect(not game.testing and not game.checkpoint and game.swarm.living == 60 and not game.unlocked.has(true), "Po pominięciu obu tras zaczynamy bez sprzętu")
	print("WAVES: %s | seconds=%.2f | defeated=%d | failed=%d" % [result,time,total,failures])
	quit(int(failures != 0))

func _cross(point: Vector3) -> bool:
	await _look(point + Vector3.UP*1.62,0.52)
	_event(KEY_W,true)
	for tick in 780:
		await physics_frame
		if current_scene and current_scene != game:
			_event(KEY_W,false)
			game = current_scene
			await physics_frame
			return true
	_event(KEY_W,false)
	_expect(false,"Nie udało się przejść do następnej mapy: %s" % game.player.position)
	return false

func _ascent() -> void:
	var gate: Vector3 = game.Garden.LANDING
	_event(KEY_W,true)
	await _hold(2.15)
	_event(KEY_W,false)
	_expect(game.wings,"Lot dostępny przy wyjściu")
	await _hold(0.65)
	await _view(game.choir.position,"Na wyspie")
	await _look(gate+Vector3.UP*8,1.3)
	await _hold(1.2)
	print("WAVES: ascent | t=",game.elapsed)
	_event(KEY_W,true)
	_event(KEY_SPACE,true)
	for tick in 420:
		await physics_frame
		if game.player.position.y >= gate.y+8:
			break
	_event(KEY_SPACE,false)
	_event(KEY_W,false)
	var high: Vector3 = game.player.position
	_expect(high.y > gate.y,"Lot ponad krawędzią wyspy: %s" % high)
	await _view(Vector3(-83,83,-132),"Żałobnica")
	await _view(Vector3(88,84,-121),"Kołyska")
	await _look(gate,1.2)
	if not OS.get_cmdline_user_args().has("--film"):
		_press(KEY_ESCAPE)
		_event(KEY_CTRL,true)
		await _hold(0.4)
		_event(KEY_CTRL,false)
		_press(KEY_ESCAPE)
	_expect(game.player.position.distance_to(high) < 0.01,"Zawis i pauza w locie")
	_event(KEY_W,true)
	for tick in 390:
		await physics_frame
		if game.player.position.z <= gate.z+1:
			break
	_event(KEY_W,false)
	_expect(game.state == "play", "Przelot nad bramą jeszcze nie kończy gry")
	await _look(gate+Vector3(0,7,-12),0.7)
	_event(KEY_CTRL,true)
	await _hold(1.2)
	_event(KEY_CTRL,false)
	await _hold(1.8)

func _prologue() -> bool:
	await _hold(5.8)
	_expect(game.outside < 0 and game.watchers.is_empty(),"W kapsule czas do spotkania nie upływa")
	_event(KEY_W,true)
	await _hold(game.OPEN-5.8+1.05)
	_event(KEY_W,false)
	await _look(game.Elders.POSITIONS[0]+Vector3.UP*30,2.5)
	await _look(game.Elders.POSITIONS[0]+Vector3.UP*16,2.9)
	await _look(Vector3(0,1.3,5),1.6)
	await _hold(2.0)
	await _look(game.Elders.POSITIONS[2]+Vector3.UP*22,2.0)
	await _look(game.Elders.POSITIONS[1]+Vector3.UP*30,2.7)
	await _look(Vector3(0,1.4,-12),2.9)
	await _hold(2.0)
	_expect(game.elders.is_visible_in_tree() and game.outside > 19 and game.outside < 20 and game.watchers.is_empty(),"Olbrzymy są na miejscu przed wyjściem łowców")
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
	_expect(game.life == 100 and game.hurt == 0,"Nieśmiertelność chroni przed atakami w lesie")
	await _look(game.player.position+Vector3(0,16,-59),1.0)
	await _hold(15.1)
	return await _route(false)

func _descent() -> bool:
	_expect(game.scene_file_path == "res://descent.tscn" and game.immortal and not game.kit.hotbar.is_empty(),"Z lasu do podziemi z wyposażeniem")
	return await _route(true)

func _route(underground: bool) -> bool:
	_event(KEY_SHIFT,true)
	for i in game.Trail.BENDS.size():
		var point: Vector2 = game.Trail.BENDS[i]
		if not underground and i in [0,3,17]:
			var god: Vector3 = game.echoes.Gods.POSITIONS[[0,3,17].find(i)]
			var z := god.z+42
			if not await _stride(Vector3(game.Trail.road(z),0,z)):
				return false
			await _view(god+Vector3.UP*18,"Pradawny")
		if i in [2,8,14]:
			var town: Vector3 = game.Trail.TOWNS[(i-2)/6]
			if not await _stride(town + Vector3.BACK*16):
				return false
			await _view(town + Vector3(-11,1.8,0),"Obóz")
			await _hold(3.2)
		if i in [4,10]:
			var lake: Vector3 = game.Trail.LAKES[(i-4)/6]
			if not await _stride(Vector3(point.x,0,lake.z+10)):
				return false
			await _view(lake + Vector3.UP*2,"Jezioro")
			if i == 10:
				_expect(game.choir.visible and game.life == 100,"Chór wynurza się przy drugim jeziorze")
				await _view(game.choir.position,"Chór")
		if not underground and i in [5,11,15]:
			var elder: Vector3 = game.Elders.POSITIONS[3+[5,11,15].find(i)]
			var near_z := elder.z + 53
			if not await _stride(Vector3(game.Trail.road(near_z),0,near_z)):
				return false
			await _view(elder + Vector3.UP*31,"Olbrzym")
		if not await _stride(Vector3(point.x,0,point.y)):
			return false
	_event(KEY_SHIFT,false)
	_expect(game.elapsed > 230 and game.life == 100 and not game.kit.hotbar.is_empty(),"Cały szlak z ochroną i zebraną bronią")
	print("TRAIL: wejście | t=%.1f | pozycja=%s" % [game.elapsed,game.player.position])
	return await _cross(game.forest.Mouth.EXIT)

func _stride(to: Vector3) -> bool:
	await _look(to + Vector3.UP*1.62,0.65)
	_event(KEY_W,true)
	var steps := ceili(game.player.position.distance_to(to)*6.0)+30
	for tick in steps:
		await physics_frame
		if current_scene != game:
			break
		if game.player.position.distance_squared_to(to) < 0.1:
			_event(KEY_W,false)
			return true
	_event(KEY_W,false)
	_expect(false,"Nie udało się dobiec do %s z %s" % [to,game.player.position if current_scene==game else Vector3.ZERO])
	return false

func _view(at: Vector3, title: String) -> void:
	await _look(at,1.05)
	if title in ["Obóz","Olbrzym","Pradawny","Jezioro"]:
		_press(KEY_E)
	print("TRAIL: %s | t=%.1f | pozycja=%s" % [title,game.elapsed,game.player.position])
	await _hold(1.6)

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
	for turn in 240:
		if game.state != "play":
			break
		if game.wave >= goal or game.props.exit_light.visible:
			var score: int = game.defeated()
			_expect(boss_seen and score - start >= [20, 35, 50, 55, 60, 70][goal-1], "Próg i boss fali %d" % goal)
			_expect(game.swarm.zombies.size() == [140, 240, 360, 500, 660, 660][goal-1], "Skład hordy po fali %d" % goal)
			print("WAVES: %d | t=%.2f | hp=%d | defeated=%d | living=%d" % [goal,game.elapsed,game.life,score,game.swarm.living])
			return true
		var eye: Vector3 = game.camera.global_position
		var best := INF
		var aim := Vector3.ZERO
		for zombie in game.swarm.zombies:
			if zombie.dead:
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
		if aim != Vector3.ZERO and best < 10 and game.elapsed >= game.blood_ready:
			_press(KEY_G)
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
