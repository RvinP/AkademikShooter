@abstract
extends "res://horde_replay.gd"

var frames := OS.get_cmdline_user_args().has("--frames")

func _initialize() -> void:
	if frames and (DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.ai")) != OK):
		printerr("--frames wymaga renderowania z grafiką i zapisu do .ai/")
		quit(1)
		return
	super()

func _frame(label: String) -> void:
	if not frames:
		return
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	var path := "res://.ai/plaza-%s.png" % label
	_expect(image != null and not image.is_empty() and image.save_png(path) == OK,"Zapis klatki: " + path)

func _survive_plaza(strafe := KEY_D) -> bool:
	if game.scene_file_path != "res://plaza.tscn" or game.state != "play" or not game.testing or game.immortal:
		_expect(false,"Wejście na Złoty plac bez ochrony")
		return false
	_expect(game.gear.visible and game.boss.visible and game.peal == 1,"Pierwsza bestia i karabin od wejścia na plac")
	if not await _defeat_host(strafe):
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

func _defeat_host(strafe: Key) -> bool:
	var boss = game.boss
	var monsters := []
	var plagues := []
	var previous_height := 8.7
	var defeated := 0
	var last_cracks := 0
	_event(strafe,true)
	await _look(boss.to_global(boss.HEAD),0.3)
	_frame("judgement")
	_primary(true)
	var warned := false
	var stings := 0
	var swarms := 0
	var heated := false
	var recovered := false
	var salvo := false
	var pictured := false
	for tick in 7200:
		if current_scene != game or game.state != "play" or game.flood > 0:
			break
		if game.peal != monsters.size():
			_expect(game.peal == defeated+1 and boss.health == boss.max_health and game.plague != null,"Nowy róg dopiero po śmierci bestii")
			if not game.plague:
				return false
			_expect(boss.form.get_script() not in monsters and game.plague.TITLE not in plagues,"Nowa bestia i nowa plaga")
			monsters.append(boss.form.get_script())
			plagues.append(game.plague.TITLE)
			var height: float = boss.to_global(boss.HEAD).y-boss.position.y
			_expect(height > previous_height,"Każda bestia większa od poprzedniej")
			previous_height = height
			print("PLAZA: %d | %s | hp=%d | boss=%d | head=%.1fm" % [game.peal,plagues.back(),game.life,boss.health,height])
			pictured = false
		if boss.health == 0:
			defeated += 1
			_expect(not game.plague and boss.impact_in <= 0,"Śmierć zatrzymuje ataki")
			_primary(false)
			_event(strafe,false)
			if not await _legion(defeated,last_cracks):
				return false
			last_cracks = 2*defeated
			if defeated == 7:
				break
			_event(strafe,true)
			_primary(true)
			continue
		if not pictured and boss.age >= 0.75:
			_frame("boss-%d" % game.peal)
			pictured = true
		if not salvo and game.hit_time > 0:
			salvo = true
			_expect(boss.health == boss.max_health-3,"Celny strzał w twarz")
			_frame("salvo")
		if game.arsenal.cooling:
			heated = true
		elif heated and game.arsenal.kick > 0.9:
			recovered = true
		if boss.impact_in > 0 and not warned:
			if boss.swarm:
				swarms += 1
			else:
				stings += 1
		warned = boss.impact_in > 0
		if boss.swarm and swarms == 1 and boss.impact_in > 0.44 and boss.impact_in <= 0.46:
			_frame("swarm")
		if not boss.swarm and stings == 1 and boss.impact_in > 0 and boss.impact_in <= 0.017:
			_frame("sting")
		await _look(boss.to_global(boss.HEAD),1.0/60)
	_primary(false)
	_event(strafe,false)
	if current_scene != game or boss.health > 0 or game.state != "play":
		_expect(false,"Siedem bestii z karabinu bez ochrony")
		return false
	_expect(defeated == 7 and monsters.size() == 7 and not game.legion.living,"Siedem bestii i siedem hord przed potopem")
	_expect(salvo and heated and recovered,"Seria, przegrzanie i ponowne otwarcie ognia")
	_expect(stings > 0 and swarms > 0 and game.life == 100,"Unik żądła, roju i siedmiu plag w bok")
	print("JUDGEMENT: t=%.2f | hp=%d | stings=%d | swarms=%d" % [game.elapsed,game.life,stings,swarms])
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
	_expect(false,"Potop po ostatniej hordzie")
	return false

func _legion(number: int, last_cracks: int) -> bool:
	var boss = game.boss
	var arsenal = game.arsenal
	if game.legion.living != 1000 or arsenal.offers.size() != 3:
		_expect(false,"Tysiąc potworów i trzy nagrody natychmiast po śmierci bestii")
		return false
	var rewards: Array = arsenal.offers.duplicate()
	_expect(rewards[0] != rewards[1] and rewards[0] != rewards[2] and rewards[1] != rewards[2],"Różne nagrody do wyboru")
	var pick := 0
	for i in 3:
		if (rewards[i] >= arsenal.QUAKE) == (number%2 == 0):
			pick = i
			break
	var previous: int = arsenal.rank[rewards[pick]]
	_press(KEY_F)
	_event(KEY_SPACE,true)
	await _hold(0.35)
	if number == 1:
		_frame("legion")
		_press(KEY_ESCAPE)
		var clock: float = game.elapsed
		_press(KEY_1)
		await _hold(0.2)
		_expect(arsenal.offers == rewards and game.elapsed == clock,"Pauza blokuje wybór i hordę")
		_press(KEY_ENTER)
		_event(KEY_SPACE,true)
	_press(KEY_1+pick)
	_expect(arsenal.offers.is_empty() and arsenal.rank[rewards[pick]] == previous+(2 if number >= 6 else 1),"Nagroda i podwójna moc od Jeźdźca")
	if arsenal.current:
		_press(KEY_TAB)
		for i in arsenal.guns.size():
			if arsenal.current == 0:
				break
			_press(KEY_TAB)
	await _look(game.player.position+Vector3.FORWARD*38,0.5)
	if number == 7:
		_frame("death")
	await _hold(0.48)
	var end: Vector3 = boss.position + Vector3(2*number,0,5*number).rotated(Vector3.UP,boss.rotation.y)
	_expect(game.fractures > last_cracks and game.ground.height_at(end) < -0.5,"Kolejny upadek kruszy plac dalej")
	await _hold(1.47)
	_event(KEY_SPACE,false)
	await _look(game.player.position+Vector3(0,-95,-32),0.7)
	_expect(game.flood == 0 and game.peal == number and game.legion.living > 0,"Horda wstrzymuje następny róg i potop")
	if frames and number == 7:
		_expect(not game.sound._players.deluge.playing,"Potop nie zaczyna się przed końcem hordy")
		_frame("host")
	_press(KEY_E)
	for i in 55:
		await physics_frame
		if not game.legion.living:
			break
	print("HORDE: %d | left=%d | hp=%d | y=%.1f" % [number,game.legion.living,game.life,game.player.position.y])
	if game.legion.living or game.state != "play":
		_expect(false,"Uderzenie z lotu rozbija zgromadzoną hordę")
		return false
	return true
