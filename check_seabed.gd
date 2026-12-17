extends "res://horde_replay.gd"

const Route = preload("res://seabed.gd")
const START := Vector3(0, 10, 24)
const LIMIT := AABB(Vector3(-32, -75, -8), Vector3(64, 94, 48))

func _run() -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	for leg in range(1, 7):
		var route := Route.new(leg)
		root.add_child(route)
		if leg == 6:
			var above := Vector3(5, -20, 24)
			camera.look_at_from_position(above, route.wreck)
			await process_frame
			await process_frame
			_expect(_lit(route, route.wreck) and not _lit(route, route.goal), "Latarka oświetla wrak, nie całą głębię")
			camera.look_at_from_position(route.wreck, route.goal)
			await process_frame
			_expect(_lit(route, route.goal) and not _lit(route, above), "Po zanurkowaniu światło podąża za wzrokiem")
		var pass_by := Geometry3D.get_closest_point_to_segment(route.wreck, START, route.goal)
		_expect(pass_by.distance_to(route.wreck) > 4, "Prosta droga omija ładunek")
		_expect(LIMIT.has_point(route.goal) and LIMIT.has_point(route.wreck), "Oba sygnały w zasięgu pływaka")
		_expect(not route.advance(30, START) and not route.revealing, "Samo czekanie nie kończy zejścia")
		_expect(not route.advance(0.1, route.wreck), "Zbiornik nie przenosi do walki")
		if leg % 2:
			route.salvage()
		var arrival := route.goal + Vector3.RIGHT * 4.8
		var finished := route.advance(0.1, arrival)
		if leg < 6:
			_expect(finished and not route.revealing, "Przejście nie wymaga łupu ani czekania")
		else:
			_expect(not finished and route.revealing, "Dopłynięcie odsłania dno zamiast wyniku")
			_expect(route.goal.z < arrival.z and route.goal.y < arrival.y, "Widok schodzi poniżej obręczy")
			for i in 70:
				_expect(not route.advance(0.1, arrival), "Czas na obejrzenie dna")
			_expect(not route.advance(0.0, arrival), "Bez upływu czasu nie ma wyniku")
			_expect(route.advance(0.6, arrival), "Wynik po przebudzeniu")
		route.free()
	camera.free()
	print("CHECK_SEABED: failed=", failures)
	quit(int(failures != 0))

func _lit(route: Route, point: Vector3) -> bool:
	for lamp: SpotLight3D in route.find_children("*", "SpotLight3D", true, false):
		var ray := point - lamp.global_position
		if lamp.is_visible_in_tree() and lamp.light_energy > 0 and ray.length() < lamp.spot_range and ray.angle_to(-lamp.global_basis.z) < deg_to_rad(lamp.spot_angle):
			return true
	return false
