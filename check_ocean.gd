extends "res://horde_replay.gd"

const Keys = preload("res://bindings.gd")

var frames := OS.get_cmdline_user_args().has("--frames")
var saved_frames := 0
var skip_loot := OS.get_cmdline_user_args().has("--skip-loot")
var smite := OS.get_cmdline_user_args().has("--smite")
var cooldowns: Array[float] = [0.0,0.0,0.0,0.0]

func _frame(label: String) -> void:
	if not frames:
		return
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	var path := "res://.ai/ocean-%s.png" % label
	if image == null or image.is_empty() or image.save_png(path) != OK:
		_expect(false,"Zapis klatki: " + path)
		return
	saved_frames += 1

func _run() -> void:
	if frames and (DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.ai")) != OK):
		push_error("--frames wymaga renderowania z grafiką i zapisu do .ai/")
		quit(1)
		return
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await _hold(0.2)
	_press(KEY_T)
	if not await _enter(KEY_5):
		quit(1)
		return
	_expect(game.testing and not game.immortal and not game.smite and not game.deep,"Start na falach bez ochrony i superstrzału")
	if smite:
		await _enable_smite()
	_press(KEY_4)
	_expect(game.weapon == 0 and game.inventory == [0],"Nie można wybrać niezdobytej lancy")
	await _miss()
	for encounter in 6:
		_expect(game.encounter == encounter and game.deep == (encounter > 0) and game.life == 100,"Wejście do starcia %d z pełnym zdrowiem" % (encounter+1))
		if not skip_loot and encounter in [0,1,3]:
			if not await _retry(encounter):
				quit(1)
				return
		if encounter == 1:
			await _swim()
		if not await _fight(encounter) or not await _dive(encounter+1):
			quit(1)
			return
	if not skip_loot:
		_expect(cooldowns[2] < cooldowns[0] and cooldowns[0] < cooldowns[1] and cooldowns[1] < cooldowns[3],"Impuls strzela szybciej od harpuna, rozrzutnik wolniej, lanca najwolniej")
	_expect(game.state == "won" and game.life > 0 and not game.immortal,"Zwycięstwo dopiero po odkryciu dna")
	if await _enter(KEY_ENTER):
		_expect(not game.deep and game.encounter == 0 and game.life == 100 and game.stage.health == game.stage.maximum and game.inventory == [0] and game.weapon == 0,"Powtórka po zwycięstwie od pierwszej walki z samym harpunem")
		if smite:
			await _look(game.stage.aim,1.0/60)
			_click()
			await physics_frame
			_expect(game.smite and game.stage.health == 0 and game.transition > 0,"Po powtórzeniu oceanu jeden strzał pokonuje zdrowego Lewiatana")
		_press(KEY_ESCAPE)
		if await _enter(KEY_M):
			_expect(game.state == "title","Wyjście z oceanu do menu")
			if smite:
				await _disabled_smite()
	if frames:
		var expected := (20 if skip_loot else 28) + (2 if smite else 0)
		_expect(saved_frames == expected,"Niepełny zapis trasy: %d klatek" % saved_frames)
	print("OCEAN: failed=",failures)
	quit(int(failures != 0))

func _enable_smite() -> void:
	await _look(game.stage.aim,0.12)
	_frame("smite-off")
	_press(KEY_B)
	await _hold(0.1)
	_frame("smite-on")
	_expect(game.smite and not game.immortal and game.reload_left == 0,"B włącza superstrzał bez ochrony i bez oddania strzału")
	_press(KEY_ESCAPE)
	_press(KEY_B)
	_click()
	await _hold(0.1)
	_expect(game.state == "pause" and game.smite and game.reload_left == 0,"Pauza blokuje B i strzelanie")
	_press(KEY_ESCAPE)
	await physics_frame
	_expect(game.stage.health == game.stage.maximum and game.reload_left == 0,"Po pauzie nie pada zaległy strzał")

func _disabled_smite() -> void:
	_press(KEY_T)
	if await _enter(KEY_5):
		_expect(game.testing and not game.smite,"Powrót przez menu wyłącza superstrzał")
	change_scene_to_file("res://ocean.tscn")
	await scene_changed
	game = current_scene
	_press(KEY_B)
	await _look(game.stage.aim,1.0/60)
	_click()
	await physics_frame
	_expect(not game.testing and not game.smite and game.stage.health == game.stage.maximum-1,"Poza testem B nie zmienia obrażeń harpuna")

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

func _retry(encounter: int) -> bool:
	var inventory: Array = game.inventory.duplicate()
	var weapon: int = game.weapon
	if encounter == 3:
		_press(KEY_1)
		_expect(game.weapon == 0 and weapon == 3,"Przed porażką odkładam zebraną lancę")
		await _suffocate()
	else:
		_press(KEY_I)
		await _hold(7.5)
		_expect(game.immortal and game.life == 100 and not game.leaking and game.smite == smite,"Ochrona zatrzymuje obrażenia i wyciek bez zmiany superstrzału")
		_press(KEY_I)
		if encounter == 1:
			await _repair()
		for tick in 1800:
			await physics_frame
			if game.state == "lost":
				break
		_expect(game.air > 0,"Bez uników zabija cios, a nie brak tlenu")
	if game.state != "lost" or game.life != 0:
		_expect(false,"Brak porażki w starciu %d: życie=%d stan=%s nieśmiertelność=%s" % [encounter+1,game.life,game.state,game.immortal])
		return false
	if not await _enter(KEY_ENTER):
		return false
	_expect(game.encounter == encounter and not game.crossing and game.deep == (encounter > 0) and game.testing and not game.immortal and game.life == 100 and game.stage.health == game.stage.maximum,"Powrót do początku właściwego starcia")
	_expect(not game.leaking and game.air == 100 and game.inventory == inventory and game.weapon == weapon,"Pełny zbiornik i sprzęt trzymany na początku walki")
	print("OCEAN: retry=",encounter+1," inventory=",game.inventory," weapon=",game.weapon)
	return true

func _leak() -> void:
	var life: int = game.life
	for tick in 600:
		await physics_frame
		if game.leaking or game.state != "play":
			break
	_expect(game.state == "play" and game.leaking and game.life < life,"Cios rozszczelnia skafander")

func _repair() -> void:
	await _leak()
	_event(KEY_R,true)
	await _hold(0.7)
	_click()
	await physics_frame
	var air: float = game.air
	var patch: float = game.patch
	_expect(air < 100 and patch > 0 and patch < 1 and game.reload_left == 0,"Podczas naprawy ucieka tlen i nie można strzelać")
	_frame("seal")
	await _hold(0.1)
	_press(KEY_ESCAPE)
	var paused: float = game.patch
	var tank: float = game.air
	await _hold(0.5)
	_expect(game.state == "pause" and game.patch == paused and game.air == tank,"Pauza zatrzymuje naprawę i wyciek")
	_press(KEY_ESCAPE)
	await _hold(1.5)
	_event(KEY_R,false)
	_expect(not game.leaking and game.air == 100 and game.stage.health == game.stage.maximum,"Przytrzymanie R uszczelnia skafander i uzupełnia powietrze")
	await _leak()
	var point: Vector3 = game.canister.global_position
	await _look(point,0.2)
	_expect(game.canister.is_visible_in_tree() and game.camera.is_position_in_frustum(point),"Zapasowy zbiornik jest widoczny")
	_frame("tank")
	await _travel(point)
	_expect(not game.canister.visible and not game.leaking and game.air == 100,"Dopłynięcie do zbiornika zużywa go i zatrzymuje drugi wyciek")

func _suffocate() -> void:
	await _leak()
	var life: int = game.life
	var dodging := false
	for tick in 1800:
		if game.state != "play":
			break
		if game.stage.danger > 0 and not dodging:
			_press(KEY_Q)
		dodging = game.stage.danger > 0
		await physics_frame
		if game.life != life:
			break
	_expect(life > 0 and game.air == 0 and game.state == "lost","Mimo uników wyciek zabija po wyczerpaniu tlenu")
	print("OCEAN: air=",game.air," hp before loss=",life)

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

func _evade(encounter: int, first: bool) -> void:
	var life: int = game.life
	var eye: Vector3 = game.camera.global_position
	var key := KEY_D if eye.x <= 0 else KEY_A
	if first and encounter < 2:
		_press(KEY_Q)
		key = KEY_NONE
	elif encounter == 2:
		key = KEY_CTRL if eye.y > 3 else KEY_SPACE
	elif skip_loot and first and encounter in [3,4]:
		await _look(eye + Vector3.LEFT*signf(eye.x),1.0/60)
		var course: String = game.hud.escape_course()
		key = KEY_NONE
		for option: Key in [KEY_W,KEY_S]:
			if course == Keys.label(option):
				key = option
		_expect(key != KEY_NONE,"Wskazówka po obrocie w starciu %d: %s" % [encounter+1,course])
	elif encounter == 5:
		await _look(eye + Vector3.FORWARD,1.0/60)
		key = KEY_D if eye.x < game.stage.gap_x else KEY_A
	if key:
		_event(key,true)
	for tick in 240:
		if game.stage.danger == 0 or game.state != "play":
			break
		if encounter == 5 and key and absf(game.camera.global_position.x-game.stage.gap_x) < 0.4:
			_event(key,false)
			key = KEY_NONE
		if first and tick == 36:
			_frame("%d-attack" % (encounter+1))
		await physics_frame
	if key:
		_event(key,false)
	_expect(game.stage.danger == 0 and game.life == life,"Unik chroni przed ciosem w starciu %d" % (encounter+1))

func _fight(encounter: int) -> bool:
	var kind := 0 if skip_loot else mini(encounter,3)
	_expect(game.weapon == kind and game.inventory == range(kind+1),"Broń z wraku gotowa na kolejną walkę")
	await _look(game.stage.aim,0.15)
	_frame("%d-open" % (encounter+1))
	if smite:
		_expect(game.smite and not game.immortal,"Superstrzał pozostaje aktywny w starciu %d" % (encounter+1))
		if encounter == 2:
			_click()
			await physics_frame
			_expect(not game.stage.vulnerable and game.reload_left > 0 and game.stage.health == game.stage.maximum,"Superstrzał nie przebija zamkniętego pyska")
		_press(KEY_B)
		_expect(not game.smite,"Drugie B wyłącza superstrzał")
	if skip_loot and encounter in [3,4]:
		var side := KEY_D if encounter == 3 else KEY_A
		await _look(game.camera.global_position + Vector3.FORWARD,1.0/60)
		_event(KEY_SHIFT,true)
		_event(side,true)
		await _hold(2.5)
		_event(side,false)
		_event(KEY_SHIFT,false)
		_expect(absf(game.camera.global_position.x) > 28,"Przed ostrzeżeniem dopływam do brzegu areny")
	if encounter == 3 and not skip_loot:
		await _leak()
	var dodges := 0
	var hits := 0
	var start := Engine.get_physics_frames()
	while Engine.get_physics_frames() - start < 5400:
		await physics_frame
		if game.stage.health <= 0 or game.state != "play":
			break
		if game.stage.danger > 0:
			await _evade(encounter,dodges == 0)
			dodges += 1
			continue
		if (not dodges and not game.leaking) or not game.stage.vulnerable or game.reload_left > 0:
			continue
		var health: int = game.stage.health
		var target: Vector3 = game.stage.aim
		if smite and hits == 1 and kind == 1:
			target.x += 12
		await _look(target,1.0/60)
		_click()
		await physics_frame
		if game.stage.health < health:
			hits += 1
			if smite and hits == 2:
				_expect(health > 1 and game.stage.health == 0 and not game.stage.vulnerable and game.transition > 0,"Superstrzał zatapia bestię w starciu %d" % (encounter+1))
				break
			_expect(game.stage.health == health-1,"Jeden strzał, jedno trafienie")
			if hits == 1:
				cooldowns[kind] = game.reload_left
				if kind == 3 and encounter == 3:
					_expect(not game.leaking and game.air == 100,"Trafienie lancą naprawia skafander")
				_press(KEY_1)
				_expect(game.weapon == 0,"Powrót do harpuna")
			_click()
			var after: int = game.stage.health
			await physics_frame
			_expect(game.stage.health == after and game.reload_left > 0,"Drugie kliknięcie nie omija przeładowania")
			if hits == 1:
				_press(KEY_1+kind)
				_expect(game.weapon == kind,"Zmiana broni klawiszem cyfry")
				if smite:
					_press(KEY_B)
					_expect(game.smite and not game.immortal and game.reload_left > 0,"Superstrzał nie omija przeładowania ani nie włącza ochrony")
	print("OCEAN: fight=%d weapon=%d hits=%d dodges=%d life=%d" % [encounter+1,kind,hits,dodges,game.life])
	if game.stage.health > 0 or hits < 2 or not dodges or game.immortal or game.state != "play":
		_expect(false,"Zwycięstwo bez nieśmiertelności w starciu %d" % (encounter+1))
		return false
	_press(KEY_ESCAPE)
	var left: float = game.transition
	await _hold(0.4)
	_expect(left > 0 and game.transition == left,"Pauza zatrzymuje zatonięcie")
	_press(KEY_ESCAPE)
	for tick in 240:
		await physics_frame
		if game.crossing and game.deep and game.encounter == encounter and game.state == "play":
			return true
	_expect(false,"Po zatonięciu gracz sam płynie dalej")
	return false

func _travel(point: Vector3) -> void:
	var crossing: bool = game.crossing
	var taken: bool = crossing and game.route.taken
	await _look(point,0.15)
	_event(KEY_SHIFT,true)
	_event(KEY_W,true)
	_event(KEY_CTRL,true)
	for tick in 780:
		await physics_frame
		if game.state != "play" or game.crossing != crossing or (crossing and game.route.revealing):
			break
		if not crossing and not game.canister.visible:
			break
		if crossing and not taken and game.route.taken:
			_expect(not skip_loot,"Bezpośrednia trasa do celu omija wrak")
			break
		var offset: Vector3 = point - game.camera.global_position
		if offset.y > -0.3 and Input.is_key_pressed(KEY_CTRL):
			_event(KEY_CTRL,false)
		if Vector2(offset.x,offset.z).length() < 0.3 and Input.is_key_pressed(KEY_W):
			_event(KEY_W,false)
		if offset.length() < 0.5:
			break
	_event(KEY_CTRL,false)
	_event(KEY_W,false)
	_event(KEY_SHIFT,false)

func _dive(leg: int) -> bool:
	var start: Vector3 = game.camera.global_position
	await _look(game.route.goal,0.25)
	await _hold(0.5)
	if not game.crossing or game.camera.global_position != start or game.route.taken:
		_expect(false,"Zejście wymaga sterowania")
		return false
	_frame("%d-dive" % leg)
	if not skip_loot:
		await _travel(game.route.wreck)
		if not game.crossing or not game.route.taken:
			_expect(false,"Dopłynięcie do wraku %d" % leg)
			return false
		_expect(game.inventory == range(mini(leg,3)+1) and game.air == 100,"Łup i pełny zbiornik przy wraku")
		await _hold(0.15)
		_frame("%d-loot" % leg)
		await _hold(0.1)
		_press(KEY_ESCAPE)
		var paused: Vector3 = game.camera.global_position
		_event(KEY_CTRL,true)
		await _hold(0.3)
		_event(KEY_CTRL,false)
		_expect(game.state == "pause" and game.camera.global_position == paused,"Pauza zatrzymuje zejście przy wraku")
		_press(KEY_ESCAPE)
	await _travel(game.route.goal)
	print("OCEAN: dive=",leg," inventory=",game.inventory)
	if leg < 6:
		if not game.crossing and game.encounter == leg and game.state == "play":
			return true
		_expect(false,"Cel zejścia prowadzi do kolejnej walki")
		return false
	if game.state != "play" or not game.crossing or not game.route.revealing:
		_expect(false,"Odkrycie dna poprzedza wynik")
		return false
	var bottom: Vector3 = game.camera.global_position
	_event(KEY_W,true)
	await _hold(2.6)
	_event(KEY_W,false)
	_frame("bottom")
	await _hold(3.3)
	_expect(game.state == "play" and game.camera.global_position == bottom,"Czas na obejrzenie dna przed wynikiem")
	_frame("reveal")
	for tick in 360:
		await physics_frame
		if game.state == "won":
			return true
	_expect(false,"Brak wyniku po odkryciu dna")
	return false
