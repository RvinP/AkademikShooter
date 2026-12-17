extends "res://check_menu.gd"

func _test_fight() -> void:
	game.swarm.damage.emit(150)
	game.hunt.damage.emit(150)
	_expect(game.life == 100 and game.state == "play","Nieśmiertelność chroni przed hordą i bossem po przejściu z lasu")
	var victim = game.swarm.zombies[0]
	victim.position = game.player.position+Vector3.FORWARD*14
	_press(KEY_B)
	await _hold(0.1)
	_expect(game.hole.visible and game.hole.position.distance_to(Vector3(0,1.1,19)) < 0.1,"Celowanie w osi widoku")
	_press(KEY_ESCAPE)
	var saved: Vector3 = victim.position
	_press(KEY_I)
	await _hold(0.4)
	_expect(game.immortal and saved == victim.position,"Pauza zatrzymuje grawitację i przełącznik")
	_press(KEY_ESCAPE)
	await _hold(2.4)
	_expect(victim.dead and not game.hole.visible and game.hotbar.is_empty(),"Wciągnięta ofiara bez użycia slotu broni")
	_press(KEY_B)
	await _hold(0.1)
	_expect(not game.hole.visible,"Odnowienie po zapadnięciu blokuje kolejny strzał")
	await _hold(1.0)
	_expect(game.wave == 1 and game.swarm.deployed == 140,"Zapadnięcie wiru zabija pierwszego bossa i uruchamia drugą falę")
	await _look(game.player.position+Vector3.FORWARD*4.5,0.2)
	_press(KEY_B)
	await _hold(0.1)
	_expect(game.hole.visible and absf(game.hole.position.z - 24.5) < 0.1,"Po odnowieniu celowanie w ziemię ustawia wir na drodze szarży")
	_press(KEY_I)
	game.swarm.damage.emit(150)
	_expect(game.state == "lost","Wyłączenie ochrony przywraca śmiertelne obrażenia")
	if await _enter(KEY_ENTER):
		_expect(game.testing and not game.immortal and not game.hole.visible,"Powtórka zachowuje tryb, ale nie stary wir")
		_press(KEY_U)
		_expect(game.hotbar.is_empty(),"Nie można ulepszyć pustej dłoni")
		for i in game.Props.NOVA:
			var kind: int = game.Props.NOVA - 1 - i
			game._pickup(kind)
			_press(KEY_1+i)
			_press(KEY_ESCAPE)
			_press(KEY_U)
			_press(KEY_ESCAPE)
			_expect(not game.gear.levels[kind],"Ulepszenia zatrzymane podczas pauzy")
			for step in 8:
				_press(KEY_U)
				_expect(game.gear.levels[kind] == mini(7,step+1) and not game.shards,"Podnoszenie poziomu właściwej broni aż do limitu")

func _test_abyss() -> void:
	_press(KEY_T)
	_press(KEY_I)
	if not await _enter(KEY_7):
		return
	_expect(game.scene_file_path == "res://ocean.tscn" and game.testing and game.immortal and not game.smite,"T i 7 otwierają dno z wybraną ochroną, bez superstrzału")
	_expect(game.deep and game.crossing and game.route.revealing,"Bezpośrednie zejście zaczyna się od otwarcia oka")
	_press(KEY_ESCAPE)
	var clock: float = game.elapsed
	await _hold(0.2)
	_expect(game.state == "pause" and game.elapsed == clock,"Pauza zatrzymuje odsłonięcie dna")
	_press(KEY_ESCAPE)
	await _hold(7.8)
	_expect(game.state == "play" and not game.crossing and game.encounter == 6 and game.gear.visible,"Po otwarciu oka zaczyna się walka, nie ekran zwycięstwa")
	_expect(game.weapon == 0 and game.inventory == [0,1,2,3],"Na dnie zaczynasz z Gwoździem Arki i trzema dodatkowymi broniami")
	_press(KEY_4)
	_press(KEY_B)
	_expect(game.weapon == 3 and game.smite and game.immortal,"Można wybrać lancę i włączyć superstrzał niezależnie od ochrony")
	_press(KEY_ESCAPE)

func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	game = current_scene
	await _hold(0.2)
	await _select(game.hud.menu.get_child(1).get_global_rect().get_center())
	_expect(game.state == "levels","Kliknięcie otwiera listę")
	await _select(game.hud.immunity.get_global_rect().get_center())
	if await _enter(KEY_1):
		_expect(game.scene_file_path == "res://prologue.tscn" and game.immortal,"Start w lesie z wybraną opcją")
		_press(KEY_ESCAPE)
		if await _enter(KEY_ENTER):
			_expect(game.scene_file_path == "res://descent.tscn" and game.immortal,"Ochrona przechodzi do podziemnego lasu")
			_press(KEY_ESCAPE)
			if await _enter(KEY_ENTER):
				await _test_fight()
	_press(KEY_ESCAPE)
	if await _enter(KEY_M):
		_press(KEY_T)
		if await _enter(KEY_2):
			_expect(game.scene_file_path == "res://descent.tscn" and game.testing and not game.immortal,"Bezpośredni start w jaskini")
			_press(KEY_I)
			_expect(game.immortal,"Przełączenie ochrony w grze")
			_press(KEY_ESCAPE)
	if await _enter(KEY_M):
		_press(KEY_T)
		if await _enter(KEY_4):
			_expect(game.scene_file_path == "res://waves.tscn" and game.hole != null,"Oblężenie z czarną dziurą bez marszu")
			_press(KEY_ESCAPE)
	if await _enter(KEY_M):
		_press(KEY_T)
		_press(KEY_I)
		if await _enter(KEY_3):
			_event(KEY_W,true)
			await _hold(2.15)
			_event(KEY_W,false)
			_expect(game.wings and game.pitch > 0.4,"Wyjście na wyspy odsłania niebo i odblokowuje lot")
			_event(KEY_SPACE,true)
			await _hold(3.8)
			_event(KEY_SPACE,false)
			var face: Vector3 = game.cradle._skull.rotation
			await _hold(16.8)
			_expect(game.cradle._skull.rotation != face and game.sky.visible,"W locie porusza się strażnik, widać nalot")
			await _hold(9.4)
			_expect(not game.sky.visible and game.state == "play","Po nalocie lot trwa")
			game.player.position = game.Garden.LANDING
			await _hold(0.15)
			_expect(game.state == "won","Lądowanie wyświetla wynik")
			var onward: Button = game.hud.actions.get_child(0)
			_expect(onward.text == "Na plac" and onward.has_focus(),"Domyślna akcja po lądowaniu to Na plac")
			await _select(onward.get_global_rect().get_center())
			game = current_scene
			_expect(game.scene_file_path == "res://plaza.tscn" and game.state == "play" and game.testing and game.immortal,"Przycisk pod wynikiem prowadzi na Złoty plac z ochroną")
			_press(KEY_ESCAPE)
	if await _enter(KEY_M):
		await _test_abyss()
	if await _enter(KEY_M):
		_press(KEY_T)
		if await _enter(KEY_5):
			_expect(game.encounter == 0 and not game.deep and game.inventory == [0] and not game.immortal and not game.smite,"Powrót przez menu usuwa arsenał, ochronę i superstrzał z dna")
			_press(KEY_ESCAPE)
	if await _enter(KEY_M):
		_press(KEY_T)
		_press(KEY_I)
		_press(KEY_ESCAPE)
		_press(KEY_7)
		_expect(game.state == "title","Skrót na dno działa tylko w wyborze poziomu")
		if await _siege():
			_press(KEY_I)
			_press(KEY_B)
			await _hold(0.1)
			game.hunt.damage.emit(150)
			_expect(not game.testing and not game.hole and game.state == "lost","Nowa gra nie dziedziczy testowej broni ani ochrony")
	print("TRIALS: failed=",failures)
	quit(int(failures != 0))
