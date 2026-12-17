extends "res://check_routes.gd"

const EYE := Swarm.HEAD
const AIM := Vector3.FORWARD
const DT := 1.0 / 30.0

var arena := StaticBody3D.new()
var swarm := Swarm.new()
var hits: Array[int] = []
var damage := 0

func _run() -> void:
	root.add_child(arena)
	root.add_child(swarm)
	swarm.damage.connect(func(amount: int): damage += amount)
	swarm.struck.connect(func(i: int, part: String, _p: Vector3, _d: Vector3, dead: bool):
		var victim := swarm.zombies[i]
		_expect(victim.dead == dead and (part == "torso" or not victim.get(part)), "Skutek przed sygnałem")
		hits.append(i))
	_horde()
	_parts()
	_magic()
	_obstacles()
	_pressure()
	_reinforcements()
	print("SWARM: failed=", failures)
	quit(int(failures != 0))

func _horde() -> void:
	var player := Vector3(0, 0, 29)
	swarm.prepare(arena, ARENA)
	swarm.reinforce(60, player, Swarm.TYPES.size())
	var starts := PackedVector3Array()
	var kinds := {}
	var near_count := 0
	for zombie in swarm.zombies:
		starts.append(zombie.position)
		kinds[zombie.variant] = true
		var distance := swarm.routes.distance[swarm.routes.cell(zombie.position)]
		near_count += int(distance * Routes.CELL <= 22.0)
		_expect(zombie.position.y == 0 and zombie.position.distance_to(player) >= 6, "Miejsce na start")
	_expect(starts.size() == 60 and kinds.size() == 6 and near_count >= 40, "Sześć odmian i nacisk w pobliżu wejścia")
	swarm.advance(DT, player)
	for i in starts.size():
		_expect(starts[i] != swarm.zombies[i].position, "Pościg od pierwszej klatki: %d" % i)
	for frame in 180:
		swarm.advance(DT, player)
	_expect(damage >= 8, "Postój naraża gracza na atak")
	for zombie in swarm.zombies:
		_expect(zombie.position.distance_to(player) > 0.6, "Napór bez przenikania przez gracza")

func _place(positions: Array[Vector3]) -> void:
	swarm.prepare(arena, BOUNDS)
	swarm.reinforce(positions.size(), Vector3.ZERO)
	for i in positions.size():
		swarm.zombies[i].position = positions[i]
		swarm.zombies[i].yaw = 0
	hits.clear()
	damage = 0

func _parts() -> void:
	_place([AIM * 2.1, AIM * 1.25])
	_expect(swarm.strike(EYE, AIM, false) == "head" and hits == [1], "Tylko bliższa głowa")
	_expect(swarm.living == 1 and not swarm.zombies[1].head, "Odłączenie głowy")
	var survivor := swarm.zombies[0]
	survivor.position = AIM * 0.9
	survivor.yaw = PI
	var left := Vector3(-0.32, 1.21, 0)
	_expect(swarm.strike(left, AIM, false) == "left" and survivor.right, "Lewa ręka po obrocie")
	_expect(swarm.strike(left, AIM, false) == "" and hits == [1, 0], "Brak ponownego trafienia w odłączoną rękę")
	swarm.advance(DT, Vector3.ZERO)
	_expect(damage == 4, "Słabszy atak jedną ręką")
	survivor.yaw = PI
	_expect(swarm.strike(Vector3(0.32, 1.21, 0), AIM, false) == "right", "Prawa ręka")
	_expect(swarm.strike(Vector3(0, 1.04, 0), AIM, false) == "torso", "Trafienie w tułów")
	swarm.advance(DT, Vector3.ZERO)
	_expect(survivor.position.z < -1 and not survivor.dead, "Odrzut bez śmierci")
	for frame in 90:
		swarm.advance(DT, Vector3.ZERO)
	_expect(damage == 4 and survivor.position.z > -1, "Bez rąk nadal napiera, ale nie rani")

func _magic() -> void:
	_place([Vector3(-1, 0, -1.5), Vector3(1, 0, -1.5), Vector3.BACK, AIM * 6.5])
	_expect(swarm.strike(EYE, AIM, false) == "", "Wąski zasięg łomu")
	_expect(swarm.slash(EYE, AIM) == "head" and hits == [0, 1], "Łuk przed graczem")
	_expect(swarm.strike(EYE, AIM, true) == "head" and hits == [0, 1, 2], "Fala obejmuje także tył")
	_expect(swarm.strike(EYE, AIM, true) == "" and swarm.living == 1, "Fala nie powtarza trafień i ma ograniczony zasięg")
	_expect(swarm.spark(EYE, AIM) == "head" and swarm.living == 0, "Daleka iskra")
	_place([AIM * 5, Vector3(1.5, 0, -5), Vector3(3, 0, -5), Vector3(4.5, 0, -5)])
	_expect(swarm.stars(Vector3(0, 1.04, 0), AIM) == "torso" and hits == [0, 1, 2], "Trzy różne cele także bez zabicia")
	_expect(swarm.spark(EYE, AIM) == "head" and swarm.living == 3, "Iskra trafia tylko raz")

func _obstacles() -> void:
	_box(arena, Vector3(0, 1.5, 0), Vector3(0.5, 3, 7))
	_place([Vector3.RIGHT * 0.8, Vector3.LEFT * 2, Vector3(-1, 0, 2)])
	var eye := EYE + Vector3.LEFT * 0.8
	_expect(swarm.strike(eye, Vector3.RIGHT, false) == "" and swarm.slash(eye, Vector3.RIGHT) == "", "Skała zatrzymuje ataki z bliska")
	_expect(swarm.spark(eye, Vector3.RIGHT) == "", "Skała zatrzymuje iskrę")
	swarm.stars(eye, Vector3.LEFT)
	_expect(hits == [1, 2], "Gwiazdy nie przeskakują przez skałę")
	_expect(swarm.strike(eye, AIM, true) == "", "Skała zatrzymuje falę")
	_chase(Vector3.RIGHT * 0.6, Vector3.LEFT * 0.4)
	_chase(Vector3(0.75, 0, 2.25), Vector3(-0.75, 0, 3.2), -0.58)
	var landing := swarm.routes.landing(Vector3.LEFT, Vector3(1, 0.1, 0))
	_expect(landing.x < -0.25 and is_equal_approx(landing.y, 0.1), "Upadek przed skałą")

func _pressure() -> void:
	_place([Vector3.LEFT * 0.75, Vector3.LEFT * 0.57])
	for frame in 60:
		swarm.advance(DT, Vector3.LEFT * 1.57)
	var a := swarm.zombies[0].position
	var b := swarm.zombies[1].position
	_expect(a.distance_to(b) > 0.6 and maxf(a.x, b.x) < -0.25, "Rozstąpienie się pod ścianą")

func _reinforcements() -> void:
	var yard := StaticBody3D.new()
	root.add_child(yard)
	_box(yard, Vector3(0.375, 1, 0), Vector3(0.05, 2, 72))
	swarm.prepare(yard, ARENA)
	var edge := Vector3(-23.99, 0, 35.99)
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
		_expect(p.y == 0 and p.x < 0.35 and ARENA.has_point(Vector2(p.x, p.z)), "Posiłki po dostępnej stronie muru")
		_expect(p.distance_squared_to(player) >= 36 and not occupied.has(p), "Miejsce na lądowanie i kolejną falę")
		occupied[p] = true
	swarm.advance(DT, edge)
	swarm.prepare(yard, ARENA)
	swarm.reinforce(60, edge)
	_expect(swarm.living == 60 and swarm.zombies[0].position == start, "Powtarzalny początek po porażce")
	yard.free()

func _chase(start: Vector3, target: Vector3, flank := 0.0) -> void:
	_place([start])
	var zombie := swarm.zombies[0]
	zombie.flank = flank
	var obstacle := Rect2(-0.25, -3.5, 0.5, 7)
	for frame in 360:
		swarm.advance(DT, target)
		var p := zombie.position
		if obstacle.has_point(Vector2(p.x, p.z)):
			_expect(false, "Przejście przez przeszkodę: %s" % p)
			break
		if damage:
			_expect(swarm.routes.clear(p + Vector3.UP, target + Vector3.UP), "Ugryzienie dopiero po wyjściu zza skały")
			break
	_expect(damage > 0 and zombie.position.distance_to(target) < 1.1, "Obejście przeszkody: %s" % obstacle)
