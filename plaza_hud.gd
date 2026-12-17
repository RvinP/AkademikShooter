extends "res://night_hud.gd"

func _play() -> void:
	var tracking_only := -0.42*smoothstep(0.82,1.0,game.surge)
	var swell := smoothstep(0.15,1.0,game.surge)
	var silver: float = swell*(0.30+0.03*game.peal)
	tape.set_shader_parameter("shock",game.hurt/0.65 if game.hurt > 0 else tracking_only)
	tape.set_shader_parameter("trance",lerpf(silver,0.64,smoothstep(0,0.75,game.flood)))
	if game.flood > 0:
		return
	var boss = game.queen
	_panel(Rect2(26,24,348,64))
	_text("Królowa szarańczy",43,63,21,TEXT,true)
	_text("ROGI  %d/7" % game.peal,276,62,15,GOLD,true)
	if boss.health == 0:
		return
	var fraction: float = float(boss.health)/boss.HEALTH
	_panel(Rect2(26,83,348*fraction,5),RED if fraction <= 0.5 else GOLD)
	for i in range(1,8):
		_panel(Rect2(26+43.5*i,83,2,5),Color.BLACK)
	if game.plague:
		_panel(Rect2(396,24,488,70))
		_center("%d   /   %s" % [game.peal,game.plague.TITLE.to_upper()],51,21,GOLD)
		var tip: String = game.plague.TIP
		if game.peal == 7:
			var until: float = game.plague.time_to_impact(game.player.position,game.plague_age)
			if until < 0:
				tip = "Dobij królową!"
			elif until < 0.32:
				tip = "SPACJA   /   SKOCZ TERAZ!"
		_center(tip,79,18,TEXT)
	_condition()
	_text(str(game.life),151,656,14,MINT if game.life > 40 else RED,true)
	_evade()
	if game.testing:
		_panel(Rect2(976,24,278,38))
		var status := "wł." if game.immortal else "wył."
		_text("TEST   /   I   Nieśmiertelność: "+status,992,49,15,MINT if game.immortal else DIM,true)
	_sight(boss.kick)
	_panel(Rect2(954,630,300,64))
	_text("CHŁODZENIE" if boss.cooling else "LPM    /    KADZIELNICA",972,658,16,RED if boss.cooling else GOLD,true)
	_panel(Rect2(972,672,264,7),Color("465256"))
	_panel(Rect2(972,672,264*boss.heat,7),RED if boss.heat > 0.75 or boss.cooling else GOLD)
	var face: Vector3 = game.camera.to_local(boss.to_global(boss.HEAD))
	if face.z >= 0 or absf(face.x) > -face.z*1.35 or absf(face.y) > -face.z*0.75:
		var direction := Vector2(face.x,-face.y).normalized()
		if face.z >= 0:
			direction = Vector2.RIGHT if face.x >= 0 else Vector2.LEFT
		var point := Vector2(640,360) + direction*214
		for side in [-1,1]:
			draw_line(point,point-direction.rotated(0.55*side)*18,GOLD,4,true)
	if boss.impact_in > 0:
		var danger: bool = boss.threatened(game.player.position)
		var tip := "RÓJ   /   Uskocz w bok" if boss.swarm else "ŻĄDŁO   /   Odbiegnij"
		var color := RED if danger else MINT
		_panel(Rect2(429,525,422,56))
		_center("%s     %.1f s" % [tip if danger else "POZA ZASIĘGIEM",ceilf(boss.impact_in*10)/10],560,21,color)
		_panel(Rect2(429,578,422*boss.impact_in/(1.1 if boss.swarm else 1.0),3),color)
	elif boss.age < 5:
		_center("Celuj w twarz. Przytrzymaj LPM, żeby strzelać.",660,19,GOLD)

func _primary_label() -> String:
	return "Powtórz walkę"

func _result() -> void:
	_panel(Rect2(0,0,1280,720),Color(0.01,0.03,0.04,0.78))
	_center("ZŁOTY PLAC    /    ROGI  %d/7" % game.peal,145,18,GOLD)
	if game.state == "pause":
		_center("Pauza",224,56)
		_center("Celuj w twarz królowej. Puść LPM między seriami, żeby schłodzić karabin.",289,21,MINT)
		_center("Gdy królowa szykuje żądło, odbiegnij. Przed rojem uskocz w bok.",329,19)
		_center("Każde nacięcie na pasku zdrowia to kolejny róg i nowa plaga.",365,19,GOLD)
		_center("%s   ruch       Mysz   widok       Shift   sprint       Spacja   skok" % Keys.movement(),411,19)
		_center(EVADE_TIP % Keys.label(KEY_Q),453,19,MINT)
	else:
		_center("Porażka",265,55,RED)
		var hint := "Odbiegnij przed uderzeniem żądła. Przed rojem uskocz w bok."
		if game.plague:
			hint = "%s: %s" % [game.plague.TITLE,game.plague.TIP]
		_center(hint,338,22)
		_center("Zaczniesz walkę od nowa z pełnym zdrowiem.",389,19,MINT)
