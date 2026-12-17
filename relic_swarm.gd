extends "res://swarm.gd"

const Props = preload("res://night_props.gd")
const CHAIN_REACH := 4.5
const CHAIN_LIMIT := 7
const PULL_RADIUS := 14.0

func use(tool: int, origin: Vector3, direction: Vector3, level: int, limit := INF) -> String:
	var reach := minf(Props.reach(tool, level),limit)
	var ray := direction.normalized()
	match tool:
		Props.CLAWS, Props.SWORD:
			return _cut(origin, ray, reach, tool == Props.SWORD)
		Props.BELLOWS, Props.FLAIL:
			return _sweep(origin, ray, reach, tool == Props.FLAIL, level)
		Props.STAKE:
			return _pierce(origin, ray, reach, level)
	var hit := _aim(origin, ray, reach)
	if not hit:
		return ""
	match tool:
		Props.COIL:
			return _chain(origin, hit, CHAIN_LIMIT + level)
		Props.PISTOLS, Props.HARPOON:
			var radius := 0.85 + level * 0.55
			var second := _neighbor(origin,hit,radius,false) if level else null
			var part := _hook(origin,hit) if tool == Props.HARPOON else _wound(hit,1)
			if second:
				if tool == Props.HARPOON:
					_hook(origin,second)
				else:
					_wound(second,1)
			return part
	return ""

func _hook(origin: Vector3, hit: Hit) -> String:
	var part := _wound(hit,2)
	var victim := zombies[hit.index]
	if not victim.dead:
		var pull := origin - victim.position
		pull.y = 0
		var distance := clampf(pull.length()-0.9,0.0,6.0)
		victim.shove = pull.normalized()*sqrt(32.0*distance)
	return part

func pull(center: Vector3, delta: float, collapse: bool) -> int:
	var ground := Vector3(center.x, 0, center.z)
	var radius := 6.0 if collapse else 1.8
	var kills := 0
	for i in deployed:
		var zombie := zombies[i]
		if zombie.dead:
			continue
		var offset := ground - zombie.position
		var gap := offset.length_squared()
		if gap > PULL_RADIUS * PULL_RADIUS or not routes.clear(center, zombie.position + Vector3.UP * center.y):
			continue
		if gap > radius * radius:
			var speed := lerpf(12.0, 7.0, gap / (PULL_RADIUS * PULL_RADIUS))
			zombie.position = routes.slide(zombie.position, offset.normalized() * speed * delta)
			if zombie.position.distance_squared_to(ground) > radius * radius:
				continue
		var point := zombie.position + zombie.head_offset
		if not routes.clear(center, point):
			continue
		var hit := Hit.new()
		hit.index = i
		hit.part = "head"
		hit.point = point
		hit.ray = point.direction_to(center)
		_impact(hit)
		kills += 1
	return kills

func reap(eye: Vector3, reach: float, limit: int, exposed: Callable) -> PackedVector3Array:
	var victims: Array[Hit] = []
	for i in deployed:
		var zombie := zombies[i]
		if zombie.dead:
			continue
		var point := zombie.position + Vector3.UP * 1.2
		var distance := eye.distance_squared_to(point)
		if distance > reach * reach:
			continue
		var rank := victims.size()
		while rank > 0 and distance < eye.distance_squared_to(victims[rank-1].point):
			rank -= 1
		if rank >= limit or not exposed.call(point):
			continue
		var hit := victims.pop_back() as Hit if victims.size() == limit else Hit.new()
		hit.index = i
		hit.point = point
		victims.insert(rank, hit)
	var sources := PackedVector3Array()
	for hit in victims:
		hit.ray = hit.point.direction_to(eye)
		hit.part = "torso"
		hit.fatal = true
		_impact(hit)
		sources.append(hit.point)
	return sources

func _cut(origin: Vector3, ray: Vector3, reach: float, sword: bool) -> String:
	var flat := Vector3(ray.x, 0, ray.z)
	var front := flat.normalized()
	var edge := 0.38 if sword else 0.88
	var result := ""
	for i in deployed:
		var zombie := zombies[i]
		if zombie.dead:
			continue
		var offset := zombie.position - origin
		offset.y = 0
		if offset.length_squared() > (reach + 0.7) * (reach + 0.7):
			continue
		var side := offset.normalized()
		if side.dot(front) < edge:
			continue
		var hit := _trace(i, origin, ray, reach)
		if not hit:
			var sweep := side * flat.length() + Vector3.UP * ray.y
			hit = _trace(i, origin, sweep, reach)
		if hit:
			result = _wound(hit, 3 if sword else 2)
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

func _pierce(origin: Vector3, ray: Vector3, reach: float, level: int) -> String:
	var nearest := INF
	var result := ""
	for i in deployed:
		var zombie := zombies[i]
		if zombie.dead:
			continue
		var offset := zombie.position + Vector3.UP - origin
		var hit: Hit
		if offset.cross(ray).length_squared() <= 1.44:
			hit = _trace(i,origin,ray,reach)
		if level and not hit:
			var side := signf(ray.cross(offset).y)
			var fork := ray.rotated(Vector3.UP,side*Props.spread(level))
			if offset.cross(fork).length_squared() <= 1.44:
				hit = _trace(i,origin,fork,reach)
		if hit:
			_wound(hit, 3)
			var distance := origin.distance_squared_to(hit.point)
			if distance < nearest:
				nearest = distance
				result = hit.part
	return result

func _sweep(origin: Vector3, ray: Vector3, reach: float, flail: bool, level: int) -> String:
	var result := ""
	for i in deployed:
		var zombie := zombies[i]
		if zombie.dead:
			continue
		var target := zombie.position + zombie.head_offset
		var offset := target - origin
		if offset.length_squared() > (reach + 0.5) * (reach + 0.5):
			continue
		if flail:
			if absf(offset.y) > 1.0:
				continue
			if offset.y > 0.18:
				target.y = zombie.position.y + 1.14
		elif ray.y * offset.dot(ray) < offset.y - 0.18:
			target.y = zombie.position.y + 1.14
		var toward := origin.direction_to(target)
		if origin.distance_squared_to(target) > reach * reach or (not flail and toward.dot(ray) < Props.flame_edge(level)):
			continue
		var hit := _trace(i, origin, toward, reach)
		if hit:
			hit.fatal = true
			result = _impact(hit)
	return result

func _neighbor(origin: Vector3, hit: Hit, radius: float, head: bool) -> Hit:
	var center := zombies[hit.index].position
	var best := radius * radius
	var next: Hit
	for i in deployed:
		var zombie := zombies[i]
		if zombie.dead or i == hit.index:
			continue
		var gap := center.distance_squared_to(zombie.position)
		if gap > best:
			continue
		var target := zombie.position + (zombie.head_offset if head else Vector3.UP * 1.14)
		var candidate := _trace(i, hit.point, hit.point.direction_to(target), radius)
		if candidate and routes.clear(origin, candidate.point):
			best = gap
			next = candidate
	return next

func _chain(origin: Vector3, hit: Hit, count: int) -> String:
	var part := hit.part
	for link in count:
		hit.fatal = true
		_impact(hit)
		if link + 1 == count:
			break
		hit = _neighbor(origin,hit,CHAIN_REACH,part == "head")
		if not hit:
			break
	return part
