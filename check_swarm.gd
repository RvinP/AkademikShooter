extends SceneTree

const Swarm = preload("res://swarm.gd")
const EYE := Vector3(0, 1.63, 25)
const AIM := Vector3.FORWARD
const DT := 1.0 / 30.0

var campus := preload("res://campus.gd").new()
var swarm: Swarm
var failures := 0
var hits: Array[int] = []
var damage := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _run() -> void:
	root.add_child(campus)
	_place([])
	var starts := PackedVector3Array()
	var inside := 0
	for zombie in swarm.zombies:
		starts.append(zombie.position)
		inside += int(zombie.position.z < 6)
		_expect(zombie.position.distance_to(Swarm.START) >= 6, "Miejsce na start")
	_expect(starts.size() == 240 and inside > 80 and inside < 160, "Horda po obu stronach bramy")
	swarm.advance(DT, Swarm.START)
	for i in starts.size():
		_expect(starts[i] != swarm.zombies[i].position, "Pościg od pierwszej klatki: %d" % i)
	for frame in 180:
		swarm.advance(DT, Swarm.START)
	_expect(damage >= 8, "Postój naraża studenta na atak")
	for zombie in swarm.zombies:
		_expect(zombie.position.distance_to(Swarm.START) > 0.6, "Napór bez przenikania przez gracza")
	_parts()
	_magic()
	_obstacles()
	_pressure()
	_reinforcements()
	_dorm_furniture()
	print("SWARM: failed=", failures)
	quit(int(failures != 0))

func _place(positions: Array[Vector3]) -> void:
	if swarm:
		swarm.free()
	swarm = Swarm.new()
	root.add_child(swarm)
	swarm.setup(campus)
	if not positions.is_empty():
		swarm.zombies.resize(positions.size())
		swarm.living = positions.size()
		for i in positions.size():
			swarm.zombies[i].position = positions[i]
			swarm.zombies[i].yaw = 0
	hits.clear()
	damage = 0
	swarm.damage.connect(func(amount: int): damage += amount)
	swarm.struck.connect(func(i: int, part: String, _p: Vector3, _d: Vector3, dead: bool):
		var victim := swarm.zombies[i]
		_expect(victim.dead == dead and (part == "torso" or not victim.get(part)), "Skutek przed sygnałem")
		hits.append(i))

func _parts() -> void:
	_place([Vector3(0, 0, 22.9), Vector3(0, 0, 23.75)])
	_expect(swarm.strike(EYE, AIM, false) == "head" and hits == [1], "Tylko bliższa głowa")
	_expect(swarm.living == 1 and not swarm.zombies[1].head, "Odłączenie głowy")
	var survivor := swarm.zombies[0]
	survivor.position = Vector3(0, 0, 24.1)
	survivor.yaw = PI
	var left := Vector3(-0.32, 1.21, 25)
	_expect(swarm.strike(left, AIM, false) == "left" and survivor.right, "Lewa ręka po obrocie")
	_expect(swarm.strike(left, AIM, false) == "" and hits == [1, 0], "Brak ponownego trafienia w odłączoną rękę")
	swarm.advance(DT, Swarm.START)
	_expect(damage == 4, "Słabszy atak jedną ręką")
	survivor.yaw = PI
	_expect(swarm.strike(Vector3(0.32, 1.21, 25), AIM, false) == "right", "Prawa ręka")
	_expect(swarm.strike(Vector3(0, 1.04, 25), AIM, false) == "torso", "Trafienie w tułów")
	swarm.advance(DT, Swarm.START)
	_expect(survivor.position.z < 24 and not survivor.dead, "Odrzut bez śmierci")
	for frame in 90:
		swarm.advance(DT, Swarm.START)
	_expect(damage == 4 and survivor.position.z > 24, "Bez rąk nadal napiera, ale nie rani")

func _magic() -> void:
	_place([Vector3(-1, 0, 23.5), Vector3(1, 0, 23.5), Vector3(0, 0, 26), Vector3(0, 0, 17)])
	_expect(swarm.strike(EYE, AIM, false) == "", "Wąski zasięg łomu")
	_expect(swarm.slash(EYE, AIM) == "head" and hits == [0, 1], "Łuk przed graczem")
	_expect(swarm.strike(EYE, AIM, true) == "head" and hits == [0, 1, 2], "Fala obejmuje także tył")
	_expect(swarm.strike(EYE, AIM, true) == "" and swarm.living == 1, "Fala nie powtarza trafień i ma ograniczony zasięg")
	_expect(swarm.spark(EYE, AIM) == "head" and swarm.living == 0, "Daleka iskra")
	_place([Vector3(0, 0, 20), Vector3(1.5, 0, 20), Vector3(3, 0, 20), Vector3(4.5, 0, 20)])
	_expect(swarm.stars(Vector3(0, 1.04, 25), AIM) == "torso" and hits == [0, 1, 2], "Trzy różne cele także bez zabicia")
	_expect(swarm.spark(EYE, AIM) == "head" and swarm.living == 3, "Iskra trafia tylko raz")

func _obstacles() -> void:
	_place([Vector3(7.8, 0, -5), Vector3(5, 0, -5), Vector3(6, 0, -3)])
	var eye := Vector3(6.2, 1.63, -5)
	_expect(swarm.strike(eye, Vector3.RIGHT, false) == "" and swarm.slash(eye, Vector3.RIGHT) == "", "Galeria zatrzymuje ataki z bliska")
	_expect(swarm.spark(eye, Vector3.RIGHT) == "", "Galeria zatrzymuje iskrę")
	swarm.stars(eye, Vector3.LEFT)
	_expect(hits == [1, 2], "Gwiazdy nie przeskakują przez galerię")
	_expect(swarm.strike(eye, AIM, true) == "", "Galeria zatrzymuje falę")
	_chase(Vector3(7.8, 0, -5), Vector3(5, 0, -5), Rect2(6.66, -9.95, 0.68, 9.9))
	_chase(Vector3(4, 0, 9), Vector3(4, 0, 4), Rect2(2, 5.66, 12, 2.08))
	_chase(Vector3(13, 0, 18), Vector3(4, 0, 18), Rect2(5.55, 11, 6.5, 14))
	_place([Vector3(8, 0, 2.72)])
	_expect(swarm.strike(Vector3(9.17, 1.76, 2.72), AIM, true) == "head", "Supernowa z ławki")
	_place([Vector3(1.5, 0, 5.5)])
	var entrance := Rect2(2, 5.66, 12, 2.08)
	_chase(Vector3(1.5, 0, 5.5), Vector3(3, 0, 5.36), entrance)
	swarm.zombies[0].flank = -0.58
	_chase(Vector3(2.25, 0, 5.25), Vector3(1.5, 0, 9), entrance)
	var landing := swarm.routes.landing(Vector3(6.3, 0, -5), Vector3(8, 0.1, -5))
	_expect(landing.x < 6.66 and is_equal_approx(landing.y, 0.1), "Upadek przed galerią")

func _pressure() -> void:
	_place([Vector3(5.05, 0, 18), Vector3(5.23, 0, 18)])
	for frame in 60:
		swarm.advance(DT, Vector3(4.23, 0, 18))
	var a := swarm.zombies[0].position
	var b := swarm.zombies[1].position
	_expect(a.distance_to(b) > 0.6 and maxf(a.x, b.x) < 5.55, "Rozstąpienie się pod ścianą")

func _reinforcements() -> void:
	var yard := Node3D.new()
	root.add_child(yard)
	var wall := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.05, 2, 55)
	wall.shape = box
	wall.position = Vector3(0.375, 1, 11.5)
	yard.add_child(wall)
	var bounds := Rect2(-24, -16, 48, 55)
	swarm.prepare(yard, bounds)
	var edge := Vector3(-23.99, 0, 38.99)
	swarm.reinforce(60, edge)
	var survivor := swarm.zombies[0]
	var start := survivor.position
	var victim := swarm.zombies[1]
	swarm.spark(victim.position + Vector3(0, 1.63, 0.3), AIM)
	var jump := Vector3(0.375, 2.3, 10)
	swarm.reinforce(80, jump)
	swarm.reinforce(100, edge)
	_expect(swarm.zombies.size() == 240 and swarm.living == 239 and victim.dead, "Posiłki bez wskrzeszania")
	_expect(swarm.zombies[0] == survivor and survivor.position == start, "Pozycja ocalałego między falami")
	var occupied := {}
	for i in swarm.zombies.size():
		var p := swarm.zombies[i].position
		var player := Vector3(jump.x, 0, jump.z) if i >= 60 and i < 140 else edge
		_expect(p.y == 0 and p.x < 0.35 and bounds.has_point(Vector2(p.x, p.z)), "Posiłki po dostępnej stronie muru")
		_expect(p.distance_squared_to(player) >= 36 and not occupied.has(p), "Miejsce na lądowanie i kolejną falę")
		occupied[p] = true
	swarm.advance(DT, edge)
	swarm.prepare(yard, bounds)
	swarm.reinforce(60, edge)
	_expect(swarm.living == 60 and swarm.zombies[0].position == start, "Powtarzalny początek po porażce")
	yard.free()

func _dorm_furniture() -> void:
	var dorm := preload("res://night_dorm.gd").new()
	root.add_child(dorm)
	var desk := Vector3(15.75, 0.78, -13.5)
	var backrest := Vector3(17, 1.01, 13.58)
	var floor_gap := Vector3(17.68, 0, 13.58)
	swarm.prepare(dorm, preload("res://waves.gd").DORM.bounds)
	swarm.reinforce(60, Vector3(0,0,19))
	var routes := swarm.routes
	for player: Vector3 in [desk,backrest,floor_gap]:
		swarm.advance(DT, player)
		var goal := routes.points[routes.distance.find(0)]
		_expect(absf(goal.z) < 14 and routes.clear(goal + Vector3.UP, player + Vector3.UP), "Pościg po stronie gracza na meblu i po zejściu: %s" % player)
	dorm.free()

func _chase(start: Vector3, target: Vector3, obstacle: Rect2) -> void:
	var zombie := swarm.zombies[0]
	zombie.position = start
	damage = 0
	for frame in 750:
		swarm.advance(DT, target)
		var p := zombie.position
		if obstacle.has_point(Vector2(p.x, p.z)):
			_expect(false, "Przejście przez przeszkodę: %s" % p)
			break
		if damage:
			break
	_expect(damage > 0 and zombie.position.distance_to(target) < 1.1, "Obejście przeszkody: %s" % obstacle)
