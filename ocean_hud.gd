extends "res://night_hud.gd"

const CENTER := Vector2(640,360)
const SWIM := "Spacja   w górę      Ctrl   w dół"
const NAMES := ["Lewiatan","Oko otchłani","Płaszcz","Wstęga","Dzwon","Korona"]
const TRAITS := ["Pojedynczy grot","Wachlarz grotów","Szybka seria","Trafienie uszczelnia skafander"]

func _ready() -> void:
	super()
	tape.shader = preload("res://ocean_lens.gdshader")
	tape.set_shader_parameter("patina",preload("res://siege_patina.png"))

func _primary_label() -> String:
	return "Powtórz ocean" if game.state == "won" else "Ponów starcie"

func _play() -> void:
	var age: float = game.elapsed-game.entered
	var dive := 0.0
	if game.deep:
		dive = 1.0-smoothstep(0,0.42,age)
	if game.transition > 0:
		dive = smoothstep(1.37,2.14,game.COLLAPSE-game.transition)
	tape.set_shader_parameter("t",game.elapsed)
	tape.set_shader_parameter("dive",dive)
	tape.set_shader_parameter("shock",game.hurt/0.65)
	if game.transition > 0:
		if game.hit_time > 0:
			_sight(0.0)
		return
	if game.crossing:
		if game.route.revealing:
			return
		_channel()
	else:
		_encounter()
		_bearing(game.stage.aim)
	_sight(smoothstep(game.reload_span-0.23,game.reload_span,game.reload_left) if game.reload_left > 0 else 0.0)
	_evade()
	_condition()
	_text(str(game.life),151,656,14,MINT if game.life > 40 else RED,true)
	var dodge := "%s   unik" % Keys.label(KEY_Q)
	if game.deep:
		_suit()
		_center(dodge+"      "+SWIM,670,17)
		if not game.crossing and not game.leaking and age < 2.6:
			_center("Punkt kontrolny",623,18,GOLD)
	else:
		_center("%s   ruch      Mysz   celowanie      %s      Esc   pauza" % [Keys.movement(),dodge],670,17)
	_loadout()
	if game.testing:
		_panel(Rect2(26,24,284,64))
		_text("TEST",42,49,15,GOLD,true)
		_text("I    Nieśmiertelność: "+("wł." if game.immortal else "wył."),100,49,15,MINT if game.immortal else DIM,true)
		_text("B   Superstrzał: "+("wł." if game.smite else "wył."),100,75,15,GOLD if game.smite else DIM,true)

func _channel() -> void:
	var route = game.route
	var distance: float = game.camera.global_position.distance_to(route.goal)
	_center("Zejście %d z 6    /    Płyń do światła    %d m" % [game.encounter+1,ceili(distance)],43,20,MINT)
	_center(_course(route.goal),77,19)
	_bearing(route.goal,MINT)
	if not route.taken:
		var loot: String = game.gear.kind_name(game.encounter+1) if game.encounter < 3 else "Powietrze"
		_supply(route.wreck,"Wrak   /   "+loot)

func _course(point: Vector3) -> String:
	var line: Vector3 = game.player.global_basis.transposed() * (point-game.camera.global_position)
	var keys := ""
	if absf(line.z) > 2:
		keys = Keys.label(KEY_W if line.z < 0 else KEY_S)
	if absf(line.x) > 2:
		keys += "   "+Keys.label(KEY_A if line.x < 0 else KEY_D)
	if absf(line.y) > 2:
		keys += "   Ctrl" if line.y < 0 else "   Spacja"
	return keys.strip_edges()

func _suit() -> void:
	_panel(Rect2(1088,24,166,38))
	_text("Głębia   %d m" % roundi(game.depth()),1105,49,17,MINT,true)
	_panel(Rect2(208,630,174,64))
	_text("POWIETRZE",225,656,13,DIM,true)
	var color := RED if game.leaking else MINT
	_text("%d%%" % ceili(game.air),319,656,14,color,true)
	_panel(Rect2(225,668,140,10),Color("465256"))
	_panel(Rect2(225,668,1.4*game.air,10),color)
	if not game.leaking:
		return
	if not game.crossing and game.canister.visible:
		_supply(game.canister.global_position,"Zbiornik")
	_panel(Rect2(406,573,468,49))
	if game.patch > 0:
		_center("Uszczelnianie   %d%%" % floori(game.patch*100),603,19,MINT)
		_panel(Rect2(406,618,468*game.patch,4),MINT)
	else:
		_center("Wyciek! Napraw skafander: trzymaj %s przez 2 s." % Keys.label(KEY_R),604,18,RED)

func _supply(point: Vector3, label: String) -> void:
	_bearing(point,GOLD)
	var distance := ceili(game.camera.global_position.distance_to(point))
	_center("%s     %d m      %s" % [label,distance,_course(point)],555,17,GOLD)

func escape_course() -> String:
	var boss = game.stage
	var eye: Vector3 = game.camera.global_position
	var side := 1.0 if boss.locked_at.x <= 0 else -1.0
	var offset := Vector2(eye.x-boss.locked_at.x,eye.y-boss.locked_at.y if game.encounter == 4 else 0.0)
	if offset.x*side < 0 and offset.length_squared() > boss.REACH*boss.REACH:
		return ""
	return _course(eye + Vector3.RIGHT*side*boss.REACH)

func _hint() -> String:
	var boss = game.stage
	if boss.danger > 0 and (game.encounter == 3 or game.encounter == 4):
		var keys := escape_course()
		return boss.hint + ("   Płyń: "+keys if keys else "   Utrzymaj dystans!")
	return boss.hint

func _encounter() -> void:
	var boss = game.stage
	var danger: float = boss.danger
	var tint := GOLD if boss.vulnerable else DIM
	_center("%d z 6    /    %s" % [game.encounter+1,NAMES[game.encounter]],43,20,tint)
	var maximum: int = boss.maximum
	var step := 368.0 / maximum
	for i in maximum:
		var bar := Rect2(456+step*i,55,step-4,5)
		_panel(bar.grow(2))
		if i < boss.health:
			_panel(bar,RED if danger > 0 else tint)
	if danger <= 0:
		_center(boss.hint,88)
		return
	if game.encounter == 5:
		var offset: float = boss.gap_x-game.camera.global_position.x
		if absf(offset) <= boss.GAP_RADIUS:
			_center("Jesteś w luce. Zostań tu!",88,20,MINT)
		else:
			var toward: Vector3 = game.camera.global_position + Vector3.RIGHT*offset
			_center("Fala! Płyń do luki    %s    %d m" % [_course(toward),ceili(absf(offset))],88,20,RED)
	else:
		_center(_hint(),88,19,RED)
	var radius := lerpf(83,38,danger)
	for angle: float in [0.0,PI]:
		draw_arc(CENTER,radius,angle-0.55,angle+0.55,22,INK,6,true)
		draw_arc(CENTER,radius,angle-0.55,angle+0.55,22,RED,3,true)

func _bearing(aim: Vector3, color := TEXT) -> void:
	var local: Vector3 = game.camera.to_local(aim)
	var tip: Vector2
	var dir := Vector2(local.x,-local.y)
	if local.z < 0:
		tip = game.camera.unproject_position(aim)
		if Rect2(35,128,1210,395).has_point(tip):
			if color != TEXT:
				_arrow(tip+Vector2.UP*17,Vector2.DOWN,color)
			return
	else:
		dir.x += local.z if local.x >= 0 else -local.z
	var extent := Vector2(531,139) if color == GOLD else Vector2(584,159)
	tip = CENTER + dir / maxf(absf(dir.x)/extent.x,absf(dir.y)/extent.y)
	_arrow(tip,dir.normalized(),color)

func _arrow(tip: Vector2, direction: Vector2, color: Color) -> void:
	var arrow := direction*19
	for side in [-1,1]:
		var end := tip-arrow.rotated(side*0.52)
		draw_line(tip,end,INK,7,true)
		draw_line(tip,end,color,3,true)

func _loadout() -> void:
	var kind: int = game.weapon
	_panel(Rect2(898,630,356,64))
	var prefix := "" if game.crossing else "LPM   "
	_text(prefix+game.gear.kind_name(kind),915,656,17,TEXT,true)
	_text(TRAITS[kind],915,681,15,DIM)
	for i in game.inventory.size():
		var selected: bool = game.inventory[i] == kind
		var x: int = 1226 - 20*(game.inventory.size()-1-i)
		_text(str(i+1),x,656,16,GOLD if selected else DIM,true)
		if selected:
			_panel(Rect2(x-2,660,14,2),GOLD)
	if game.reload_left > 0:
		_text("%.1f s" % game.reload_left,1194,682,15,GOLD)
		_panel(Rect2(898,690,356*(1.0-game.reload_left/game.reload_span),4),GOLD)
	elif not game.crossing and game.patch == 0:
		_text("Gotów",1186,682,15,MINT)

func _result() -> void:
	_panel(Rect2(0,0,1280,720),Color(0.01,0.03,0.04,0.74))
	if game.state == "pause":
		_center("Wielki Potop",141,56,GOLD)
		if game.testing:
			_center("TEST    /    B   Superstrzał: jedno trafienie w słaby punkt zabija bestię.",65,18,GOLD)
		if game.crossing:
			_center("Płyń do błękitnego światła. Przy złotych lampach znajdziesz zapasy.",209,21,MINT)
		else:
			_center("%s    /    %s" % [NAMES[game.encounter],_hint()],209,21,MINT)
		_center("%s   ruch       Shift   przyspieszenie       Mysz   celowanie" % Keys.movement(),269,19)
		_center("%s   unik w kierunku ruchu lub w bok. Pełny łuk oznacza gotowość." % Keys.label(KEY_Q),307,19)
		_center("Przytrzymaj LPM, by strzelać. Amunicja się nie kończy.",345,19)
		_center("1–4   broń w kolejności zebrania. Poza oceanem ten sprzęt nie działa.",383,19)
		if game.deep:
			_center(SWIM,437,19,MINT)
			_center("Wyciek? Przytrzymaj %s przez 2 s zamiast strzelać albo dopłyń do zbiornika." % Keys.label(KEY_R),475,19)
			_center("Po porażce wrócisz do początku starcia z zapamiętanym sprzętem.",513,18,DIM)
	elif game.state == "won":
		_center("Ocean ucichł",289,62,MINT)
		_center("Sześć bestii pokonanych. Dno na głębokości %d m." % roundi(game.depth()),358,22)
		_center("Czas: %.1f s" % game.elapsed,404,20,DIM)
	else:
		var title := "Głębia cię pochłonęła" if game.deep else "Fale cię pochłonęły"
		_center("Zabrakło powietrza" if game.air == 0 else title,289,54,RED)
		_center("Punkt kontrolny   /   "+NAMES[game.encounter],362,22)
		_center("Wrócisz z pełnym zdrowiem i sprzętem z początku starcia.",403,19,DIM)
