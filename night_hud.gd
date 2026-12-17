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
	_mission()
	_panel(Rect2(1088,24,166,72))
	_text("NIEUMARLI", 1108, 49, 15, DIM, true)
	_text(str(game.swarm.living), 1107, 81, 26, TEXT, true)
	_condition()
	_text(str(game.life), 151, 656, 14, MINT if game.life > 40 else RED, true)
	var left: int = 925 - 22 * (game.unlocked.size() - 4)
	_panel(Rect2(left,630,1254-left,64))
	var selected: String = game.gear.names[game.slot]
	if not game.unlocked[game.slot]:
		selected = "Zbierz sprzęt"
	elif game.slot == 0:
		selected += "   × %d" % game.bars
	_text("LPM   " + selected, left+20, 656, 17)
	_text("PPM   Supernowa   %d" % game.charges, left+20, 682, 17, MINT if game.charges else DIM)
	for i: int in game.unlocked.size():
		var ink := GOLD if i == game.slot else TEXT
		var x := left+225+22*i
		_text(str(i+1), x, 656, 16, ink if game.unlocked[i] else Color("88999a"), true)
		if i == game.slot and game.unlocked[i]:
			_panel(Rect2(x-2,661,14,2), GOLD)
	var wait_time: float = game.next_use[game.slot] - game.elapsed
	if wait_time > 0:
		_panel(Rect2(left,691,(1254-left)*(1-wait_time/game.intervals[game.slot]),3), MINT)
	if game.elapsed < 5:
		var hint_y := 650 if left > 843 else 579
		_panel(Rect2(437,hint_y,406,39))
		_center("Shift  Sprint     Spacja  Skok     %s  Unik     Esc  Pauza" % Keys.label(KEY_Q), hint_y+26, 16)

func _evade() -> void:
	var center := Vector2(640,360)
	var progress: float = 1.0 - game.evade_wait/game.EVADE_COOLDOWN
	var color := MINT if is_zero_approx(game.evade_wait) else GOLD
	draw_arc(center,27,PI/3,2*PI/3,16,INK,5,true)
	draw_arc(center,27,PI/3,(1+progress)*PI/3,16,color,2.5,true)

func _mission() -> void:
	_panel(Rect2(26,24,414,72))
	_text("NOCNA LISTA    /    PIECZĘCIE   %d / 3" % game.seals, 45, 49, 15, GOLD, true)
	_text("Wróć do bramy" if game.seals == 3 else "Zbierz pieczęcie na dziedzińcu", 44, 80, 19, TEXT, true)
	_pointer()

func _pointer() -> void:
	var target: Vector3 = game.player.to_local(game.waypoint)
	var direction := Vector2(target.x,target.z)
	var tip := Vector2(394,51) + direction.normalized()*14
	for side in [-1,1]:
		draw_line(tip,tip-direction.normalized().rotated(side*0.52)*24,MINT,4,true)
	_text("%2d m" % ceili(direction.length()), 375, 84, 15, MINT)

func _result() -> void:
	_panel(Rect2(0,0,1280,720), Color(0.01,0.03,0.04,0.8))
	if game.state == "pause":
		_center("Pauza", 181, 60)
		_center("Zbierz trzy pieczęcie na dziedzińcu i wróć do bramy.", 249, 22, MINT)
		_center("%s   ruch       Shift   sprint       Spacja   skok       Mysz   widok" % Keys.movement(), 302, 20)
		_center(EVADE_TIP % Keys.label(KEY_Q), 342, 19, MINT)
		_center("1   Łom       2   Miecz widmowy       3   Gwiazdy       4   Karabin iskrowy", 382, 20)
		_center("LPM   atak (przytrzymaj dla iskier)       PPM   Supernowa wokół Ciebie", 422, 20)
		_center("Zbieraj sprzęt i apteczki w biegu. Przeskakuj fale dźwiękowe.", 462, 19, DIM)
		_center("ESC   Wznów rundę          M   Menu", 512, 22, GOLD)
	else:
		var won: bool = game.state == "won"
		_center("Brama otwarta!" if won else "Dopadli cię", 277, 59, MINT if won else RED)
		_center("Czas   %.1f s          Pieczęcie   %d / 3          Nieumarli   %d" % [game.elapsed,game.seals,game.swarm.living], 364, 23)
		_center("ENTER   Spróbuj ponownie          M   Menu", 483, 22, GOLD)
