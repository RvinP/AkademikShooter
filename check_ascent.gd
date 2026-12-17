extends "res://check_routes.gd"

const Dorm = preload("res://night_dorm.gd")
var swarm := Swarm.new()
var damage := 0

func _run() -> void:
	var dorm := Dorm.new()
	dorm.layout_seed = 217
	root.add_child(dorm)
	root.add_child(swarm)
	swarm.prepare(dorm, Dorm.BOUNDS)
	swarm.gallery = dorm
	swarm.reinforce(1, Vector3.ZERO)
	swarm.damage.connect(func(amount: int): damage += amount)
	for side: int in [-1, 1]:
		var zombie := swarm.zombies[0]
		zombie.position = Vector3(side * 36, 0, 37)
		zombie.speed = 3
		_chase(Vector3(side * 36, Dorm.HEIGHT, 37), -1)
		_chase(Vector3(side * 43, Dorm.HEIGHT, 48), 0)
		_chase(Vector3(side * 35, 0, 70), 1)
		zombie.left = false
		_chase(Vector3(side * 30, Dorm.HEIGHT, 36), 1)
		_chase(Vector3(side * 36, 0, 10), -1)
		zombie.left = true
	print("CHECK_ASCENT: failed=", failures)
	quit(int(failures != 0))

func _chase(player: Vector3, stairs: int) -> void:
	var zombie := swarm.zombies[0]
	var crossed := false
	damage = 0
	for frame in 900:
		var before := zombie.position
		swarm.advance(1.0 / 30, player)
		var p := zombie.position
		if before.distance_to(p) > 0.16:
			_expect(false, "Skok między piętrami: %s → %s" % [before, p])
			break
		if p.y > 1 and p.y < 4:
			crossed = true
			_expect(absf(absf(p.x) - (36 + stairs * 1.48)) < 0.8 and is_equal_approx(p.y, (28 - stairs * (p.z - 43)) * Dorm.RISE), "Pościg poza schodami: %s" % p)
		if damage:
			break
	_expect(crossed == (stairs != 0), "Przejście schodami do %s" % player)
	var expected := 8 if zombie.left else 4
	_expect(damage == expected and zombie.position.distance_to(player) < 1.05, "Atak na właściwym piętrze: %s → %s" % [zombie.position, player])
