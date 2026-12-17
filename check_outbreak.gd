extends SceneTree

const Boss = preload("res://outbreak.gd")
const Dorm = preload("res://night_dorm.gd")
const Routes = preload("res://swarm_routes.gd")
const DT := 1.0 / 30.0

var dorm: Dorm
var routes: Routes
var boss: Boss
var player: Vector3
var hits := 0
var wounds: Array[int] = []
var cues: Array[String] = []
var breaches := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _build() -> void:
	if dorm:
		dorm.free()
	dorm = Dorm.new()
	root.add_child(dorm)
	routes = Routes.new(dorm, Dorm.BOUNDS)

func _open(panel: StaticBody3D) -> void:
	var collision: CollisionShape3D = panel.get_child(0)
	var box: BoxShape3D = collision.shape
	routes.open_panel(collision.global_transform * AABB(-box.size * 0.5, box.size), player)
	dorm.break_panel(panel)

func _start(wave: int, spawn: Vector3) -> void:
	if boss:
		boss.free()
	hits = 0
	wounds.clear()
	cues.clear()
	breaches = 0
	boss = Boss.new()
	root.add_child(boss)
	boss.damage.connect(func(amount: int):
		hits += 1
		wounds.append(amount))
	boss.attack.connect(func(cue: String): cues.append(cue))
	boss.breach.connect(func(panel: StaticBody3D):
		_expect(panel in dorm.panels, "Wyłom tylko w zachowanej ścianie")
		breaches += 1
		_open(panel))
	boss.setup(wave, spawn, routes, dorm)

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
	_expect(hits == 0 and not form.spit.visible, "Unik za ścianą chroni przed trafieniem")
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
	player = Vector3(2.7, 0, -8)
	_start(1, Vector3(1.7, 0, -8))
	_tick(34)
	player.x = 3.84
	_expect(not routes.clear(boss.target(), player + Vector3.UP), "Osłona leży między tasakiem a graczem")
	_tick(19)
	_expect(not hits and cues == ["heavy"], "Tasak nie rani przez ścianę")

func _worm() -> void:
	player = Vector3(11, 0, 19)
	var closed: Vector3 = dorm.panels.back().position
	_open(dorm.panels.front())
	_start(2, player)
	_tick(3)
	var at_window := false
	for window in dorm.windows:
		if boss._form.head.position.distance_to(window + Vector3.UP) < 0.3:
			at_window = true
	_expect(at_window and boss.target() == Vector3.INF, "Głowa w otwartym oknie przed wyłomem")
	_tick(20)
	_expect(boss._form.head.position.y > 1.5 and boss._form._segments[3].visible, "Dżdżownica opada z ruchomym odwłokiem")
	_tick(34)
	_expect(breaches == 1 and dorm.panels.is_empty() and boss.target().is_finite(), "Wyłom przed odsłonięciem głowy")
	_expect(routes.clear(closed + Vector3.FORWARD, closed + Vector3.BACK), "Trasa otwarta w miejscu wyłomu")
	_expect(boss.target().z > closed.z, "Głowa przebiła się do środka, a nie tylko otworzyła ścianę")
	var previous := boss.target()
	for frame in 300:
		_tick(1)
		_expect(routes.clear(previous, boss.target()), "Pościg nie przecina ścian")
		previous = boss.target()
		if hits > 0:
			print("OUTBREAK: worm reached far wing after %.2f s" % ((frame + 58) * DT))
			break
	_expect(hits == 1 and cues.has("stomp") and previous.distance_to(player + Vector3.UP) < 2.8, "Atak w odległym skrzydle")
	_start(2, player)
	_tick(59)
	_expect(breaches == 0 and boss.target().is_finite(), "Oba skróty otwarte przez gracza")
	_build()
	_start(2, player)
	_tick(32)
	_open(dorm.panels.front())
	_tick(27)
	_expect(breaches == 1 and dorm.panels.is_empty() and boss.target().is_finite(), "Zmiana wyłomu po użyciu runy podczas skoku")

func _corral(trapped: bool) -> void:
	player = Vector3(-2, 0, -34)
	_start(2, player)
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
	var escape := player + trap.direction_to(player) * 4.1
	var goal := trap if trapped else escape
	_expect(routes.clear(player + Vector3.UP, goal + Vector3.UP), "Droga odskoku prowadzi przez odkryte podwórze")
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
	var worm := Boss.Worm.new(routes, Vector3(2.7, 1, -8))
	var harm := 0
	for i in 152:
		var old := worm.head
		harm = worm.advance(DT, player, i * DT)
		_expect(routes.clear(old, worm.head), "Zasadzka nie przenika przez narożnik")
		if harm:
			break
	_expect(harm == 16 and routes.clear(worm.head, player + Vector3.UP), "Najpierw okrąża ścianę, potem gryzie")

func _balcony() -> void:
	var arena := Node3D.new()
	root.add_child(arena)
	var floor_shape := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(4, 0.2, 36)
	floor_shape.shape = slab
	floor_shape.position = Vector3(35, 4.7, 43)
	arena.add_child(floor_shape)
	var balcony := Routes.new(arena, Dorm.BOUNDS)
	var worm := Boss.Worm.new(balcony, Vector3(36, 1, 21))
	var upstairs := Vector3(35.6, 4.8, 32)
	var harm := 0
	for i in 130:
		var old := worm.head
		harm += worm.advance(DT, upstairs, i * DT)
		_expect(balcony.clear(old, worm.head), "Robak korzysta z otworu zamiast przenikać przez strop")
	_expect(harm == 16, "Paszcza dosięga nieruchomego celu na piętrze")
	arena.free()

func _plague() -> void:
	var beside := Vector3(2.4, 0, -8)
	player = beside
	_start(3, Vector3(0, 0, -8))
	_tick(2)
	var first := boss._form.growths[0]
	var small := first.scale.x
	player = Vector3(0, 0, -18)
	_tick(27)
	_expect(first.visible and first.scale.x > small and first.position.distance_to(beside + Vector3.UP) < 1.1, "Rozrost na najbliższej ścianie")
	_expect(not routes.clear(first.position, first.position - first.basis.z * 0.2), "Tkanka przytwierdzona do rzeczywistej przeszkody")
	var lash := boss._form.lashes[1]
	var barb := lash.get_child(1) as Node3D
	player = Vector3(0.32, 0, -8)
	_tick(14)
	_expect(lash.visible and not hits, "Narośl celuje w gracza na korytarzu")
	player = Vector3(4.48, 0, -8)
	_tick(26)
	_expect(cues == ["snare"] and not hits and barb.global_position.x < first.position.x, "Macka nie sięga przez ścianę")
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
	_expect(cues == ["snare"] and not hits, "Unik przed mackami rdzenia i ściany")
	_tick(90)
	_expect(wounds == [14], "Jedna rana mimo równoczesnych uderzeń")

func _run() -> void:
	_build()
	await _acid()
	await _cleaver()
	_worm()
	await _corral(true)
	await _corral(false)
	_corner()
	_balcony()
	await _plague()
	print("CHECK_OUTBREAK: failed=", failures)
	quit(int(failures != 0))
