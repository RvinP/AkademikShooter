extends "res://night_hud.gd"

const THREATS := ["Pęka posadzka", "Fala uderzeniowa", "Ognisty deszcz"]
const DIAL := Vector2(436,582)

func _play() -> void:
	var tracking_only := -0.42*smoothstep(0.82,1.0,game.surge)
	var swell := smoothstep(0.15,1.0,maxf(game.warning,game.surge))
	var silver: float = swell*(0.30+0.03*game.peal)
	tape.set_shader_parameter("shock",game.hurt/0.65 if game.hurt > 0 else tracking_only)
	tape.set_shader_parameter("trance",lerpf(silver,0.64,smoothstep(0,0.75,game.flood)))
	if game.peal == 7 and game.until_impact <= 0:
		return
	_panel(Rect2(26,24,302,78))
	_text("ZŁOTY PLAC    /    TRĄBA  %d/7" % game.peal,44,50,16,GOLD,true)
	var threat: String = "Sąd ostateczny" if game.peal == 7 else THREATS[(game.peal-1)%3]
	_text(threat,44,84,22,TEXT,true)
	for i in 7:
		_panel(Rect2(26+44*i,99,38,3),GOLD if i < game.peal else Color("465256"))
	_condition()
	_text(str(game.life),151,656,14,MINT if game.life > 40 else RED,true)
	_evade()
	if game.until_impact > 0:
		_guidance()
	else:
		var quiet: float = game.PERIOD-game.WINDUP+game.until_impact
		_panel(Rect2(480,558,320,48))
		_center("Następna trąba za %.1f s" % quiet,589,19,GOLD)
	_panel(Rect2(254,641,772,42))
	_center("%s   ruch       Mysz   widok       Shift   sprint       Spacja   skok       %s   unik       Esc   pauza" % [Keys.movement(),Keys.label(KEY_Q)],670,17)
	if game.testing:
		_panel(Rect2(976,24,278,38))
		var status := "wł." if game.immortal else "wył."
		_text("TEST   /   I   Nieśmiertelność: "+status,992,49,15,MINT if game.immortal else DIM,true)

func _guidance() -> void:
	var distance: float = game.to_circle
	var safe := distance <= 0
	var color := MINT if safe else RED
	_panel(Rect2(396,544,488,76))
	draw_arc(DIAL,24,0,TAU,48,color,2,true)
	if safe:
		draw_circle(DIAL,6,MINT)
	else:
		var local: Vector3 = game.player.to_local(game.refuge)
		var direction := Vector2(local.x,local.z).normalized()
		var tip := DIAL + direction*16
		draw_line(DIAL-direction*14,tip,MINT,3,true)
		for side in [-1,1]:
			draw_line(tip,tip-direction.rotated(side*0.6)*14,MINT,3,true)
		if game.until_impact < 2.0:
			var pulse := 0.22 + 0.13*sin(game.elapsed*12)
			draw_rect(Rect2(0,0,1280,720),Color(RED,pulse),false,36)
	_text("POD OSŁONĄ" if safe else "POZA KRĘGIEM",478,572,14,color,true)
	_text("Zostań w kręgu" if safe else "Biegnij do kręgu   %d m" % ceili(distance),477,603,19,TEXT,true)
	_text("UDERZENIE ZA",748,572,14,DIM,true)
	_text("%.1f s" % (ceilf(game.until_impact*10)/10),748,605,27,color,true)
	_panel(Rect2(396,617,488*game.warning,3),color)

func _primary_label() -> String:
	return "Powtórz plac"

func _result() -> void:
	_panel(Rect2(0,0,1280,720),Color(0.01,0.03,0.04,0.78))
	_center("ZŁOTY PLAC    /    TRĄBA  %d/7" % game.peal,145,18,GOLD)
	if game.state == "pause":
		_center("Pauza",224,56)
		_center("Przetrwaj siedem uderzeń. Za każdym razem znajdź nowy świetlisty krąg.",293,21,MINT)
		_center("Strzałka pokazuje kierunek biegu. Zostań w kręgu do uderzenia. Skok nie chroni.",337,19)
		_center("%s   ruch       Mysz   widok       Shift   sprint       Spacja   skok" % Keys.movement(),411,19)
		_center(EVADE_TIP % Keys.label(KEY_Q),453,19,MINT)
	else:
		_center("Porażka",265,55,RED)
		_center("W chwili uderzenia musisz być w świetlistym kręgu.",338,22)
		_center("Zaczniesz od pierwszej trąby z pełnym zdrowiem.",389,19,MINT)
