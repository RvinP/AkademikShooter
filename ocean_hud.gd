extends "res://night_hud.gd"

const CENTER := Vector2(640,360)
const SWIM := "Spacja   w górę      Ctrl   w dół"

func _ready() -> void:
	super()
	tape.shader = preload("res://ocean_lens.gdshader")
	tape.set_shader_parameter("patina",preload("res://siege_patina.png"))

func _primary_label() -> String:
	return "Powtórz ocean" if game.state == "won" else "Ponów starcie"

func _play() -> void:
	var age: float = game.elapsed-game.checkpoint_time
	var dive := 0.0
	if game.deep:
		dive = 1.0-smoothstep(0,0.42,age)
	elif game.transition > 0:
		dive = smoothstep(1.37,2.14,game.COLLAPSE-game.transition)
	tape.set_shader_parameter("t",game.elapsed)
	tape.set_shader_parameter("dive",dive)
	tape.set_shader_parameter("shock",game.hurt/0.65)
	if game.transition > 0:
		if game.hit_time > 0:
			_sight(0.0)
		return
	_encounter()
	_bearing(game.stage.aim)
	_sight(smoothstep(game.RELOAD-0.23,game.RELOAD,game.reload_left))
	_evade()
	_condition()
	_text(str(game.life),151,656,14,MINT if game.life > 40 else RED,true)
	_text("%s   Unik" % Keys.label(KEY_Q),219,669,18,MINT if game.evade_wait == 0 else DIM,true)
	if game.deep:
		_center(SWIM,669,17)
		if age < 2.8:
			_center("Punkt kontrolny   /   Głębia",633,18,GOLD)
	elif age < 6:
		_center("%s   ruch      Mysz   celowanie      Esc   pauza" % Keys.movement(),669,17)
	_harpoon()
	if game.testing:
		_panel(Rect2(26,24,278,38))
		var status := "wł." if game.immortal else "wył."
		_text("TEST   /   I   Nieśmiertelność: "+status,42,49,15,MINT if game.immortal else DIM,true)

func _encounter() -> void:
	var boss = game.stage
	var danger: float = boss.danger
	var tint := GOLD if boss.vulnerable else DIM
	var label := "Oko otchłani" if game.deep else "Lewiatan"
	_center(label,43,20,tint)
	var maximum: int = boss.maximum
	var step := 368.0 / maximum
	for i in maximum:
		var bar := Rect2(456+step*i,55,step-4,5)
		_panel(bar.grow(2))
		if i < boss.health:
			_panel(bar,RED if danger > 0 else tint)
	_center(boss.hint,88,18,RED if danger > 0 else TEXT)
	if danger <= 0:
		return
	var radius := lerpf(83,38,danger)
	for angle: float in [0.0,PI]:
		draw_arc(CENTER,radius,angle-0.55,angle+0.55,22,INK,6,true)
		draw_arc(CENTER,radius,angle-0.55,angle+0.55,22,RED,3,true)

func _bearing(aim: Vector3) -> void:
	var local: Vector3 = game.camera.to_local(aim)
	if local.z < 0 and Rect2(20,105,1240,509).has_point(game.camera.unproject_position(aim)):
		return
	var dir := Vector2(local.x,-local.y)
	if local.z >= 0:
		dir.x += local.z if local.x >= 0 else -local.z
	var tip := CENTER + dir / maxf(absf(dir.x)/584,absf(dir.y)/229)
	var arrow := dir.normalized()*19
	for side in [-1,1]:
		var end := tip-arrow.rotated(side*0.52)
		draw_line(tip,end,INK,7,true)
		draw_line(tip,end,GOLD,3,true)

func _harpoon() -> void:
	var ready: bool = game.reload_left == 0
	var width: float = 180*(1.0-game.reload_left/game.RELOAD)
	_panel(Rect2(1040,630,214,64))
	_text("LPM   Harpun",1057,657,17,TEXT,true)
	_text("Gotów" if ready else "%.1f s" % game.reload_left,1183,657,15,MINT if ready else GOLD)
	_panel(Rect2(1057,671,180,5),Color("465256"))
	_panel(Rect2(1057,671,width,5),MINT if ready else GOLD)

func _result() -> void:
	_panel(Rect2(0,0,1280,720),Color(0.01,0.03,0.04,0.74))
	if game.state == "pause":
		_center("Wielki Potop",191,56,GOLD)
		_center("Traf w otwartą źrenicę." if game.deep else "Traf harpunem w każde świecące oko.",265,23,MINT)
		_center("%s   ruch       Shift   przyspieszenie       Mysz   celowanie" % Keys.movement(),324,19)
		_center("LPM   strzał z harpunu. Przytrzymaj, żeby strzelać co %.1f s." % game.RELOAD,366,19)
		_center("%s   unik w kierunku ruchu lub w bok. Pełny łuk pod celownikiem oznacza gotowość." % Keys.label(KEY_Q),408,19)
		if game.deep:
			_center(SWIM,450,19,MINT)
	elif game.state == "won":
		_center("Ocean ucichł",289,62,MINT)
		_center("Obie bestie pokonane.   Czas: %.1f s" % game.elapsed,362,22)
	else:
		_center("Głębia cię pochłonęła" if game.deep else "Fale cię pochłonęły",289,54,RED)
		_center("Wrócisz do walki z okiem." if game.deep else "Wrócisz do walki z lewiatanem.",362,22)
