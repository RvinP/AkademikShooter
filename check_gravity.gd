extends "res://check_routes.gd"

const CENTER := Vector3(0, 1.1, 0)
const DT := 1.0 / 60.0
var swarm := preload("res://relic_swarm.gd").new()
var deaths := 0

func _place(position: Vector3) -> Swarm.Zombie:
	var zombie := Swarm.Zombie.new()
	zombie.position = position
	swarm.zombies.append(zombie)
	swarm.living += 1
	return zombie

func _run() -> void:
	var yard := StaticBody3D.new()
	root.add_child(yard)
	root.add_child(swarm)
	_box(yard, Vector3(0, 1.5, -0.9), Vector3(4, 3, 0.2))
	_box(yard, Vector3(-7, 0.4, 0), Vector3(0.5, 0.8, 3))
	swarm.prepare(yard, ARENA)
	swarm.struck.connect(func(_i, _part, _point, _ray, dead): deaths += int(dead))
	var runner := _place(Vector3.RIGHT * 13.5)
	runner.speed = 3.85
	var covered := _place(Vector3.FORWARD * 1.6)
	var blocked := _place(Vector3.LEFT * 9)
	var distant := _place(Vector3.BACK * 15)
	var kills := 0
	for tick in 143:
		kills += swarm.pull(CENTER, DT, false)
		swarm.advance(DT, Vector3.RIGHT * 20)
		if tick == 29:
			_expect(not runner.dead and runner.position.x < 12 and runner.position.x > 6, "Wir stopniowo wciąga sprintera biegnącego w przeciwną stronę")
	_expect(kills == 1 and runner.dead and not runner.head and runner.position.length() <= 1.8, "Przekroczenie rdzenia odrywa głowę i zabija raz")
	_expect(blocked.position.x > -9 and blocked.position.x < -7.25, "Niska skała zatrzymuje widoczną ofiarę")
	var rim := _place(Vector3.BACK * 5.9)
	var outside := _place(Vector3.BACK * 6.8)
	_expect(swarm.pull(CENTER, DT, true) == 1 and rim.dead and not outside.dead, "Zapadnięcie zabija w promieniu sześciu metrów")
	_expect(not covered.dead and covered.position == Vector3.FORWARD * 1.6, "Ściana osłania nawet w rdzeniu")
	_expect(not distant.dead and distant.position == Vector3.BACK * 15, "Brak przyciągania poza zasięgiem")
	_expect(deaths == 2 and swarm.deployed - swarm.living == 2, "Dwie ofiary to dwa zgony i dwa punkty")
	print("CHECK_GRAVITY: failed=", failures)
	quit(int(failures != 0))
