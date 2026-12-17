extends "res://night_hud.gd"

func choose() -> void:
	menu = VBoxContainer.new()
	menu.position = Vector2(59,221)
	menu.add_theme_constant_override("separation",54)
	add_child(menu)
	for i in game.Gear.NAMES.size():
		_option(menu,game.Gear.NAMES[i],KEY_1+i)
	_option(menu,"Wróć do menu",KEY_ESCAPE)
	menu.get_child(0).grab_focus()

func sync_actions() -> void:
	super()
	if game.state == "won":
		actions.position.y = 649
		actions.hide()

func _play() -> void:
	var giants = game.giants
	if game.hurt > 0.28:
		draw_rect(Rect2(0,0,1280,720),Color(0.85,0.12,0.04,game.hurt-0.28),false,58,true)
	_sight(game.swing,547)
	_condition()
	_text(str(game.life),151,656,14,MINT if game.life > 40 else RED,true)
	_evade()
	_panel(Rect2(26,24,414,72))
	if not giants.boots:
		_text("STOCZNIA    /    BUTY ANTYGRAWITACYJNE",44,50,14,MINT,true)
		_text("Do ataku: %.1f s" % giants.grace if giants.grace > 0 else "Biegnij po buty!",44,80,20,GOLD,true)
	else:
		_flight()
		_text("WŁADCY STOCZNI" if giants.bosses else "TYTANI",44,50,15,RED if giants.bosses else GOLD,true)
		_text("Pozostało: %d" % giants.remaining,44,80,21,TEXT,true)
		if giants.bosses:
			for i in giants.hp.size():
				_text("%d PŻ" % giants.hp[i],195+i*77,80,15,RED,true)
	if game.waypoint.is_finite():
		_pointer()
	if giants.danger:
		_panel(Rect2(574,414,132,34))
		var climb: bool = giants.boots and game.player.position.y < giants.KICK_HEIGHT
		_center("W GÓRĘ!" if climb else "UNIK    " + Keys.label(KEY_Q),437,17,RED)
	_panel(Rect2(938,630,316,64))
	_text(game.Gear.NAMES[game.slot],956,656,19,TEXT,true)
	_text("LPM   Strzelaj w rdzenie" if game.airborne() else ("Spacja   Wznieś się na 3 m" if giants.boots else "Znajdź niebieski sygnał"),956,681,16,MINT)
	_panel(Rect2(938,691,316 * (1.0-game.cooldown/game.Gear.INTERVALS[game.slot]),3),GOLD)

func _flight() -> void:
	var altitude: float = game.player.position.y
	var ceiling: float = game.Field.CEILING
	var mode := "ZAWIS"
	if altitude >= ceiling - 0.1:
		mode = "PUŁAP"
	elif altitude < 0.1:
		mode = "NA ZIEMI"
	elif game.player.velocity.y > 0:
		mode = "WZNOSZENIE"
	elif game.player.velocity.y < 0:
		mode = "OPADANIE"
	elif not game.player.velocity.is_zero_approx():
		mode = "LOT"
	_panel(Rect2(973,24,281,72))
	_text(mode,991,50,14,MINT,true)
	_text("%d m" % roundi(altitude),991,80,22,TEXT,true)
	if game.waypoint.is_finite():
		_text("RDZEŃ",1141,50,14,GOLD,true)
		_text("%d m" % roundi(game.waypoint.y),1141,80,22,TEXT,true)
	_panel(Rect2(973,93,281*altitude/ceiling,3),MINT)
	_panel(Rect2(229,630,680,64))
	_text("Spacja   W górę          Ctrl   W dół          Puść oba klawisze, żeby zawisnąć",249,656,17,MINT,true)
	_text("%s   Lot          Shift   Dopalacz          %s   Unik          Esc   Pauza" % [Keys.movement(),Keys.label(KEY_Q)],249,682,16)

func _result() -> void:
	if game.state == "choose":
		draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(601,0),Vector2(528,720),Vector2(0,720)]), PackedColorArray([INK]))
		_text("Stocznia",55,98,57,TEXT,true)
		_text("Wybierz jedną superbroń",59,157,24,GOLD,true)
		_text("Po wyborze masz 8 sekund na bieg po buty.",59,192,18,DIM)
		for i in game.Gear.DESCRIPTIONS.size():
			_text(game.Gear.DESCRIPTIONS[i],60,304+i*110,17,MINT)
		return
	if game.state == "won":
		var time: float = game.flood.time
		if time > 0.9 and time < 3.8:
			_center("WIELKI POTOP",622,24)
		elif time >= game.flood.RESULT:
			_panel(Rect2(0,584,1280,136),Color(0.01,0.03,0.04,0.7))
			_center("Stocznia zdobyta       /       %.1f s       /       Pokonani: %d" % [game.elapsed+game.previous_time,game.previous_score+game.giants.defeated],633,24)
		return
	_panel(Rect2(0,0,1280,720),Color(0.01,0.03,0.04,0.78))
	if game.state == "pause":
		_center("Stocznia",235,58)
		_center("Zdobądź buty przy niebieskim sygnale. Strzelaj w świecące rdzenie z powietrza.",310,21,MINT)
		_center("Spacja   W górę      Ctrl   W dół      Puść oba klawisze, żeby zawisnąć.",360,21)
		_center("%s   Sterowanie      Shift   Dopalacz      %s   Unik      LPM   Ogień" % [Keys.movement(),Keys.label(KEY_Q)],410,19)
		_center("Gdy zobaczysz ostrzeżenie, zmień wysokość lub odleć w bok.",466,19,GOLD)
		return
	_center("Tytani zwyciężyli",249,57,RED)
	_center("Tytani: %d     /     Władcy: %d" % [mini(game.giants.defeated,game.giants.COUNT),maxi(0,game.giants.defeated-game.giants.COUNT)],333,25)
	_center("Czas   %.1f s          Pokonani   %d" % [game.elapsed+game.previous_time,game.previous_score+game.giants.defeated],391,23)
