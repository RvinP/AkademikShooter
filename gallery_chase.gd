extends "res://swarm_routes.gd"

const Ward = preload("res://ward_gallery.gd")

var side: int
var climbing := false

func _init(dorm: Node3D, wing: int) -> void:
	side = wing
	super(dorm, Rect2(side * 36 - 10.5, 12, 21, 63))

func _set_solid(box: AABB, add: bool, _collision: CollisionShape3D = null) -> void:
	if box.end.y <= Ward.HEIGHT + 0.05 or absf(box.get_center().x - side * 36) > 10:
		return
	box.position.y -= Ward.HEIGHT
	if box.position.y < -1:
		var base := entrance(box.get_center())
		var outer := base.x + signf(box.position.x - base.x) * 6
		box = box.expand(Vector3(outer, 0, base.z))
	super(box, add)

func foot(edge: int) -> Vector3:
	return Vector3(side * (36 + edge * 1.48), 0, 43 + edge * 28.75)

func follow(player: Vector3) -> void:
	var depth := absf(player.z - 43)
	var x := player.x * side
	var on_stairs := depth > 18 and depth < 28 and absf(player.x - entrance(player).x) < 1.12
	var on_deck := depth <= 18 and x > 27 and x < 45 and player.y >= Ward.HEIGHT - 0.1
	climbing = on_deck or (on_stairs and player.y > 0.05)
	if climbing:
		chase(Vector3(player.x, 0, player.z))
	else:
		chase(foot(-1), foot(1))

func entrance(p: Vector3) -> Vector3:
	return foot(-1 if p.z < 43 else 1)

func on_ramp(p: Vector3) -> Vector3:
	var depth := absf(p.z - 43)
	if depth > 18:
		var center := entrance(p).x
		p.x = clampf(p.x, center - 0.69, center + 0.69)
	p.y = clampf((28 - depth) * Ward.RISE, 0, Ward.HEIGHT)
	return p
