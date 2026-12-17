extends "res://night_hud.gd"

func _draw() -> void:
	super()
	if game and game.cut > 0 and game.state == "play":
		_panel(Rect2(0,0,1280,720),Color(0.085,0.008,0.005,smoothstep(0.0,0.92,game.cut)))

func _play() -> void:
	super()
	_mission()
	if game.slot not in game.ammo:
		return
	var stock: Dictionary = game.ammo[game.slot]
	var loading: bool = game.reload_left > 0
	var tint := GOLD if loading else (TEXT if stock.magazine else RED)
	var hint := "%s  Przeładuj" % Keys.label(KEY_R) if stock.reserve else "Brak zapasu"
	if loading:
		hint = "Ładowanie  %.1f s" % game.reload_left
	_panel(Rect2(1040,663,204,26))
	_text(hint,1040,682,14,tint)
	_text("%02d / %03d" % [stock.magazine,stock.reserve],1162,682,16,tint,true)
	if loading:
		_panel(Rect2(1040,691,214*(1.0-game.reload_left/game.GUNS[game.slot].reload_time),3),GOLD)

func _mission() -> void:
	_panel(Rect2(26,24,414,72))
	var place := "DARK VILLAGE" if game.checkpoint else ("DACH" if game.roof else "AKADEMIK")
	_text("%s    /    FALA   %d  Z  %d" % [place,game.wave+1,game.WAVES.size()], 45, 49, 15, GOLD, true)
	if game.props.exit_light.visible:
		if game.must_reenter:
			_text("Wyjdź z bramy i wróć", 44, 80, 20, MINT, true)
			return
		_text("Do stoczni przez bramę" if game.checkpoint else "Biegnij do wsi",44,80,20,MINT,true)
		_pointer()
	elif game.hunt.boss:
		_encounter()
	else:
		var beaten: int = game.defeated() - game.previous
		var target: int = game.WAVES[game.wave].target
		_text("Horda   /   " + game.swarm.TYPES[game.wave], 44, 80, 19, TEXT, true)
		_text("%02d  /  %02d" % [beaten,target], 314, 80, 21, MINT, true)
		_panel(Rect2(26,93,414.0*beaten/target,3), MINT)

func _encounter() -> void:
	var hunt = game.hunt
	_text(hunt.boss.title, 44, 80, 20, RED, true)
	_panel(Rect2(26,93,414.0*hunt.health/hunt.maximum,3), RED)
	_panel(Rect2(26,96,414,32))
	_text(hunt.boss.hint,44,118,16,TEXT)
	if not game.waypoint.is_finite():
		return
	_pointer()
	var eye: Vector3 = game.camera.global_position
	if not game.camera.is_position_in_frustum(game.waypoint) or not hunt.routes.clear(eye,game.waypoint):
		return
	var point: Vector2 = game.camera.unproject_position(game.waypoint)
	for side in [-1,1]:
		var tip := point + Vector2.UP * 21
		var end := tip + Vector2(6*side,-6)
		draw_line(tip,end,INK,5,true)
		draw_line(tip,end,GOLD,2.5,true)

func _result() -> void:
	_panel(Rect2(0,0,1280,720), Color(0.01,0.03,0.04,0.82))
	if game.state == "pause":
		_center("Oblężenie", 151, 59)
		_center("Odeprzyj hordę i pokonaj bossa. Po szóstej fali przejdź przez bramę do stoczni.",211,21,MINT)
		_center("%s   ruch       Shift   sprint       Spacja   skok       Mysz   widok" % Keys.movement(), 262, 19)
		_center(EVADE_TIP % Keys.label(KEY_Q), 302, 19, MINT)
		_center("Pierwsza broń trafia pod 1, druga pod 2. Kopia nie zajmuje miejsca.",342,19,GOLD)
		for row in 2:
			var items := PackedStringArray()
			for i in range(4*row,mini(4*row+4,game.hotbar.size())):
				items.append("%d   %s" % [i+1,game.gear.names[game.hotbar[i]]])
			_center("        ".join(items),378+36*row,18)
		_center("LPM   atak (przytrzymaj dla serii)       %s   przeładuj       PPM   Supernowa" % Keys.label(KEY_R), 450, 19, MINT)
		var tip := "We wsi szukaj broni po obu stronach drogi. Zielone skrzynki zawierają amunicję." if game.checkpoint else "Szpony leczą przy trafieniu. Każdy kolejny miecz wydłuża ostrze o 60 cm, aż do +7."
		_center(tip, 496, 18, DIM)
		if not game.checkpoint:
			_center("Podnieś runę przy wyjściu. Podejdź do popękanej ściany, wyceluj i naciśnij %s." % Keys.label(KEY_E), 528, 18, MINT)
		return
	var place := "Dark Village" if game.checkpoint else "Akademik"
	_center("Dopadli cię",263,57,RED)
	var score: int = game.defeated()
	var time: float = game.elapsed
	if game.checkpoint:
		score += game.checkpoint.score
		time += game.checkpoint.time
	_center("%s    /    Fala %d" % [place,game.wave+1],329,22,GOLD)
	_center("Czas   %.1f s          Pokonani   %d" % [time,score], 391, 24)
