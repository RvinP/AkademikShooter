extends "res://night_hud.gd"

func _play() -> void:
	super()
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
	var place := "POLITECHNIKA" if game.checkpoint else "AKADEMIK"
	_text("%s    /    FALA   %d  Z  %d" % [place,game.wave+1,game.WAVES.size()], 45, 49, 15, GOLD, true)
	if game.props.exit_light.visible:
		if game.must_reenter:
			_text("Wyjdź z bramy i wróć", 44, 80, 20, MINT, true)
			return
		_text("Ucieknij z kampusu" if game.checkpoint else "Biegnij na kampus", 44, 80, 20, MINT, true)
		_pointer()
	else:
		var beaten: int = game.defeated() - game.previous
		var target: int = game.WAVES[game.wave].target
		_text("Pokonaj zombie", 44, 80, 19, TEXT, true)
		_text("%02d  /  %02d" % [beaten,target], 314, 80, 21, MINT, true)
		_panel(Rect2(26,93,414.0*beaten/target,3), MINT)

func _result() -> void:
	_panel(Rect2(0,0,1280,720), Color(0.01,0.03,0.04,0.82))
	if game.state == "pause":
		_center("Oblężenie", 151, 59)
		_center("Pokonaj wyznaczoną liczbę zombie w każdej fali. Potem biegnij do bramy.", 211, 21, MINT)
		_center("%s   ruch       Shift   sprint       Spacja   skok       Mysz   widok" % Keys.movement(), 262, 19)
		_center(EVADE_TIP % Keys.label(KEY_Q), 302, 19, MINT)
		_center("1   Łom       2   Miecz stalowy       3   Gwiazdy       4   Karabin automatyczny", 342, 19)
		_center("5   Pryzmat   /   wachlarz        6   Dzwon   /   krąg        7   Kometa   /   wybuch", 378, 19, GOLD)
		_center("8   Miecz dwuręczny   /   szerokie cięcie        9   Karabin wyborowy   /   pojedynczy strzał", 414, 19)
		_center("LPM   atak (przytrzymaj dla serii)       %s   przeładuj       PPM   Supernowa" % Keys.label(KEY_R), 450, 19, MINT)
		var tip := "Na placu szukaj broni w bocznych alejach. Zielone skrzynki zawierają amunicję." if game.checkpoint else "Lewe skrzydło: Dzwon i miecz dwuręczny. Prawe: Kometa i karabin wyborowy. Zielone skrzynki: amunicja."
		_center(tip, 496, 18, DIM)
		if not game.checkpoint:
			_center("Podnieś runę przy wyjściu. Podejdź do popękanej ściany, wyceluj i naciśnij %s." % Keys.label(KEY_E), 528, 18, MINT)
		_center("ESC   Wznów grę          M   Porzuć bieg", 576, 22, GOLD)
		return
	var won: bool = game.state == "won"
	var place := "Politechnika" if game.checkpoint else "Akademik"
	_center("Udało Ci się uciec!" if won else "Dopadli cię", 263, 57, MINT if won else RED)
	var score: int = game.defeated()
	var time: float = game.elapsed
	if game.checkpoint:
		score += game.checkpoint.score
		time += game.checkpoint.time
	_center("Sześć fal za Tobą" if won else "%s    /    Fala %d" % [place,game.wave+1], 329, 22, GOLD)
	_center("Czas   %.1f s          Pokonani   %d" % [time,score], 391, 24)
	var action := "Od nowa" if won else "Powtórz poziom"
	_center("ENTER   %s          M   Menu" % action, 483, 22, GOLD)
