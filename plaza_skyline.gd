extends Node3D

class Section:
	var body: Node3D
	var bounds: AABB
	var drop := 0.0

	func _init(node: Node3D) -> void:
		body = node
		_include(node)

	func _include(node: Node) -> void:
		if node is MultiMeshInstance3D:
			_add(node.global_transform * node.multimesh.custom_aabb)
		for child in node.get_children():
			_include(child)

	func _add(box: AABB) -> void:
		bounds = bounds.merge(box) if bounds.has_surface() else box

var standing: Array[Section] = []
var falling: Array[Section] = []
var house: Vector3
var house_open := false

func prepare() -> void:
	for child in get_children():
		var section := Section.new(child)
		if not section.bounds.has_surface():
			continue
		standing.append(section)
		if child.name == &"RelicHouse":
			house = section.bounds.get_center()
			house.y = 0

func impact(start: Vector3, end: Vector3) -> Vector3:
	for part in standing:
		var hit = part.bounds.intersects_segment(start,end)
		if hit != null:
			end = hit
	return end

func wreck(point: Vector3, radius: float, ground) -> int:
	var count := 0
	for i in range(standing.size()-1,-1,-1):
		var part := standing[i]
		var box := part.bounds
		if point.distance_squared_to(point.clamp(box.position,box.end)) > radius*radius:
			continue
		if part.body.name == &"RelicHouse":
			house_open = true
		if count < 6:
			ground.burst(box.get_center(),clampf(box.size.y*0.68,6,36))
		count += 1
		falling.append(part)
		standing[i] = standing.back()
		standing.pop_back()
	return count

func advance(delta: float) -> void:
	for i in range(falling.size()-1,-1,-1):
		var part := falling[i]
		var previous := part.drop
		part.drop += delta*0.77
		if part.drop >= 1:
			part.body.queue_free()
			falling.remove_at(i)
			continue
		var turn := delta * part.drop * (0.45 if part.bounds.position.x < 0 else -0.45)
		var pivot := part.bounds.get_center()
		var shift := Vector3.DOWN * (part.drop*part.drop-previous*previous) * (part.bounds.end.y+8)
		part.body.position = pivot + (part.body.position-pivot).rotated(Vector3.BACK,turn) + shift
		part.body.global_rotate(Vector3.BACK,turn)
