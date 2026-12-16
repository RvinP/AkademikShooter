extends "res://night_hud.gd"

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
		_center("1   Łom       2   Miecz widmowy       3   Gwiazdy       4   Karabin iskrowy", 342, 19)
		_center("5   Pryzmat   /   wachlarz        6   Dzwon   /   krąg        7   Kometa   /   wybuch", 382, 19, GOLD)
		_center("LPM   użyj sprzętu       PPM   Supernowa", 422, 19)
		var tip := "Na placu sprawdź boczne aleje. W gmachu uważaj na czary demonów." if game.checkpoint else "W połowie korytarza znajdziesz Dzwon w lewym skrzydle, a Kometę w prawym."
		_center(tip, 474, 18, DIM)
		if not game.checkpoint:
			_center("Podnieś runę przy wyjściu. Podejdź do popękanej ściany, wyceluj i naciśnij %s." % Keys.label(KEY_E), 506, 18, MINT)
		_center("ESC   Wznów grę          M   Porzuć bieg", 554, 22, GOLD)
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
