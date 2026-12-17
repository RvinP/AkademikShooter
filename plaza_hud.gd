extends "res://night_hud.gd"

func _play() -> void:
	var tracking_only := -0.17*smoothstep(0.82,1.0,game.surge)
	var swell := smoothstep(0.15,1.0,game.surge)
	var silver: float = swell*(0.30+0.03*game.peal)
	tape.set_shader_parameter("shock",game.hurt/1.3 if game.hurt > 0 else tracking_only)
	tape.set_shader_parameter("trance",lerpf(silver,0.64,smoothstep(0,0.75,game.flood)))
	if game.flood > 0:
		return
	var boss = game.boss
	var horn: Dictionary = game.HORNS[game.peal-1]
	_panel(Rect2(26,24,348,64))
	var horde: bool = boss.health == 0
	_text("Horda   /   %d" % game.legion.living if horde else horn.title,43,63,21,TEXT,true)
	_text("RÓG  %d/7" % game.peal,276,62,15,GOLD,true)
	var fraction: float = float(game.legion.living)/game.legion.STRENGTH if horde else float(boss.health)/boss.max_health
	_panel(Rect2(26,83,348*fraction,5),RED if fraction <= 0.5 else GOLD)
	if horde and game.legion.buried:
		_text("W dole: %d" % game.legion.buried,43,116,17,GOLD,true)
	if game.plague:
		_panel(Rect2(396,24,488,70))
		_center("%d   /   %s" % [game.peal,game.plague.TITLE.to_upper()],51,21,GOLD)
		var tip: String = game.plague.TIP
		if game.peal == 7:
			var until: float = game.plague.time_to_impact(game.player.position,game.plague_age)
			if until < 0:
				tip = "Szczelina za tobą. Strzelaj w paszczę!"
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
	var arsenal = game.arsenal
	_sight(arsenal.kick)
	_panel(Rect2(954,630,300,64))
	var weapon: String = "%s  +%d" % [arsenal.NAMES[arsenal.current],arsenal.rank[arsenal.current]]
	_text("CHŁODZENIE" if arsenal.cooling else "LPM   /   "+weapon,972,658,16,RED if arsenal.cooling else GOLD,true)
	_panel(Rect2(972,672,264,7),Color("465256"))
	_panel(Rect2(972,672,264*arsenal.heat,7),RED if arsenal.heat > 0.75 or arsenal.cooling else GOLD)
	_powers()
	if not arsenal.offers.is_empty():
		_rewards(arsenal)
	if horde and not game.legion.living:
		return
	var target: Vector3 = game.legion.nearest(game.player.position) if horde else boss.to_global(boss.HEAD)
	var face: Vector3 = game.camera.to_local(target)
	if face.z >= 0 or absf(face.x) > -face.z*1.35 or absf(face.y) > -face.z*0.75:
		var direction := Vector2(face.x,-face.y).normalized()
		if face.z >= 0:
			direction = Vector2.RIGHT if face.x >= 0 else Vector2.LEFT
		var point := Vector2(640,360) + direction*214
		for side in [-1,1]:
			draw_line(point,point-direction.rotated(0.55*side)*18,GOLD,4,true)
	if boss.impact_in > 0:
		var danger: bool = boss.threatened(game.player.position)
		var tip := "RÓJ   /   Uskocz w bok" if boss.swarm else "%s   /   Odbiegnij" % horn.attack
		var color := RED if danger else MINT
		_panel(Rect2(429,525,422,56))
		_center("%s     %.1f s" % [tip if danger else "POZA ZASIĘGIEM",ceilf(boss.impact_in*10)/10],560,21,color)
		_panel(Rect2(429,578,422*boss.impact_in/(1.1 if boss.swarm else 1.0),3),color)

func _powers() -> void:
	var power = game.might
	_panel(Rect2(338,630,604,64))
	var beam := "%.1f s" % power.beam_wait if power.beam_wait > 0 else "Promień"
	var slam := "%.1f s" % power.slam_wait if power.slam_wait > 0 else "Wstrząs"
	var altitude := roundi(game.player.position.y)
	_center("F   %s       PPM   %s       E   %s       R   Kop" % ["Ląduj" if power.flying else "Leć",beam,slam],655,18,GOLD)
	var move := "Spacja / Ctrl   góra / dół" if power.flying else "Shift   sprint     Q   unik"
	_center("%s       %d m       Tab   zmień broń" % [move,altitude],681,16,MINT)
	if game.vaults.crypt:
		_compass(game.vaults.CRYPT,"Krypta",92)
	if game.vaults.house:
		_compass(game.vaults.house.position,"Dom",118)

func _compass(point: Vector3, label: String, y: float) -> void:
	var offset: Vector3 = game.player.to_local(point)
	var angle := atan2(offset.x,-offset.z)
	var center := Vector2(1023,y-5)
	var dir := Vector2.UP.rotated(angle)
	for side in [-1,1]:
		draw_line(center+dir*6,center+dir.rotated(side*2.35)*7,GOLD,2,true)
	var range_m := roundi(Vector2(offset.x,offset.z).length())
	var tip := "%d m" % range_m
	if range_m < 9:
		tip = "R   do −85 m" if point.y < -75 else "Podejdź"
	_text(label+"   /   "+tip,1043,y,16,TEXT,true)

func _rewards(arsenal) -> void:
	var top := 53 if not game.plague else 214
	_center("WYBIERZ   /   +%d" % arsenal.bounty,top-12,16,GOLD)
	for i in 3:
		var id: int = arsenal.offers[i]
		var x := 386+196*i
		_panel(Rect2(x,top,190,57))
		_text(str(i+1)+"   "+arsenal.NAMES[id],x+13,top+23,16,GOLD,true)
		_text(arsenal.TRAITS[id],x+13,top+45,15,TEXT)

func _primary_label() -> String:
	return "Powtórz walkę"

func _result() -> void:
	_panel(Rect2(0,0,1280,720),Color(0.01,0.03,0.04,0.78))
	_center("ZŁOTY PLAC    /    ROGI  %d/7" % game.peal,145,18,GOLD)
	if game.state == "pause":
		_center("Pauza",224,56)
		_center("Siedem bestii. Po każdej tysiąc potworów. Po ostatniej hordzie — Potop.",279,20,MINT)
		_center("LPM   strzał      PPM   promień      1–3   wybór nagrody      Tab / rolka   broń",315,19)
		_center("F   lot      Spacja / Ctrl   góra / dół      E   uderzenie z wysokości      R   kop pod sobą",351,19,GOLD)
		_center("W dole giną biegacze. Leć do domu na wschodzie albo kop pod bazyliką.",388,19)
		_center("%s   ruch       Shift   sprint       Spacja   skok       %s   unik" % [Keys.movement(), Keys.label(KEY_Q)],428,19,MINT)
	else:
		_center("Porażka",265,55,RED)
		var hint := "Gdy bestia szykuje atak, uskocz w bok."
		if game.plague:
			hint = "%s: %s" % [game.plague.TITLE,game.plague.TIP]
		_center(hint,338,22)
		_center("Zaczniesz walkę od nowa z pełnym zdrowiem.",389,19,MINT)
