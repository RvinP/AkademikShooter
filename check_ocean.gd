extends "res://horde_replay.gd"

func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await _hold(0.2)
	_press(KEY_T)
	if not await _enter(KEY_5):
		quit(1)
		return
	_expect(game.testing and not game.immortal and not game.deep,"Start na falach bez ochrony")
	await _miss()
	for underwater in [false,true]:
		if not await _retry(underwater):
			quit(1)
			return
		if underwater:
			await _swim()
		if not await _fight():
			quit(1)
			return
	_expect(game.state == "won" and game.life > 0,"Koniec dopiero po pokonaniu obu bestii")
	if await _enter(KEY_ENTER):
		_expect(not game.deep and game.life == 100 and game.stage.health == game.stage.maximum,"Powtórka po zwycięstwie od pierwszej walki")
		_press(KEY_ESCAPE)
		if await _enter(KEY_M):
			_expect(game.state == "title","Wyjście z oceanu do menu")
	print("OCEAN: failed=",failures)
	quit(int(failures != 0))

func _miss() -> void:
	for tick in 360:
		if game.stage.vulnerable:
			break
		await physics_frame
	await _look(game.camera.global_position + Vector3(0,4,-2),0.12)
	_click()
	await _hold(0.1)
	_expect(game.reload_left > 0 and game.stage.health == game.stage.maximum,"Pudło zużywa strzał, nie rani bestii")
	_press(KEY_ESCAPE)
	var frame: Vector3 = game.camera.global_position
	var cooldown: float = game.reload_left
	var target: Vector3 = game.stage.aim
	_event(KEY_D,true)
	await _hold(1.1)
	_event(KEY_D,false)
	_expect(game.state == "pause" and frame == game.camera.global_position and target == game.stage.aim and cooldown == game.reload_left,"Pauza zatrzymuje fale, potwora i przeładowanie")
	_press(KEY_ESCAPE)

func _retry(underwater: bool) -> bool:
	_expect(game.deep == underwater and game.life == 100,"Pełne zdrowie przy wejściu do starcia")
	_press(KEY_I)
	await _hold(7.5)
	_expect(game.immortal and game.life == 100,"Ochrona zatrzymuje obrażenia")
	_press(KEY_I)
	for tick in 1800:
		await physics_frame
		if game.state == "lost":
			break
	if game.state != "lost" or game.life != 0:
		_expect(false,"Bez uników bestia zabija gracza")
		return false
	if not await _enter(KEY_ENTER):
		return false
	_expect(game.deep == underwater and game.testing and not game.immortal and game.life == 100 and game.stage.health == game.stage.maximum,"Powrót do początku właściwego starcia")
	return true

func _swim() -> void:
	var depth: float = game.camera.global_position.y
	_event(KEY_SPACE,true)
	await _hold(0.2)
	_press(KEY_ESCAPE)
	var paused: float = game.camera.global_position.y
	_expect(paused > depth + 1,"Wynurzanie")
	await _hold(0.2)
	_expect(game.state == "pause" and game.camera.global_position.y == paused,"Pauza zatrzymuje wynurzanie")
	_press(KEY_ESCAPE)
	await _hold(0.25)
	_event(KEY_SPACE,false)
	_expect(game.camera.global_position.y > paused + 1,"Trzymana spacja wznawia wynurzanie po pauzie")
	_event(KEY_CTRL,true)
	await _hold(0.9)
	_event(KEY_CTRL,false)
	_expect(game.camera.global_position.y < depth - 1,"Nurkowanie")

func _fight() -> bool:
	var underwater: bool = game.deep
	var dodge := 0
	var dodges := 0
	var life: int = game.life
	var hits := 0
	for tick in 2100:
		await physics_frame
		if game.stage.health <= 0 or game.state != "play":
			break
		if game.stage.danger > 0 and not dodge:
			life = game.life
			if dodges == 0:
				dodge = KEY_Q
				_press(KEY_Q)
			else:
				dodge = KEY_D if game.player.position.x <= 0 else KEY_A
				_event(dodge,true)
		elif dodge and game.stage.danger == 0:
			if dodge != KEY_Q:
				_event(dodge,false)
			dodge = 0
			dodges += 1
			_expect(game.life == life,"Odejście od wskazanego miejsca chroni przed ciosem")
		if not dodges or not game.stage.vulnerable or game.reload_left > 0:
			continue
		var health: int = game.stage.health
		await _look(game.stage.aim,1.0/60)
		_click()
		await physics_frame
		if game.stage.health < health:
			hits += 1
			_click()
			var after: int = game.stage.health
			await physics_frame
			_expect(game.stage.health == after,"Szybkie drugie kliknięcie nie omija przeładowania")
	if dodge and dodge != KEY_Q:
		_event(dodge,false)
	print("OCEAN: deep=%s hits=%d dodges=%d life=%d" % [underwater,hits,dodges,game.life])
	if game.stage.health > 0 or hits < 2 or game.immortal:
		_expect(false,"Zwycięstwo z harpunem bez nieśmiertelności")
		return false
	_press(KEY_ESCAPE)
	var left: float = game.transition
	await _hold(0.4)
	_expect(left > 0 and game.transition == left,"Pauza zatrzymuje zatonięcie")
	_press(KEY_ESCAPE)
	for tick in 240:
		await physics_frame
		if game.deep != underwater or game.state == "won":
			return true
	_expect(false,"Po zatonięciu następuje kolejna faza lub zwycięstwo")
	return false
