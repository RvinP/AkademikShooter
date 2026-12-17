extends SceneTree

const Routes = preload("res://swarm_routes.gd")
const Colossi = preload("res://colossi.gd")
const Titan = preload("res://titan_horde.gd")
const DT := 1.0 / 30.0
const START := Vector3(0, 0, 45)

var failures := 0
var harm := 0
var impacts := 0
var giants: Colossi
var routes: Routes
var titans: Array[Titan] = []

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _start() -> void:
	if giants:
		giants.free()
	giants = Colossi.new()
	root.add_child(giants)
	giants.setup(routes)
	titans.clear()
	for child in giants.get_children():
		if child is Titan:
			titans.append(child)
	harm = 0
	impacts = 0
	giants.damage.connect(func(amount: int): harm += amount)
	giants.stomp.connect(func(): impacts += 1)

func _hold(frames: int, player: Vector3) -> void:
	for frame in frames:
		giants.advance(DT, player)

func _run() -> void:
	var arena := Node3D.new()
	root.add_child(arena)
	routes = Routes.new(arena, Rect2(-54, -54, 108, 108))
	_start()
	var boots := Colossi.BOOTS
	var start := giants.targets()
	_expect(start.size() == 24 and giants.remaining == 24 and giants.defeated == 0 and not giants.bosses, "Na początku atakują tylko zwykłe tytany")
	_expect(giants.radius == 19 and giants.hp.count(6) == 24, "Zasięg trafienia i wytrzymałość tytanów")
	var last_angle := -PI
	for i in start.size():
		var core := start[i]
		var angle := atan2(core.x, START.z - core.z)
		_expect(titans[i].is_visible_in_tree() and core.y > 40 and core.y < 85 and core == titans[i].core.global_position, "Widoczny rdzeń tytana %d" % i)
		var actor := titans[i]._actor
		var height := actor.global_basis.y.length() * actor.height
		_expect(is_equal_approx(height, 74.0 + (i * 7 % 13) * 2.8), "Wysokość tytana %d" % i)
		_expect(absf(angle) < 0.9 and angle - last_angle > 0.035, "Osobna linia strzału na starcie: %d" % i)
		last_angle = angle
	var rig: Skeleton3D = titans[0].find_children("*", "Skeleton3D", true, false)[0]
	var spine := rig.find_bone("Spine")
	var idle := rig.get_bone_pose(spine)
	var foot := titans[0].position
	_hold(239, boots + Vector3.UP)
	var animated := rig.get_bone_pose(spine)
	_expect(not animated.is_equal_approx(idle) and titans[0].position == foot, "Tytani oddychają, ale nie ruszają przed końcem ochrony")
	_expect(not giants.boots and giants.grace > 0 and not impacts and not harm, "Nie można zabrać butów w locie; osiem sekund ochrony")
	var frozen := giants.targets().duplicate()
	var grace := giants.grace
	await physics_frame
	await physics_frame
	_expect(giants.targets() == frozen and giants.grace == grace and rig.get_bone_pose(spine).is_equal_approx(animated), "Pauza zatrzymuje tytanów i odliczanie")
	_hold(100, START)
	_expect(not giants.boots and giants.grace == 0 and impacts > 0 and harm > 0, "Po odliczaniu bez butów grożą rzuty gruzem")
	giants.advance(DT, boots + Vector3.RIGHT * 1.3)
	_expect(giants.boots, "Buty pozostają po odliczaniu")
	_start()
	giants.advance(DT, boots)
	_expect(giants.boots and giants.grace == 0, "Zabranie butów kończy ochronę")
	_hold(24, boots)
	var first := titans[0]
	_expect(first.warning.is_visible_in_tree() and first.rock.visible and not harm and not impacts, "Zamach przed rzutem daje czas na unik")
	var mark := first.warning.position
	_hold(15, boots + Vector3.RIGHT * 17)
	_expect(first.warning.position == mark and first.rock.position.y > 20, "Gruz leci na zaznaczone miejsce, nie śledzi uniku")
	_hold(20, boots + Vector3.RIGHT * 17)
	_expect(not harm and impacts == 1 and not first.warning.visible, "Uskok omija gruz")
	for i in range(1, Colossi.COUNT):
		giants.wound(i, 6)
	giants.wound(0, 2)
	_expect(giants.hp[0] == 4 and giants.targets()[0].is_finite() and giants.targets()[1] == Vector3.INF, "Śmierć sąsiada nie zmienia celu")
	var far := Vector3(49, 0, -49)
	_hold(540, far)
	_expect(first.position.x > 36 and first.position.z < -95 and first.position.y == 0, "Pościg wzdłuż nabrzeża bez wejścia na dok")
	_start()
	giants.advance(DT, boots)
	first = titans[10]
	for i in Colossi.COUNT:
		if i != 10:
			giants.wound(i, 10)
	var close := Vector3(0, 0, -50)
	_hold(205, close)
	_expect(first.warning.visible and not first.rock.visible and not harm, "Tupnięcie ma ostrzeżenie bez pocisku")
	_hold(25, close + Vector3.UP * 25)
	_expect(impacts == 1 and not harm, "Lot omija falę uderzeniową")
	_hold(310, close)
	_expect(harm > 0 and harm < 25, "Powrót do stóp tytana naraża na tupnięcie")
	_start()
	giants.advance(DT, boots)
	for i in range(1, Colossi.COUNT):
		giants.wound(i, 6)
	var high := boots + Vector3.UP * 220
	_hold(20, high)
	_expect(giants.danger and titans[0].warning.visible, "Ostrzeżenie przy pułapie lotu")
	giants.wound(0, 3)
	var halted := titans[0].position
	_hold(10, high)
	_expect(titans[0].position == halted and not titans[0].warning.visible and not impacts, "Trafienie przerywa zamach tytana")
	_hold(50, high)
	_expect(impacts == 1 and harm > 0, "Lot wysoko nie chroni przed gruzem")
	_start()
	giants.advance(DT, boots)
	for frame in 390:
		giants.advance(DT, boots.rotated(Vector3.UP, frame * DT * 0.27))
	_expect(impacts > 12 and harm < 50, "Bieg pozwala przetrwać ostrzał całej hordy")
	for i in titans.size():
		for j in i:
			_expect(titans[i].position.distance_to(titans[j].position) > 60, "Tytani nie wchodzą w siebie: %d i %d" % [i, j])
	for i in Colossi.COUNT:
		giants.wound(i, 6)
	giants.wound(0, 10)
	_expect(giants.remaining == 0 and giants.defeated == 24 and not giants.bosses and giants.targets().count(Vector3.INF) == 24, "Seria lub wybuch nie trafia kolejnej fali")
	harm = 0
	impacts = 0
	giants.advance(DT, START)
	_expect(giants.bosses and giants.remaining == 2 and giants.hp == [42, 42] and giants.radius == 30, "Po całej hordzie pojawia się dwóch olbrzymów")
	var pair := giants.targets().duplicate()
	_expect(pair[0].y > 120 and pair[1].y > 120 and pair[0].x < 0 and pair[1].x > 0, "Dwa większe rdzenie wysoko ponad ulicą")
	_hold(36, START)
	_expect(not harm and not impacts and giants.targets()[0].z > pair[0].z, "Olbrzymy ruszają do gracza, bez ataków z poprzedniej fali")
	_hold(30, START)
	_expect(harm > 0 and impacts == 1, "Olbrzym trafia nieruchomy cel")
	giants.wound(0, 42)
	giants.wound(1, 41)
	_expect(giants.remaining == 1 and giants.defeated == 25 and giants.hp == [0, 1] and giants.targets()[0] == Vector3.INF, "Ostatni olbrzym wymaga pełnych obrażeń")
	giants.wound(1, 1)
	var final_harm := harm
	_hold(150, START)
	_expect(giants.remaining == 0 and giants.defeated == 26 and giants.targets() == [Vector3.INF, Vector3.INF] and harm == final_harm and impacts == 1, "Po obu zabójstwach nie zostają ataki")
	print("CHECK_COLOSSI: failed=", failures)
	quit(int(failures != 0))
