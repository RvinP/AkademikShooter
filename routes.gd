extends RefCounted

const CELL := 0.25
var grid := AStarGrid2D.new()

func _init(dorm: Node3D) -> void:
	grid.region = Rect2i(-28, -116, 57, 145)
	grid.cell_size = Vector2.ONE * CELL
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for body in dorm.get_children():
		if not body is StaticBody3D:
			continue
		var box: BoxShape3D = body.find_children("*", "CollisionShape3D", false, false)[0].shape
		var p: Vector3 = body.position
		if p.y + box.size.y / 2.0 < 0.05 or p.y - box.size.y / 2.0 > 1.86:
			continue
		var area := Rect2(Vector2(p.x, p.z), Vector2.ZERO).grow_individual(box.size.x / 2, box.size.z / 2, box.size.x / 2, box.size.z / 2).grow(0.26)
		var first := Vector2i((area.position / CELL).ceil())
		var last := Vector2i((area.end / CELL).floor())
		var cells := grid.region.intersection(Rect2i(first, last - first + Vector2i.ONE))
		if body.get_meta("kind", "") in ["door", "hall", "furniture", "locker"]:
			grid.fill_weight_scale_region(cells, 1.6)
		else:
			grid.fill_solid_region(cells)

func _nearest(pos: Vector3) -> Vector2i:
	var cell := Vector2i((Vector2(pos.x, pos.z) / CELL).round())
	if not grid.is_point_solid(cell):
		return cell
	for offset in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP, Vector2i(1,1), Vector2i(1,-1), Vector2i(-1,1), Vector2i(-1,-1)]:
		var adjacent: Vector2i = cell + offset
		if grid.is_in_boundsv(adjacent) and not grid.is_point_solid(adjacent):
			return adjacent
	return cell

func towards(start: Vector3, end: Vector3) -> Vector3:
	var route := grid.get_point_path(_nearest(start), _nearest(end))
	if route.size() < 3:
		return Vector3(end.x, 0, end.z)
	return Vector3(route[2].x, 0, route[2].y)
