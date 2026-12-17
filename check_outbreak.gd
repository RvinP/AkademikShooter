extends SceneTree

const Boss = preload("res://outbreak.gd")
const Routes = preload("res://swarm_routes.gd")
const DT := 1.0 / 30.0

var cave := Node3D.new()
var routes: Routes
var boss: Boss
var player: Vector3
var hits := 0
var wounds: Array[int] = []
var cues: Array[String] = []
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _rock(center: Vector3, size: Vector3) -> void:
	var rock := StaticBody3D.new()
	rock.position = center
	cave.add_child(rock)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collision.shape = box
	rock.add_child(collision)

func _start(wave: int, spawn: Vector3) -> void:
	if boss:
		boss.free()
	hits = 0
	wounds.clear()
	cues.clear()
	boss = Boss.new()
	root.add_child(boss)
	boss.damage.connect(func(amount: int):
		hits += 1
		wounds.append(amount))
	boss.attack.connect(func(cue: String): cues.append(cue))
	boss.setup(wave, spawn, routes, cave)

func _tick(count: int) -> void:
	for frame in count:
		boss.advance(DT, player)

func _acid() -> void:
	player = Vector3(2.55, 0, -8)
	var spot := player
	_start(1, Vector3(0, 0, -16))
	_tick(35)
	var form := boss._form
	_expect(form.spit.visible and cues == ["spit"] and hits == 0, "Widoczny pocisk przed trafieniem")
	var pos := form.spit.position
	var blade := form.butcher.blade
	var stance := blade.global_transform
	await physics_frame
	await physics_frame
	_expect(pos == form.spit.position and stance == blade.global_transform, "Pauza lotu i sylwetki")
	player = Vector3(4.5, 0, -8)
	_tick(31)
	_expect(hits == 0 and not form.spit.visible, "Unik za skałą chroni przed trafieniem")
	player = spot
	_tick(1)
	_expect(hits == 1, "Powrót w miejsce upadku kwasu parzy")
	_tick(26)
	_expect(hits == 2, "Kałuża wciąż niebezpieczna")
	_start(1, Vector3(0, 0, -16))
	_tick(65)
	_expect(hits == 1 and not boss._form.spit.visible, "Kwas trafia nieruchomy cel")

func _cleaver() -> void:
	var spawn := Vector3(0, 0, -12)
	player = spawn + Vector3.BACK * 1.5
	_start(1, spawn)
	var blade := boss._form.butcher.blade
	_tick(34)
	var raised := blade.global_transform
	_expect(raised.origin.y > 2.8 and cues.is_empty() and not hits, "Rzeźnik podnosi tasak przed ciosem")
	await physics_frame
	_expect(blade.global_transform == raised, "Pauza zatrzymuje zamach")
	_tick(6)
	_expect(cues == ["heavy"] and not hits, "Świst przed zetknięciem ostrza z celem")
	_tick(6)
	_expect(wounds == [22] and blade.global_position.y < 1.4, "Ostrze trafia stojącego gracza")
	_tick(20)
	_expect(hits == 1, "Powrót ramienia nie zadaje obrażeń")
	_tick(52)
	_expect(wounds == [22, 22] and cues == ["heavy", "heavy"], "Po odpoczynku rzeźnik ponawia cios")
	_start(1, spawn)
	_tick(34)
	player += Vector3.LEFT * 1.25
	_tick(24)
	_expect(cues == ["heavy"] and not hits, "Krok w bok w zasięgu tasaka omija ostrze")
	_tick(64)
	_expect(wounds == [22] and boss.target().x < -0.1, "Po chybieniu rzeźnik wraca do pościgu")
	player = spawn + Vector3.BACK * 1.5
	_start(1, spawn)
	_tick(34)
	player.z += 1.6
	_tick(19)
	_expect(cues == ["heavy"] and not hits, "Odskok poza zasięg ostrza chroni przed ciosem")
	player = Vector3(2.65, 0, -8)
	_start(1, Vector3(1.7, 0, -8))
	_tick(34)
	player.x = 3.84
	_expect(not routes.clear(boss.target(), player + Vector3.UP), "Osłona leży między tasakiem a graczem")
	_tick(19)
	_expect(not hits and cues == ["heavy"], "Tasak nie rani przez skałę")

func _worm() -> void:
	player = Vector3.ZERO
	var spawn := Vector3.BACK * 7.0
	_start(2, spawn)
	_tick(3)
	_expect(boss._form.head.position.y < 0 and not boss.target().is_finite(), "Nie można trafić robaka pod ziemią")
	_tick(13)
	var head := boss.target()
	_expect(head.y > 2.0 and head.distance_to(spawn) < 3.0 and boss._form._segments[3].visible, "Głowa i odwłok wystrzeliwują z ziemi w pobliżu gracza")
	for frame in 150:
		_tick(1)
		head = boss.target()
		_expect(head.is_finite() and routes.clear(player + Vector3.UP, head), "Odsłonięta głowa pozostaje w zasięgu strzału na otwartej przestrzeni")
		if hits:
			break
	_expect(wounds == [16] and cues == ["stomp"] and head.distance_to(player + Vector3.UP) < 2.8, "Robak dosięga nieruchomego gracza na dnie jaskini")

func _corral(trapped: bool) -> void:
	player = Vector3(0, 0, 13)
	_start(2, player + Vector3.BACK * 7.0)
	_tick(34)
	var worm := boss._worm
	var exit := player + Vector3.RIGHT * 5.0
	var approach := boss.target()
	var offset := 0.0
	for i in 100:
		player = player.move_toward(exit, 4.5 * DT)
		_tick(1)
		var nearest := Geometry3D.get_closest_point_to_segment(boss.target(), approach, player + Vector3.UP)
		offset = maxf(offset, nearest.distance_to(boss.target()))
		if worm.charge > 0.01:
			break
	_expect(offset > 2.3 and boss.target().x > player.x + 1.5, "Robak wyprzedza bieg w prawo i zachodzi z boku")
	_expect(worm.charge > 0 and not hits and cues.is_empty(), "Szczęki ostrzegają przed uderzeniem")
	var origin := boss.target()
	var jaw := boss._form._limbs.front() as Node3D
	var angle := jaw.rotation.x
	await physics_frame
	_expect(angle == jaw.rotation.x and boss.target() == origin, "Pauza zatrzymuje zasadzkę")
	var tail := worm.spine[10]
	var trap := Vector3(tail.x, 0, tail.z)
	var escape := player + Vector3.FORWARD * 4.1
	var goal := trap if trapped else escape
	_expect(routes.clear(player + Vector3.UP, goal + Vector3.UP), "Droga odskoku prowadzi przez środek groty")
	for i in 56:
		player = player.move_toward(goal, 8.5 * DT)
		_tick(1)
		if i == 16:
			_expect(not hits and jaw.rotation.x < angle - 0.42 and worm.barbs > 0.61, "Kolce i szczęki ostrzegają przed obrażeniami")
	if trapped:
		_expect(wounds == [10] and player.distance_to(origin) > 2.1, "Rozżarzone kolce odcinają odwrót z dala od paszczy")
	else:
		_expect(not hits, "Unik w otwartą stronę chroni przed paszczą i kolcami")
	_expect(cues == ["stomp"], "Tylko jeden wypad na zasadzkę")
	var cycle := Boss.Worm.WINDUP + Boss.Worm.STRIKE + Boss.Worm.RECOVER
	_tick(ceili(cycle / DT) - 56)
	_expect(is_zero_approx(worm.barbs), "Kolce gasną po wypadzie")
	for i in 130:
		_tick(1)
		if cues.size() > 1:
			break
	_expect(cues.size() == 2, "Po wycofaniu robak zastawia kolejną pułapkę")

func _corner() -> void:
	player = Vector3(3.84, 0, -8)
	var worm := Boss.Worm.new(routes, Vector3(2.55, 1, -8))
	var harm := 0
	for i in 152:
		var old := worm.head
		harm = worm.advance(DT, player, i * DT)
		_expect(routes.clear(old, worm.head), "Zasadzka nie przenika przez narożnik")
		if harm:
			break
	_expect(harm == 16 and routes.clear(worm.head, player + Vector3.UP), "Najpierw okrąża skałę, potem gryzie")

func _pillar() -> void:
	player = Vector3(-3, 0, -15.25)
	_start(3, Vector3(-3, 0, -22))
	_tick(28)
	var growth := boss._form.growths[0]
	_expect(growth.visible and growth.position.distance_to(player + Vector3.UP) < 1.4, "Zaraza rośnie na wąskim boku filaru przy graczu")
	_expect(routes.clear(player + Vector3.UP, growth.position) and not routes.clear(growth.position, growth.position - Vector3.BACK * 0.2), "Narośl wyrasta ze skały od strony gracza")
	_tick(18)
	player = Vector3(0, 0, 14)
	_tick(36)
	_expect(growth.scale.x > 0.9 and not boss._form.growths[1].visible, "Gdy gracz odbiegnie od skał, stara narośl nie kurczy się i nie rośnie nowa")

func _open_cave() -> void:
	player = Vector3(0, 0, 14)
	_start(3, player + Vector3.BACK * 7.0)
	for frame in 90:
		_tick(1)
		var core := boss.target()
		_expect(core.is_finite() and routes.clear(player + Vector3.UP, core), "Rdzeń można ostrzelać także z dala od skał")
	_expect(wounds == [14] and cues == ["snare"] and boss.target().distance_to(player) < 3.0, "Sam rdzeń ściga i rani gracza na otwartej przestrzeni")

func _plague() -> void:
	var beside := Vector3(2.4, 0, -8)
	player = beside
	_start(3, Vector3(0, 0, -8))
	_tick(2)
	var first := boss._form.growths[0]
	var small := first.scale.x
	player = Vector3(0, 0, -18)
	_tick(27)
	_expect(first.visible and first.scale.x > small and first.position.distance_to(beside + Vector3.UP) < 1.1, "Rozrost na najbliższej skale")
	_expect(not routes.clear(first.position, first.position - first.basis.z * 0.2), "Tkanka przytwierdzona do rzeczywistej przeszkody")
	var lash := boss._form.lashes[1]
	var barb := lash.get_child(1) as Node3D
	player = Vector3(0.32, 0, -8)
	_tick(14)
	_expect(lash.visible and not hits, "Narośl celuje w gracza w grocie")
	player = Vector3(4.48, 0, -8)
	_tick(26)
	_expect(cues == ["snare"] and not hits and barb.global_position.x < first.position.x, "Macka nie sięga przez skałę")
	player = Vector3(0, 0, -18)
	_tick(48)
	_expect(first.visible and boss._form.growths[1].visible, "Stara narośl trwa po rozsianiu kolejnej")
	player = Vector3(0.32, 0, -8)
	_tick(16)
	var coiled := barb.global_position
	_expect(lash.visible and not hits and coiled.distance_to(player + Vector3.UP) > 1.0, "Macka wysuwa się przed uderzeniem")
	await physics_frame
	_expect(coiled == barb.global_position, "Pauza zatrzymuje mackę")
	_tick(12)
	_expect(cues == ["snare", "snare"] and not hits, "Uderzenie nie trafia przed kontaktem")
	_tick(6)
	_expect(wounds == [14] and boss.target().distance_to(player) > 3.5 and barb.global_position.distance_to(player + Vector3.UP) < 0.4, "Pazur starej narośli trafia z dala od rdzenia")
	_tick(15)
	_expect(not lash.visible and hits == 1, "Macka cofa się bez kolejnego trafienia")
	var old: WeakRef = weakref(first)
	boss.queue_free()
	await process_frame
	await process_frame
	_expect(old.get_ref() == null, "Po zabiciu zarazy narośle znikają")
	player = Vector3(1.5, 0, -8)
	_start(3, Vector3(0, 0, -8))
	_tick(46)
	_expect(boss._form.lashes[0].visible and not hits, "Rdzeń zapowiada wypad")
	player.z -= 1.8
	_tick(26)
	_expect(cues == ["snare"] and not hits, "Unik przed mackami rdzenia i skały")
	_tick(90)
	_expect(wounds == [14], "Jedna rana mimo równoczesnych uderzeń")

func _run() -> void:
	root.add_child(cave)
	_rock(Vector3(0, -0.5, 0), Vector3(48, 1, 72))
	_rock(Vector3(3.2, 2, -8), Vector3(0.4, 4, 4))
	_rock(Vector3(-3, 2, -18), Vector3(2, 4, 3))
	routes = Routes.new(cave, Rect2(-24, -36, 48, 72))
	await _acid()
	await _cleaver()
	_worm()
	await _corral(true)
	await _corral(false)
	_corner()
	_pillar()
	_open_cave()
	await _plague()
	print("CHECK_OUTBREAK: failed=", failures)
	quit(int(failures != 0))
