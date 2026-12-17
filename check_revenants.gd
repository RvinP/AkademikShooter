extends "res://check_routes.gd"

const Bodies = preload("res://revenants.gd")
const HEIGHT := 4.8
const RISE := 0.48
var yard := StaticBody3D.new()
var swarm := Swarm.new()

func _run() -> void:
	root.add_child(yard)
	root.add_child(swarm)
	_box(yard, Vector3(0, HEIGHT - 0.14, 6), Vector3(12, 0.28, 12))
	var ramp := StaticBody3D.new()
	yard.add_child(ramp)
	ramp.rotation.x = atan(RISE)
	ramp.position = Vector3(16, HEIGHT / 2, 0)
	_box(ramp, Vector3.DOWN * 0.12, Vector3(12, 0.24, Vector2(10, HEIGHT).length()))
	swarm.prepare(yard, Rect2(-12, -12, 36, 30))
	_fall(Vector3(0, HEIGHT, 6))
	_fall(Vector3(0, 0, 6))
	_fall(Vector3(0, HEIGHT, 0.3))
	_fall(ramp.position)
	_limp(0.0, 1.0)
	_limp(PI / 2, 0.73)
	print("CHECK_REVENANTS: failed=", failures)
	quit(int(failures != 0))

func _place(foot: Vector3, yaw := 0.0, width := 1.0) -> Bodies:
	var z := Swarm.Zombie.new()
	z.position = foot
	z.yaw = yaw
	z.width = width
	swarm.zombies.assign([z])
	swarm.living = 1
	var bodies := Bodies.new()
	root.add_child(bodies)
	bodies.setup(swarm.zombies, swarm.routes)
	bodies._rng.seed = 1904
	bodies.pose(0.0, swarm.zombies, foot)
	swarm.struck.connect(bodies.impact)
	return bodies

func _fall(foot: Vector3) -> void:
	var bodies := _place(foot)
	var eye := foot + Swarm.HEAD + Vector3.BACK * 2
	_expect(swarm.spark(eye, Vector3.FORWARD) == "head", "Trafienie nad podłożem %s" % foot)
	bodies.pose(0.01, swarm.zombies, eye)
	_expect(is_equal_approx(bodies._drops[0].position.y, _floor(foot, bodies._drops[0].position)), "Kałuża po trafieniu: %s" % foot)
	for frame in 60:
		bodies.pose(1.0 / 30.0, swarm.zombies, eye)
	var piece := bodies._remnants[0]
	var clearance := piece.finish.y - _floor(foot, piece.finish)
	_expect(clearance > 0.09 and clearance < 0.16, "Odcięta głowa: %s → %s" % [foot, piece.finish])
	if foot.x == 16:
		var normal := Vector3(0, 1, RISE).normalized()
		_expect(bodies._drops[0].basis.y.is_equal_approx(normal), "Kałuża równoległa do biegu schodów")
		_expect((piece.rest * Vector3.BACK).is_equal_approx(normal), "Głowa leży wzdłuż biegu schodów")
	var misplaced := 0
	var below := 0
	for drop in bodies._drops:
		misplaced += int(absf(drop.position.y - _floor(foot, drop.position)) > 0.001)
		below += int(absf(drop.position.y) < 0.001)
	_expect(misplaced == 0 and bodies._pools.visible_instance_count == bodies._drops.size(), "Krople poza podłożem %s: %d" % [foot, misplaced])
	if is_equal_approx(foot.z, 0.3):
		_expect(below > 0 and below < bodies._drops.size(), "Tylko krople za krawędzią spadają na parter")
	bodies.free()

func _floor(foot: Vector3, p: Vector3) -> float:
	if foot.x == 16:
		return HEIGHT / 2 - RISE * p.z if absf(p.z) <= 5 else 0.0
	return HEIGHT if foot.y > 0 and p.z >= 0 else 0.0

func _limp(yaw: float, width: float) -> void:
	var foot := Vector3(0, HEIGHT, 6)
	var bodies := _place(foot, yaw, width)
	var facing := Basis(Vector3.UP, yaw)
	var shot := foot + facing * Vector3(0.11 * width, 0.4, 2)
	_expect(swarm.spark(shot, facing * Vector3.FORWARD) == "left_leg", "Odcięcie nogi przed strzałem w głowę")
	bodies.pose(0.3, swarm.zombies, shot)
	var actor := bodies._actors[0]
	var head := actor.joints[Bodies.HEAD] * actor.costume.close[Bodies.HEAD].mesh.get_aabb().get_center()
	var back := facing * Vector3.BACK
	_expect(not swarm._aim(foot + Swarm.HEAD + back * 2, -back, 3.0), "Brak trafienia w puste miejsce po przechyle")
	_expect(swarm.spark(head + back * 2, -back) == "head", "Strzał w przechyloną głowę po obrocie %s" % yaw)
	bodies.free()
