extends SceneTree

const Campus = preload("res://night_campus.gd")
const Routes = preload("res://swarm_routes.gd")
const Colossi = preload("res://colossi.gd")
const DT := 1.0 / 30.0

var failures := 0
var harm := 0
var impacts := 0
var giants: Colossi
var routes: Routes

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
	harm = 0
	impacts = 0
	giants.damage.connect(func(amount: int): harm += amount)
	giants.stomp.connect(func(): impacts += 1)

func _hold(frames: int, player: Vector3) -> void:
	for frame in frames:
		giants.advance(DT, player)

func _run() -> void:
	var campus := Campus.new()
	root.add_child(campus)
	var night := preload("res://coven_night.gd").new()
	root.add_child(night)
	night.setup(campus)
	routes = Routes.new(campus, Rect2(-24, -16, 48, 55))
	await physics_frame
	var space := campus.get_world_3d().direct_space_state
	for edge in [Vector3(26, 8.5, 23), Vector3(-26, 8.5, 23), Vector3(0, 8.5, 42), Vector3(0, 8.5, -19)]:
		var inside := Vector3(0, 8.5, 23) if edge.z > 0 else Vector3(0, 8.5, -5)
		var ray := PhysicsRayQueryParameters3D.create(inside, edge, 1)
		_expect(not space.intersect_ray(ray).is_empty() and not routes.clear(inside, edge), "Granica skoku: %s" % edge)
	_start()
	var boots := Colossi.BOOTS
	var start := giants.targets().duplicate()
	_expect(start[0].x < -5 and start[1].x > 5 and absf(start[0].z - start[1].z) > 2, "Dwa olbrzymy po bokach drogi po buty")
	for core in start:
		_expect(core.y > 8 and core.y < 10 and routes.clear(boots + Vector3.UP * 9, core), "Widoczny rdzeń na wysokości skoku")
	var rig: Skeleton3D = giants.find_children("*", "Skeleton3D", true, false)[0]
	var spine := rig.find_bone("Spine")
	var idle := rig.get_bone_pose(spine)
	_hold(239, boots + Vector3.UP)
	var animated := rig.get_bone_pose(spine)
	_expect(not animated.is_equal_approx(idle), "Olbrzymy oddychają przed rozpoczęciem pościgu")
	_expect(not giants.boots and giants.grace > 0 and not impacts and not harm, "Nie można zabrać butów w locie; osiem sekund ochrony")
	var frozen := giants.targets().duplicate()
	var grace := giants.grace
	await physics_frame
	await physics_frame
	_expect(giants.targets() == frozen and giants.grace == grace and rig.get_bone_pose(spine).is_equal_approx(animated), "Pauza zatrzymuje olbrzymy i odliczanie")
	_hold(100, Vector3(0, 0, 36))
	_expect(not giants.boots and giants.grace == 0 and impacts > 0 and harm > 0, "Po odliczaniu bez butów grożą rzuty gruzem")
	giants.advance(DT, boots + Vector3.RIGHT * 1.3)
	_expect(giants.boots, "Buty pozostają po odliczaniu")
	_start()
	giants.advance(DT, boots)
	_expect(giants.boots and giants.grace == 0, "Zabranie butów kończy ochronę")
	giants.wound(1, 12)
	_hold(24, Vector3(0, 0, 36))
	_expect(not harm and not impacts, "Zamach przed rzutem daje czas na unik")
	_hold(43, Vector3(8, 0, 36))
	_expect(not harm and impacts == 1, "Uskok omija gruz")
	var cover := Vector3(6, 0, -6)
	_hold(270, cover)
	_expect(not harm and giants.targets()[0].z > 8, "Fasada zatrzymuje olbrzyma i jego ataki")
	var close := Vector3(0, 0, 13)
	var before := impacts
	_hold(18, close)
	_hold(16, close + Vector3.UP * 5)
	_expect(impacts == before + 1 and not harm, "Skok pozwala uniknąć fali uderzeniowej")
	_hold(120, close)
	_expect(harm >= 34, "Powrót do stóp olbrzyma naraża na tupnięcie")
	giants.wound(0, 4)
	_expect(giants.hp == [8, 0] and giants.targets()[0].is_finite() and giants.targets()[1] == Vector3.INF, "Śmierć drugiego nie zmienia indeksu pierwszego")
	giants.wound(0, 100)
	var final_harm := harm
	_hold(150, close)
	_expect(giants.hp == [0, 0] and giants.targets() == [Vector3.INF, Vector3.INF] and harm == final_harm and not giants.is_queued_for_deletion(), "Po obu zabójstwach nie zostają ataki")
	print("CHECK_COLOSSI: failed=", failures)
	quit(int(failures != 0))
