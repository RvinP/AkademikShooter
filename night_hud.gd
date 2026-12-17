extends "res://hud.gd"

const Keys = preload("res://bindings.gd")
const EVADE_TIP := "%s   Unik w kierunku ruchu lub do przodu, także w locie. Pełny łuk oznacza gotowość."

func _play() -> void:
	if game.hurt > 0.28:
		draw_rect(Rect2(0,0,1280,720), Color(0.85,0.12,0.04,game.hurt-0.28),false,58,true)
	if game.nova > 0:
		_panel(Rect2(0,0,1280,720), Color(MINT,game.nova*game.nova*0.24))
	_sight(game.nova,551)
	_evade()
	_panel(Rect2(1088,24,166,72))
	_text("NAPASTNICY", 1108, 49, 15, DIM, true)
	_text(str(game.swarm.living), 1107, 81, 26, TEXT, true)
	_condition()
	_text(str(game.life), 151, 656, 14, MINT if game.life > 40 else RED, true)
	var left := 820 - 22 * maxi(0,game.hotbar.size() - 4)
	_panel(Rect2(left,630,1254-left,64))
	var selected: String = game.gear.names[game.slot]
	if not game.unlocked[game.slot]:
		selected = "Zbierz sprzęt"
	else:
		var level: int = game.gear.levels[game.slot]
		if level > 0:
			selected += " +%d" % level
		if game.Props.GROWTH[game.slot] > 0:
			selected += "   %.1f m" % game.Props.reach(game.slot,level)
	_text("LPM   " + selected, left+20, 656, 17)
	_text("PPM   Supernowa   %d" % game.charges, left+20, 682, 17, MINT if game.charges else DIM)
	for i in game.hotbar.size():
		var kind: int = game.hotbar[i]
		var ink := GOLD if kind == game.slot else TEXT
		var x: int = 1222 - 22 * (game.hotbar.size()-1-i)
		_text(str(i+1),x,656,16,ink,true)
		if kind == game.slot:
			_panel(Rect2(x-2,661,14,2),GOLD)
	var wait_time: float = game.next_use[game.slot] - game.elapsed
	if wait_time > 0:
		_panel(Rect2(left,691,(1254-left)*(1-wait_time/game.INTERVALS[game.slot]),3), MINT)
	if game.elapsed < 5 and game.message_time <= 0:
		var hint_y := 555
		_panel(Rect2(437,hint_y,406,39))
		_center("Shift  Sprint    Spacja  Skok    %s  Unik    Esc/%s  Pauza" % [Keys.label(KEY_Q),Keys.label(KEY_P)], hint_y+26, 16)

func _evade() -> void:
	var center := Vector2(640,360)
	var progress: float = 1.0 - game.evade_wait/game.EVADE_COOLDOWN
	var color := MINT if is_zero_approx(game.evade_wait) else GOLD
	draw_arc(center,27,PI/3,2*PI/3,16,INK,5,true)
	draw_arc(center,27,PI/3,(1+progress)*PI/3,16,color,2.5,true)

func _pointer() -> void:
	var target: Vector3 = game.player.to_local(game.waypoint)
	var direction := Vector2(target.x,target.z)
	var tip := Vector2(394,51) + direction.normalized()*14
	for side in [-1,1]:
		draw_line(tip,tip-direction.normalized().rotated(side*0.52)*24,MINT,4,true)
	_text("%2d m" % ceili(direction.length()), 375, 84, 15, MINT)

