extends "res://horde_replay.gd"

const Keys = preload("res://bindings.gd")

var frames := OS.get_cmdline_user_args().has("--frames")
var saved_frames := {}
var skip_loot := OS.get_cmdline_user_args().has("--skip-loot")
var smite := OS.get_cmdline_user_args().has("--smite")
var cooldowns: Array[float] = [0.0,0.0,0.0,0.0]

func _frame(label: String) -> void:
	if not frames or saved_frames.has(label):
		return
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	var path := "res://.ai/ocean-%s.png" % label
	if image == null or image.is_empty() or image.save_png(path) != OK:
		_expect(false,"Zapis klatki: " + path)
		return
	saved_frames[label] = true

func _evidence() -> void:
	var required := ["bottom","reveal","7-eye","7-hush","8-emerging","8-bite","8-face","8-sinking","won"]
	for leg in range(1,7):
		required.append_array(["%d-open" % leg,"%d-attack" % leg,"%d-dive" % leg])
		if not skip_loot:
			required.append("%d-loot" % leg)
	if not skip_loot:
		required.append_array(["seal","tank","fan","charge"])
	if smite:
		required.append_array(["smite-off","smite-on"])
	else:
		required.append_array(["7-rising","7-hunt","nail"])
		if not skip_loot:
			required.append_array(["silence","lance","barrier"])
	for label in required:
		_expect(saved_frames.has(label),"Brak klatki: " + label)
	print("OCEAN: frames=",saved_frames.keys())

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
		_expect(not game.immortal and game.smite == smite and not game.shielded and game.slowed == 0,"Nowa walka bez osłony i spowolnienia")
		if not skip_loot and (encounter in [0,1] or (encounter == 3 and not smite)):
			if not await _retry(encounter):
				quit(1)
				return
		if encounter == 1:
			await _swim()
		if not await _fight(encounter) or not await _dive(encounter+1):
			quit(1)
			return
	if not skip_loot:
		_expect(0 < cooldowns[2] and cooldowns[2] < cooldowns[0] and cooldowns[0] < cooldowns[1] and cooldowns[1] < cooldowns[3],"Pieczęć, Gwóźdź, Siedem Trąb i Sąd w kolejności przeładowania")
	if not await _finale():
		quit(1)
		return
	_expect(game.state == "won" and game.life > 0 and not game.immortal,"Zwycięstwo dopiero po zatonięciu drugiej bestii na dnie")
	_frame("won")
	print("OCEAN: won loot=",not skip_loot," smite=",smite," enemies=8 life=",game.life)
	if await _enter(KEY_ENTER):
		_expect(not game.deep and game.encounter == 0 and game.life == 100 and game.stage.health == game.stage.maximum and game.inventory == [0] and game.weapon == 0,"Powtórka po zwycięstwie od pierwszej walki z samym Gwoździem Arki")
		if smite:
			await _look(game.stage.aim,1.0/60)
			_click()
			await physics_frame
			_expect(game.smite and game.stage.health == 0 and game.transition > 0,"Po powtórzeniu oceanu jeden strzał pokonuje zdrowego Lewiatana")
		_press(KEY_ESCAPE)
		if await _enter(KEY_M):
			_expect(game.state == "title","Wyjście z oceanu do menu")
			if not skip_loot and not await _shortcut():
				quit(1)
				return
			if smite:
				await _disabled_smite()
	if frames:
		_evidence()
	print("OCEAN: failed=",failures)
	quit(int(failures != 0))

func _enable_smite() -> void:
	await _look(game.stage.aim,0.12)
	_frame("smite-off")
	_press(KEY_B)
	await _hold(0.1)
	_frame("smite-on")
	_expect(game.smite and not game.immortal and game.reload_left == 0,"B włącza superstrzał bez ochrony i bez oddania strzału")
	_press(KEY_B)
	_expect(not game.smite,"Drugie B wyłącza superstrzał")
	_press(KEY_B)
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
	_expect(not game.testing and not game.smite and game.stage.health == game.stage.maximum-1,"Poza testem B nie zmienia obrażeń Gwoździa Arki")

func _miss() -> void:
	for tick in 360:
		if game.stage.vulnerable:
			break
		await physics_frame
	await _look(game.camera.global_position + Vector3(0,4,-2),0.12)
	_click()
	await _hold(0.1)
	_expect(game.reload_left > 0 and game.stage.health == game.stage.maximum,"Pudło zużywa strzał, nie rani bestii")
	if smite:
		_press(KEY_B)
		_press(KEY_B)
		_expect(game.smite and not game.immortal and game.reload_left > 0,"Superstrzał nie omija przeładowania ani nie włącza ochrony")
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
		await _suffocate()
		_expect(game.weapon == 0 and weapon == 3,"Przed porażką odkładam zebraną lancę")
	else:
		if encounter == 1:
			await _repair()
		elif encounter == 6:
			_press(KEY_3)
			_expect(game.weapon == 2,"Przed porażką na dnie zmieniam broń")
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
	if encounter == 6 and not await _eye_ready():
		return false
	_expect(game.encounter == encounter and not game.crossing and game.deep == (encounter > 0) and game.testing and game.smite == smite and not game.immortal and game.life == 100 and game.stage.health == game.stage.maximum,"Powrót do początku właściwego starcia")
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
	_event(KEY_CTRL,true)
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
	_event(KEY_CTRL,false)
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
	_primary(true)
	for tick in 180:
		if game.stage.danger > 0:
			await _evade(3,false)
			break
		await physics_frame
	_expect(game.gear.charge == 1,"Lanca trzyma pełny ładunek podczas uniku")
	_event(KEY_R,true)
	await _hold(0.1)
	_primary(false)
	await physics_frame
	_expect(game.gear.charge == 0 and game.reload_left == 0 and game.patch > 0,"Naprawa anuluje strzał naładowaną lancą")
	_event(KEY_R,false)
	_press(KEY_1)
	var recovered := false
	var start := Engine.get_physics_frames()
	while game.state == "play" and game.life == life and Engine.get_physics_frames()-start < 1800:
		if game.stage.danger > 0:
			await _evade(3,false,true)
		elif not recovered and game.stage.vulnerable and game.air < 95:
			await _look(game.stage.aim,1.0/60)
			if not game.stage.vulnerable:
				continue
			var air: float = game.air
			_click()
			await physics_frame
			recovered = game.stage.health == game.stage.maximum-1 and game.air > air and game.leaking
			_expect(recovered,"Gwóźdź odzyskuje powietrze, ale nie zatyka wycieku")
			if not recovered:
				break
		else:
			await physics_frame
	_expect(recovered,"Odzyskanie powietrza przed uduszeniem")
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

func _evade(encounter: int, first: bool, suffocating := false) -> void:
	var life: int = game.life
	var eye: Vector3 = game.camera.global_position
	var key := KEY_D if eye.x <= 0 else KEY_A
	var vertical: bool = (encounter in [1,4] and game.stage.vertical) or (encounter in [2,3] and game.stage.axis == Vector3.AXIS_Y)
	if first and encounter < 2:
		_press(KEY_Q)
		key = KEY_NONE
	elif vertical:
		key = KEY_CTRL if eye.y > 3 else KEY_SPACE
	elif skip_loot and first and encounter in [3,4]:
		await _look(eye + Vector3.LEFT*signf(eye.x),1.0/60)
		var course: String = game.hud.escape_course()
		key = KEY_NONE
		for option: Key in [KEY_W,KEY_S]:
			if course == Keys.label(option):
				key = option
		_expect(key != KEY_NONE,"Wskazówka po obrocie w starciu %d: %s" % [encounter+1,course])
	else:
		await _look(Vector3(eye.x,game.stage.aim.y,game.stage.aim.z),1.0/60)
		if encounter == 5:
			key = KEY_D if eye.x < game.stage.gap_x else KEY_A
	if key:
		_event(KEY_SHIFT,true)
		_event(key,true)
	for tick in 360:
		if game.stage.danger == 0 or game.state != "play":
			break
		if encounter == 5 and key and absf(game.camera.global_position.x-game.stage.gap_x) < 0.4:
			_event(key,false)
			key = KEY_NONE
		if first and game.stage.danger >= 0.78:
			_frame("%d-attack" % (encounter+1))
		await physics_frame
	if key:
		_event(key,false)
	_event(KEY_SHIFT,false)
	if suffocating and game.air == 0:
		return
	_expect(game.stage.danger == 0 and game.life == life,"Unik chroni przed ciosem w starciu %d" % (encounter+1))

func _blocked() -> void:
	var health: int = game.stage.health
	await _look(game.stage.aim,1.0/60)
	_expect(game.smite and not game.stage.vulnerable and game.reload_left == 0,"Próba superstrzału w zamknięty cel")
	_click()
	await physics_frame
	_expect(game.reload_left > 0 and game.stage.health == health and game.transition == 0,"Superstrzał nie przebija zamkniętego celu")

func _fight(encounter: int) -> bool:
	var kind := 0 if skip_loot else mini(encounter,3)
	_expect(game.weapon == kind and game.inventory == range(kind+1),"Broń z wraku gotowa na kolejną walkę")
	await _look(game.stage.aim,0.15)
	if smite and encounter == 2:
		await _blocked()
	if skip_loot and encounter in [3,4]:
		var side := KEY_D if encounter == 3 else KEY_A
		await _look(game.camera.global_position + Vector3.FORWARD,1.0/60)
		_event(KEY_SHIFT,true)
		_event(side,true)
		_press(KEY_Q)
		for tick in 180:
			if game.stage.danger > 0 or absf(game.camera.global_position.x) > 28:
				break
			await physics_frame
		_event(side,false)
		_event(KEY_SHIFT,false)
		_expect(absf(game.camera.global_position.x) > 28,"Przed ostrzeżeniem dopływam do brzegu areny")
		await _look(game.stage.aim,1.0/60)
	elif game.deep and game.elapsed-game.entered < 0.5:
		await _hold(0.35)
	_frame("%d-open" % (encounter+1))
	if encounter == 3 and not skip_loot and not smite:
		await _leak()
	if kind == 3:
		_primary(true)
	var dodges := 0
	var hits := 0
	var shield_used := false
	var start := Engine.get_physics_frames()
	while Engine.get_physics_frames()-start < 7200:
		await physics_frame
		if game.stage.health <= 0 or game.state != "play":
			break
		if game.stage.danger > 0:
			if encounter == 3 and game.shielded:
				var life: int = game.life
				for tick in 180:
					if game.stage.danger == 0:
						break
					await physics_frame
				shield_used = not game.shielded and game.life == life and not game.leaking
				_expect(shield_used,"Pierwszy cios zużywa osłonę i nie uszkadza skafandra")
			else:
				await _evade(encounter,dodges == 0)
				dodges += 1
			continue
		if dodges < (1 if game.leaking else 2) or not game.stage.vulnerable or game.reload_left > 0:
			continue
		if encounter == 1:
			await _hold(0.12)
		var target: Vector3 = game.stage.aim
		if game.weapon == 1:
			target.x += 12
		await _look(target,1.0/60)
		if not game.stage.vulnerable or game.stage.danger > 0:
			continue
		if encounter == 0 and game.stage._lash.is_visible_in_tree():
			continue
		var health: int = game.stage.health
		var origin: Vector3 = game.camera.global_position
		var back: Vector3 = game.camera.global_basis.z
		if game.weapon == 3:
			_expect(game.gear.charge == 1 and game.reload_left == 0,"Pełny ładunek czeka na puszczenie LPM")
			_frame("charge")
			_primary(false)
		else:
			_click()
		await physics_frame
		if hits == 0:
			cooldowns[kind] = game.reload_left
			await _weapon_hit(kind,origin,back)
		if game.stage.health >= health:
			_expect(false,"Brak trafienia w starciu %d: %s" % [encounter+1,game.stage.hint])
			return false
		hits += 1
		if smite:
			_expect(game.smite and health == game.stage.maximum and game.stage.health == 0 and not game.stage.vulnerable and game.transition > 0,"Pierwsze trafienie zatapia zdrową bestię w starciu %d" % (encounter+1))
			break
		_expect(game.stage.health == health-1,"Jeden strzał, jedno trafienie")
		if hits == 1:
			if kind == 2:
				var age: float = game.stage._age
				await _hold(0.1)
				_expect(game.slowed > 0 and game.stage._age > age and game.stage._age-age < 0.09,"Pieczęć spowalnia ruch i zegar ataku")
			_press(KEY_1)
			_expect(game.weapon == 0,"Powrót do Gwoździa Arki")
		_click()
		var after: int = game.stage.health
		await physics_frame
		_expect(game.stage.health == after and game.reload_left > 0,"Drugie kliknięcie nie omija przeładowania")
	print("OCEAN: fight=%d weapon=%d hits=%d dodges=%d life=%d" % [encounter+1,kind,hits,dodges,game.life])
	if encounter == 3 and not skip_loot and not smite:
		_expect(shield_used,"Lanca chroni przed ciosem Wstęgi")
	if game.stage.health > 0 or hits != (1 if smite else game.stage.maximum) or dodges < 2 or game.immortal or game.state != "play":
		_expect(false,"Zwycięstwo bez nieśmiertelności w starciu %d" % (encounter+1))
		return false
	await _pause_collapse()
	for tick in 240:
		await physics_frame
		if game.crossing and game.deep and game.encounter == encounter and game.state == "play":
			_press(KEY_1+kind)
			_expect(game.weapon == kind,"Zmiana broni klawiszem cyfry")
			return true
	_expect(false,"Po zatonięciu gracz sam płynie dalej")
	return false

func _weapon_hit(kind: int, origin: Vector3, back: Vector3) -> void:
	match kind:
		0:
			_frame("nail")
		1:
			_expect(back.dot(game.camera.global_position-origin) > 2,"Wachlarz odrzuca pływaka do tyłu")
			_frame("fan")
		2:
			_frame("silence")
		3:
			_expect(game.gear.charge == 0,"Zwolnienie LPM rozładowuje lancę")
			_frame("lance")
			if game.encounter == 3 and not smite:
				_expect(not game.leaking and game.air == 100 and game.shielded,"Trafienie lancą naprawia skafander i daje osłonę")
				await _hold(0.15)
				_frame("barrier")

func _pause_collapse() -> void:
	_press(KEY_ESCAPE)
	var left: float = game.transition
	await _hold(0.4)
	_expect(left > 0 and game.transition == left,"Pauza zatrzymuje zatonięcie")
	_press(KEY_ESCAPE)

func _travel(point: Vector3) -> void:
	var crossing: bool = game.crossing
	var taken: bool = crossing and game.route.taken
	await _look(point,0.15)
	var vertical := KEY_CTRL if game.camera.global_position.y > point.y else KEY_SPACE
	_event(KEY_SHIFT,true)
	_event(KEY_W,true)
	_event(vertical,true)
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
		if absf(offset.y) < 0.3 and Input.is_key_pressed(vertical):
			_event(vertical,false)
		if Vector2(offset.x,offset.z).length() < 0.3 and Input.is_key_pressed(KEY_W):
			_event(KEY_W,false)
		if offset.length() < 0.5:
			break
	_event(vertical,false)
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
	return await _eye_ready()

func _eye_ready() -> bool:
	for tick in 540:
		if not game.crossing or game.state != "play":
			break
		await physics_frame
	if game.state != "play" or game.crossing or game.encounter != 6 or not game.stage or game.stage.phase != 0:
		_expect(false,"Po odsłonięciu dna zaczyna się walka z okiem, nie wynik")
		return false
	_expect(game.deep and game.gear.is_visible_in_tree() and game.life == 100 and not game.shielded and game.slowed == 0,"Pełne zdrowie i broń w rękach na dnie")
	return true

func _finale() -> bool:
	_expect(game.inventory == ([0] if skip_loot else [0,1,2,3]) and game.smite == smite and not game.immortal,"Na dno trafia tylko zebrany ekwipunek")
	_press(KEY_1)
	await _look(game.stage.aim,0.7)
	_frame("7-eye")
	var health: int = game.stage.health
	_expect(game.stage.vulnerable and health == game.stage.maximum and health > 1,"Żywe oko czeka na pierwszy strzał")
	_click()
	await physics_frame
	if not smite:
		if game.stage.phase != 1 or game.stage.health != health-1:
			_expect(false,"Pierwsze trafienie budzi kolosa")
			return false
		if not await _hunt(1):
			return false
	else:
		print("OCEAN: fight=7 hits=1 life=",game.life)
	if game.stage.phase != 2 or game.stage.health <= 1 or game.transition > 0 or game.state != "play":
		_expect(false,"Po kolosie pozostaje drugi przeciwnik")
		return false
	await _hold(2.8)
	_expect(game.stage.phase == 2 and not game.stage.vulnerable,"Cisza po śmierci kolosa")
	_frame("7-hush")
	var waiting: int = game.stage.health
	_click()
	await physics_frame
	_expect(game.stage.phase == 2 and game.reload_left == 0 and game.stage.health == waiting and game.transition == 0,"W ciemności nie pada strzał i TO nie traci zdrowia")
	for tick in 240:
		if game.stage.phase != 2:
			break
		await physics_frame
	if game.stage.phase != 3 or game.stage.health != game.stage.maximum or game.state != "play":
		_expect(false,"Z mroku wychodzi zdrowy drugi przeciwnik")
		return false
	if smite:
		await _blocked()
	if not await _hunt(3):
		return false
	if game.stage.health != 0 or game.transition <= 0 or game.state != "play":
		_expect(false,"Przed wynikiem TO musi zatonąć")
		return false
	await _pause_collapse()
	await _hold(0.6)
	_frame("8-sinking")
	for tick in 180:
		if game.state == "won":
			return true
		await physics_frame
	_expect(false,"Brak zwycięstwa po zatonięciu TO")
	return false

func _hunt(phase: int) -> bool:
	var boss = game.stage
	var origin: Vector3 = boss.aim
	var moved := false
	var hits := 1 if phase == 1 else 0
	var maximum: int = boss.maximum
	var key := KEY_NONE
	var dodges := 0
	var life: int = game.life
	for tick in 5400:
		if game.state != "play" or boss.phase != phase or boss.health == 0:
			break
		var move := KEY_NONE
		if boss.dodge != Vector3.ZERO:
			var local: Vector3 = game.player.basis.transposed()*boss.dodge
			if local.y != 0:
				move = KEY_SPACE if local.y > 0 else KEY_CTRL
			elif absf(local.x) > absf(local.z):
				move = KEY_D if local.x > 0 else KEY_A
			else:
				move = KEY_S if local.z > 0 else KEY_W
		if key != move:
			if key:
				_event(key,false)
			elif move:
				dodges += 1
			key = move
			if key:
				_event(key,true)
		var exposed: bool = boss.vulnerable
		await _look(boss.aim,1.0/60)
		if phase == 1:
			moved = moved or origin.distance_squared_to(boss.aim) > 25
			if boss._age >= 2.8:
				_frame("7-rising")
			if boss.danger > 0.65:
				_frame("7-hunt")
		else:
			if boss._age >= 2.35:
				_frame("8-emerging")
			if boss.danger >= 0.82:
				_frame("8-bite")
		if not dodges or not exposed or not boss.vulnerable or game.reload_left > 0:
			continue
		if phase == 3:
			_frame("8-face")
		var before: int = boss.health
		_click()
		await physics_frame
		hits += 1
		if smite:
			_expect(before == maximum and boss.health == 0 and game.transition > 0,"Jeden superstrzał trafia TO po pierwszym ataku")
			break
		if phase == boss.phase and boss.health != before-1:
			_expect(false,"Celny strzał w ruchomy słaby punkt na dnie")
			break
	if key:
		_event(key,false)
	print("OCEAN: fight=",7 if phase == 1 else 8," hits=",hits," dodges=",dodges," life=",game.life)
	if phase == 1:
		_expect(moved,"Oko zmienia położenie po przebudzeniu kolosa")
	if game.life != life or not dodges or hits != (1 if smite else maximum) or game.immortal or game.state != "play":
		_expect(false,"Walka na dnie wymaga uników i trafień bez ochrony")
		return false
	return true

func _shortcut() -> bool:
	_press(KEY_T)
	if not await _enter(KEY_7):
		return false
	_expect(game.testing and game.crossing and game.route.revealing and not game.smite and not game.immortal,"T → 7 prowadzi do odsłonięcia dna bez ułatwień")
	_press(KEY_ESCAPE)
	var paused: float = game.elapsed
	await _hold(0.4)
	_expect(game.state == "pause" and game.elapsed == paused,"Pauza zatrzymuje odsłonięcie dna")
	_press(KEY_ESCAPE)
	if not await _eye_ready():
		return false
	_expect(game.inventory == [0,1,2,3] and game.weapon == 0,"Na skrócie cały arsenał i Gwóźdź w ręku")
	for cancel in [KEY_NONE,KEY_1,KEY_ESCAPE]:
		_press(KEY_4)
		_primary(true)
		await _hold(0.25 if cancel == KEY_NONE else 1.0)
		_expect(game.gear.charge > 0 and (game.gear.charge == 1) == (cancel != KEY_NONE),"Ładowanie lancy wymaga przytrzymania LPM")
		if cancel:
			_press(cancel)
		_primary(false)
		if cancel == KEY_ESCAPE:
			_press(KEY_ESCAPE)
		await physics_frame
		_expect(game.gear.charge == 0 and game.reload_left == 0 and game.stage.phase == 0,"Za krótki ładunek, zmiana broni i pauza nie oddają strzału")
	_press(KEY_2)
	await _look(game.camera.global_position+Vector3(0,4,-2),0.1)
	var origin: Vector3 = game.camera.global_position
	var back: Vector3 = game.camera.global_basis.z
	_click()
	await physics_frame
	_expect(game.stage.phase == 0 and back.dot(game.camera.global_position-origin) > 2,"Odrzut Siedmiu Trąb także przy pudle")
	_press(KEY_1)
	await _look(game.stage.aim,1.6)
	if smite:
		_press(KEY_B)
	_click()
	await physics_frame
	_expect(game.stage.phase == (2 if smite else 1),"Strzał po skrócie uruchamia walkę, nie zwycięstwo")
	if smite:
		_press(KEY_I)
		await _hold(12.5)
		_expect(game.immortal and game.life == 100 and not game.leaking and game.smite,"I zatrzymuje cios TO i wyciek bez wyłączenia B")
		_press(KEY_I)
	if not await _retry(6):
		return false
	_press(KEY_ESCAPE)
	if not await _enter(KEY_M):
		return false
	_expect(game.state == "title","Powrót z dna do menu")
	return true
