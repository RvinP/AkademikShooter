extends "res://swarm.gd"

const BELL_RADIUS := 4.5
const COMET_RADIUS := 3.75

func bullet(origin: Vector3, direction: Vector3, reach: float, precision: bool) -> String:
	var hit := _aim(origin,direction,reach)
	return _wound(hit,3 if precision else 1) if hit else ""

func blade(origin: Vector3, direction: Vector3, heavy: bool) -> String:
	var flat := Vector3(direction.x,0,direction.z)
	var front := flat.normalized()
	var reach := 3.15 if heavy else 2.25
	var edge := 0.38 if heavy else 0.88
	var result := ""
	for i in deployed:
		var zombie := zombies[i]
		if zombie.dead or zombie.arrival:
			continue
		var offset := zombie.position - origin
		offset.y = 0
		if offset.length_squared() > (reach+0.5)*(reach+0.5):
			continue
		var side := offset.normalized()
		if side.dot(front) < edge:
			continue
		var hit := _trace(i,origin,direction,reach)
		if not hit:
			var sweep := side * flat.length() + Vector3.UP * direction.y
			hit = _trace(i,origin,sweep,reach)
		if hit:
			result = _wound(hit,3 if heavy else 2)
	return result

func _wound(hit: Hit, power: int) -> String:
	var zombie := zombies[hit.index]
	if hit.part == "torso":
		zombie.wounds += power
		hit.fatal = zombie.wounds >= 3
	var part := _impact(hit)
	if part == "torso" and not zombie.dead:
		zombie.shove *= 0.4
	return part

func prism(origin: Vector3, direction: Vector3) -> String:
	return _burst(origin, origin, 10.0, Vector2(direction.x, direction.z).normalized())

func bell(origin: Vector3, _direction: Vector3) -> String:
	return _burst(origin, origin, BELL_RADIUS)

func comet(origin: Vector3, direction: Vector3) -> String:
	var hit := _aim(origin, direction.normalized(), 40.0)
	if not hit:
		return ""
	hit.part = "head"
	_impact(hit)
	_burst(origin, hit.point, COMET_RADIUS)
	return hit.part

func _burst(origin: Vector3, center: Vector3, radius: float, fan := Vector2.ZERO) -> String:
	var result := ""
	for i in deployed:
		var zombie := zombies[i]
		if zombie.dead or zombie.arrival:
			continue
		var target := zombie.position + HEAD
		var offset := Vector2(target.x - center.x, target.z - center.z)
		if offset.length_squared() > radius * radius:
			continue
		if fan != Vector2.ZERO and fan.dot(offset.normalized()) < 0.8:
			continue
		if not routes.clear(center, target) or (origin != center and not routes.clear(origin, target)):
			continue
		var hit := Hit.new()
		hit.index = i
		hit.part = "head"
		hit.point = target
		hit.ray = center.direction_to(target)
		result = _impact(hit)
	return result
