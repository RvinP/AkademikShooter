extends "res://check_waves.gd"

func _walk_for(key: int, seconds: float) -> void:
	_event(key, true)
	await _hold(seconds)
	_event(key, false)

func _crossings() -> void:
	var inside := Vector3(-6,0,-19)
	var outside := Vector3(-6,0,-25)
	var routes = game.swarm.routes
	game.player.position = inside
	_press(KEY_E)
	await _walk_for(KEY_W,0.65)
	_expect(not game.has_rune and game.dorm.panels.size() == 2 and game.player.position.z > -22 and game.player.position.z < -21, "Bez runy ściana zatrzymuje gracza")
	_expect(not routes.clear(inside + Vector3.UP,outside + Vector3.UP), "Cała ściana zasłania podwórze")
	game.player.position = Vector3(0,0,-15)
	await _walk_for(KEY_W,1.5)
	_expect(current_scene == game and game.player.position.z < -24 and not game.props.exit_light.visible, "Otwarte przejście na podwórze od pierwszej fali")
	_expect(game.has_rune and not game.dorm.rune.visible, "Podniesienie runy w biegu")
	await _walk_for(KEY_S,0.8)
	_expect(game.player.position.z > -20 and game.dorm.panels.size() == 2, "Powrót głównym przejściem")
	game.player.position = Vector3(-6,0,-16)
	_press(KEY_E)
	await physics_frame
	_expect(game.dorm.panels.size() == 2, "Runa nie działa z daleka")
	game.player.position = inside
	var blocker: StaticBody3D = game.dorm._solid(Vector3(-6,1.5,-20.5),Vector3(2,3,0.15))
	await physics_frame
	_press(KEY_E)
	await physics_frame
	_expect(game.dorm.panels.size() == 2, "Runa nie przenika przeszkód")
	blocker.free()
	_press(KEY_E)
	_press(KEY_ESCAPE)
	_press(KEY_E)
	await _hold(0.1)
	_press(KEY_ESCAPE)
	await physics_frame
	_expect(game.dorm.panels.size() == 2, "Pauza kasuje E i nie przyjmuje nowego użycia")
	var strafe := InputEventKey.new()
	strafe.physical_keycode = KEY_D
	strafe.keycode = KEY_E
	strafe.pressed = true
	root.push_input(strafe,true)
	await physics_frame
	_expect(game.dorm.panels.size() == 2, "Fizyczne D na układzie Dvoraka nie aktywuje runy")
	_event(KEY_E,true)
	await physics_frame
	_expect(game.dorm.panels.size() == 1 and routes.clear(inside + Vector3.UP,outside + Vector3.UP), "Rozbicie odsłania skrót także dla hordy")
	await _walk_for(KEY_W,0.8)
	_expect(game.player.position.z < -23, "Przejście przez wyłom na podwórze")
	await _walk_for(KEY_S,0.8)
	_expect(game.player.position.z > -20, "Powrót przez ten sam wyłom")
	game.player.position = Vector3(6,0,-25)
	game.player.rotation.y = PI
	await physics_frame
	_expect(game.dorm.panels.size() == 1, "Przytrzymanie E nie rozbija kolejnej ściany")
	_event(KEY_E,false)
	_press(KEY_E)
	await _walk_for(KEY_W,0.8)
	_expect(game.dorm.panels.is_empty() and game.player.position.z > -21, "Drugi wyłom od podwórza tą samą runą")

func _falling() -> Array:
	var airborne := []
	var windows := []
	for zombie in game.swarm.zombies:
		if zombie.arrival and zombie.arrival.window != Vector3.ZERO:
			var window: Vector3 = zombie.arrival.window
			_expect(window in game.dorm.windows and window not in windows, "Osobne otwarte okno dla każdego skoku")
			windows.append(window)
			airborne.append(zombie)
	return airborne

func _out_of_play(zombie) -> void:
	var eye: Vector3 = zombie.position + Vector3(0,1.63,0.4)
	game.swarm.spark(eye,Vector3.FORWARD)
	game.swarm.slash(eye,Vector3.FORWARD)
	game.swarm.strike(eye,Vector3.FORWARD,true)
	game.swarm.use(game.Props.FLAIL,eye,Vector3.FORWARD,0)
	_expect(not zombie.dead and zombie.head, "Nie można trafić przed lądowaniem")

func _streams() -> void:
	var swarm = game.swarm
	var center := Vector3(0,0,-33)
	game.player.position = center
	await _ring(20)
	var pair := _falling()
	_expect(pair.size() == 2 and swarm.living == 120 and game.defeated() == 20, "Para w oknach drugiej fali bez darmowych punktów")
	if pair.is_empty():
		return
	var first = pair[0]
	var start: Vector3 = first.position
	var window: Vector3 = game.dorm.windows[0]
	_expect(start.distance_to(window) < 0.2 and start.y > 3, "Skok z piętra")
	_press(KEY_ESCAPE)
	await _hold(0.8)
	_expect(first.position == start and _falling().size() == 2, "Pauza zamraża spadanie")
	_press(KEY_ESCAPE)
	await _hold(0.4)
	game.player.position = center
	await _ring(35)
	_expect(_falling().size() == 5 and swarm.living == 185 and game.defeated() == 55, "Trójka dołącza do pary w locie bez podmiany fal")
	_expect(first.position.y > 0 and first.position.y < start.y and first.position.x > start.x, "Lot w stronę podwórza")
	for zombie in swarm.zombies:
		if not zombie.arrival and not zombie.dead:
			zombie.position = center
	var landing := Vector3(window.x + 1.8,0,window.z)
	var waiting = swarm.zombies.back()
	waiting.position = landing
	game.player.position = landing
	var health: int = game.life
	_out_of_play(waiting)
	_out_of_play(first)
	await _hold(0.5)
	_expect(first.position.y > 0 and game.life == health and waiting.position == landing and game.defeated() == 55, "Przed lądowaniem nie ma ataku ani pościgu")
	await _hold(0.2)
	_expect(not first.arrival and first.position.y == 0 and first.position.distance_to(landing) < 1.1 and first.cooldown > 0 and game.life == health, "Pierwszy cios po lądowaniu trafia w ochronę po zejściu z dachu")
	await _hold(1.05)
	_expect(game.life < health and first.cooldown > 0, "Po wygaśnięciu ochrony ten sam zombie zadaje obrażenia")
	swarm.spark(first.position + Vector3(0,1.63,0.4),Vector3.FORWARD)
	_expect(first.dead and game.defeated() == 56, "Punkt za trafienie po lądowaniu")
	await _hold(0.65)
	_expect(_falling().size() == 5, "Kolejne grupy wyskakują w różnym tempie")

func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	if await _siege():
		_expect(game.swarm.deployed == 60 and game.swarm.living == 60, "Cała pierwsza fala rusza od razu")
		await _crossings()
		await _streams()
		game._hurt(100)
		if await _enter(KEY_ENTER):
			_expect(not game.has_rune and game.dorm.rune.visible and game.dorm.panels.size() == 2, "Restart przywraca runę i ściany")
			await _hold(1.0)
			_expect(game.swarm.zombies.size() == 60 and _falling().is_empty() and not game.defeated(), "Restart nie przenosi posiłków ani wyniku")
	print("CHECK_COURT: failed=%d" % failures)
	quit(int(failures != 0))
