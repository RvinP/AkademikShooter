extends SceneTree

const Routes = preload("res://swarm_routes.gd")
const Swarm = preload("res://swarm.gd")
const BOUNDS := Rect2(-7.5, -7.5, 15, 15)

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _run() -> void:
	_passage()
	_furniture()
	_visibility()
	_ward_loops()
	print("CHECK_ROUTES: failed=", failures)
	quit(int(failures != 0))

func _ward_loops() -> void:
	var dorm := preload("res://night_dorm.gd").new()
	root.add_child(dorm)
	var routes := Routes.new(dorm, dorm.BOUNDS)
	var start := Vector3(0, 0, 19)
	routes.chase(start)
	var cells := routes.distance.size() - routes.distance.count(-1)
	_expect(cells * Routes.CELL * Routes.CELL > 8500, "Dostępna powierzchnia obu skrzydeł, bez ścian i wyposażenia")
	for side: int in [-1, 1]:
		var north := Vector3(side * 54, 0, -45)
		var south := Vector3(side * 54, 0, 72)
		routes.chase(north)
		var steps := routes.distance[routes.cell(south)]
		_expect(steps > 150 and routes.distance[routes.cell(start)] > 0, "Pełna trasa z krańca skrzydła %d" % side)
		routes.chase(south)
		_expect(routes.distance[routes.cell(north)] == steps, "Powrót z drugiego krańca %d" % side)
		var yard := Vector3(side * 15, 1, -34.35)
		var wing := Vector3(side * 37, 1, -34.35)
		_expect(routes.clear(yard, wing), "Bezpośredni skrót między dziedzińcem i skrzydłem %d" % side)
		print("CHECK_ROUTES: side=%d | span=%.2f m | area=%.2f m²" % [side, steps * Routes.CELL, cells * Routes.CELL * Routes.CELL])
	dorm.free()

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
	var size := Vector3(3, 3, 0.24)
	var panel := _box(yard, Vector3(0, 1.5, 0), size)
	for x in [-3, 3]:
		_box(yard, Vector3(x, 1.5, 0), size)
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
	_expect(routes.towards(front, player).x < 0, "Przy równych obejściach horda skręca w lewo")
	_expect(not routes.open_space(Vector3.ZERO) and not routes.clear(start + Vector3.UP, player + Vector3.UP), "Zamknięte przejście blokuje ruch i widok")
	_expect(is_equal_approx(routes.landing(start, player).z, 0.34), "Upadek przed panelem")
	for x in [-6, 6]:
		_box(yard, Vector3(x, 1.5, 0), size)
	var divided := Routes.new(yard, BOUNDS)
	divided.chase(player)
	_expect(divided.distance[divided.cell(start)] < 0, "Brak posiłków w odciętej części")
	yard.free()
	divided.open_panel(panel, player)
	_expect(divided.distance[divided.cell(start)] == 8, "Nowe przejście łączy odciętą część z graczem")
	divided.chase(start)
	_expect(divided.distance[divided.cell(player)] == 8, "Można wrócić przez wyłom")
	routes.open_panel(panel, player)
	_expect(routes.open_space(Vector3.ZERO) and routes.clear(start + Vector3.UP, player + Vector3.UP), "Po wyłomie można oskrzydlać i widać gracza")
	_expect(routes.landing(start, player) == player and routes.towards(front, player) == Vector3.ZERO, "Upadek i pościg przez wyłom bez ruchu gracza")
	var jamb := Vector3(1.5, 0, 0)
	_expect(routes.distance[routes.cell(jamb)] < 0 and not routes.open_space(jamb), "Wspólny brzeg pozostaje zajęty")
	_expect(routes.slide(front + jamb, Vector3.FORWARD).z > 0.4, "Ocalała ściana zatrzymuje ruch")
	var side := jamb + Vector3.RIGHT + Vector3.UP
	_expect(not routes.clear(start + side, player + side), "Ocalała ściana zasłania wyłom z boku")
	for frame in 180:
		swarm.advance(1.0 / 30.0, player)
	_expect(zombie.position.z < -2 and is_zero_approx(zombie.position.x), "Ten sam nieumarły dociera do gracza przez środek wyłomu")
	swarm.free()

func _furniture() -> void:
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
	_expect(routes.distance[routes.cell(Vector3.LEFT * Routes.CELL)] == 0, "Przesunięcie na blacie zmienia cel w tej samej komórce")
	_box(yard, Vector3(0, 0.375, 0), Vector3(6, 0.75, 6))
	routes = Routes.new(yard, BOUNDS)
	routes.chase(top)
	_expect(routes.distance[routes.cell(Vector3(0, 0, -3.75))] == 0, "Dojście do rozległego podestu spoza najbliższego otoczenia")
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
