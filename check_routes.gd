extends SceneTree

const Routes = preload("res://swarm_routes.gd")
const Swarm = preload("res://swarm.gd")
const BOUNDS := Rect2(-7.5, -7.5, 15, 15)
const ARENA := Rect2(-24, -36, 48, 72)

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _run() -> void:
	_detour()
	_passage()
	_approach()
	_visibility()
	print("CHECK_ROUTES: failed=", failures)
	quit(int(failures != 0))

func _detour() -> void:
	var yard := StaticBody3D.new()
	root.add_child(yard)
	_box(yard, Vector3(0, -0.5, 0), Vector3(48, 1, 72))
	_box(yard, Vector3(0, 1.5, 0), Vector3(9, 3, 0.24))
	var routes := Routes.new(yard, ARENA)
	var north := Vector3(0, 0, -30)
	var south := Vector3(0, 0, 30)
	routes.chase(north)
	var steps := routes.distance[routes.cell(south)]
	_expect(steps * Routes.CELL > south.distance_to(north), "Droga przez całą arenę omija skałę")
	var front := Vector3.BACK * Routes.CELL
	_expect(routes.towards(front, north).x < 0, "Przy równych obejściach horda skręca w lewo")
	_expect(not routes.clear(south + Vector3.UP, north + Vector3.UP), "Skała zasłania gracza")
	_expect(is_equal_approx(routes.landing(south, north).z, 0.34), "Upadek przed przeszkodą")
	routes.chase(south)
	_expect(routes.distance[routes.cell(north)] == steps, "Po zawróceniu gracza obejście jest tak samo długie")
	yard.free()

func _box(yard: Node3D, center: Vector3, size: Vector3) -> AABB:
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collision.shape = box
	collision.position = center
	yard.add_child(collision)
	return collision.global_transform * AABB(-box.size * 0.5, box.size)

func _passage() -> void:
	var yard := StaticBody3D.new()
	root.add_child(yard)
	for x in [-4.5, 4.5]:
		_box(yard, Vector3(x, 1.5, 0), Vector3(6, 3, 0.24))
	var player := Vector3(0, 0, -3)
	var start := Vector3(0, 0, 3)
	var front := Vector3(0, 0, 0.75)
	var swarm := Swarm.new()
	root.add_child(swarm)
	swarm.prepare(yard, BOUNDS)
	swarm.reinforce(1, player)
	var routes := swarm.routes
	var zombie := swarm.zombies[0]
	zombie.position = start
	_expect(routes.open_space(Vector3.ZERO) and routes.clear(start + Vector3.UP, player + Vector3.UP), "Widoczność w przejściu między skałami")
	_expect(routes.landing(start, player) == player and routes.towards(front, player) == Vector3.ZERO, "Droga na wprost przez przejście")
	var edge := Vector3(1.5, 0, 0)
	_expect(routes.distance[routes.cell(edge)] < 0 and not routes.open_space(edge), "Krawędź przeszkody nie jest drogą")
	_expect(routes.slide(front + edge, Vector3.FORWARD).z > 0.4, "Osłona zatrzymuje ruch")
	var side := edge + Vector3.RIGHT + Vector3.UP
	_expect(not routes.clear(start + side, player + side), "Z boku skała zasłania gracza")
	for frame in 180:
		swarm.advance(1.0 / 30.0, player)
	_expect(zombie.position.z < -2 and is_zero_approx(zombie.position.x), "Nieumarły dociera do gracza przez środek przejścia")
	swarm.free()
	_box(yard, Vector3(0, 1.5, 0), Vector3(3, 3, 0.24))
	var divided := Routes.new(yard, BOUNDS)
	divided.chase(player)
	_expect(divided.distance[divided.cell(start)] < 0, "Brak posiłków w odciętej części")
	yard.free()

func _approach() -> void:
	var yard := StaticBody3D.new()
	root.add_child(yard)
	_box(yard, Vector3(0, 0.375, 0), Vector3(0.5, 0.75, 0.5))
	var routes := Routes.new(yard, BOUNDS)
	var top := Vector3(0, 0.75, 0)
	routes.chase(top)
	_expect(routes.distance[routes.cell(Vector3.FORWARD * Routes.CELL)] == 0, "Pierwszy z równorzędnych celów według kolejności siatki")
	routes.chase(top + Vector3.RIGHT * 0.1)
	routes.chase(top)
	_expect(routes.distance[routes.cell(Vector3.RIGHT * Routes.CELL)] == 0, "Przy remisie zostaje poprzedni widoczny cel")
	routes.chase(top + Vector3.LEFT * 0.1)
	_expect(routes.distance[routes.cell(Vector3.LEFT * Routes.CELL)] == 0, "Przesunięcie na skale zmienia cel w tej samej komórce")
	_box(yard, Vector3(0, 0.375, 0), Vector3(6, 0.75, 6))
	routes = Routes.new(yard, BOUNDS)
	routes.chase(top)
	_expect(routes.distance[routes.cell(Vector3(0, 0, -3.75))] == 0, "Podejście do gracza na dużym głazie spoza najbliższego otoczenia")
	yard.free()

func _visibility() -> void:
	var yard := StaticBody3D.new()
	root.add_child(yard)
	var solids: Array[AABB] = [
		_box(yard, Vector3(-2, 0.375, 0), Vector3(0.5, 0.75, 3)),
		_box(yard, Vector3(0, 2.5, 2), Vector3(8, 1, 0.5)),
		_box(yard, Vector3(3, 1, -2.25), Vector3(0.05, 2, 4))
	]
	var routes := Routes.new(yard, BOUNDS)
	var points: Array[Vector3] = [
		Vector3(-2.25, 0.75, -4), Vector3(-2.25, 0.75, 4), Vector3(-2.2501, 0.75, 4),
		Vector3(-2, 0.751, -4), Vector3(-2, 0.751, 4), Vector3(-2, 0.1, 0),
		Vector3(-6, 1, -2.25), Vector3(6, 1, -2.25), Vector3(3, 1, -2.25),
		Vector3(0, 1, 2.25), Vector3(0, 4, 2.25), Vector3(6, 3, 6), Vector3.ZERO
	]
	for a in points:
		for b in points:
			var clear := true
			for box in solids:
				if box.intersects_segment(a, b) != null:
					clear = false
					break
			_expect(routes.clear(a, b) == clear, "Widoczność na krawędzi bryły %s → %s" % [a, b])
	yard.free()
