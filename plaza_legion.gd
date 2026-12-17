extends Node3D

const STRENGTH := 1000
const FIRST_FLIGHT := 160
const REINFORCEMENTS := 30
const HIP := 1.4
const REACH := 3.14
const GOLDEN_ANGLE := 2.39996323

class Fiend:
	var center: Vector3
	var hp: int
	var pace: float
	var size: float
	var seed: float
	var pain := 0.0

class Host:
	var airborne: bool
	var count := 0
	var fighters: Array[Fiend] = []
	var formation := PackedVector3Array()
	var batch := MultiMesh.new()

	func _init(flying: bool, capacity: int) -> void:
		airborne = flying
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.instance_count = capacity
		batch.visible_instance_count = 0
		for i in capacity:
			fighters.append(Fiend.new())
			var radius := sqrt(REACH * REACH + i * (10.4 if flying else 3.9))
			var angle := i * GOLDEN_ANGLE
			var rise := 0.6 + sqrt(i) * (0.78 + 0.46 * sin(i * 1.72)) if flying else 0.0
			formation.append(Vector3(radius * cos(angle), rise, radius * sin(angle)))

	func remove(i: int) -> void:
		count -= 1
		var fallen := fighters[i]
		fighters[i] = fighters[count]
		fighters[count] = fallen

var _march := Host.new(false, STRENGTH - FIRST_FLIGHT)
var _flight := Host.new(true, FIRST_FLIGHT + 6 * REINFORCEMENTS)
var _hosts: Array[Host] = [_march, _flight]
var _skin := preload("res://plaza_legion_mesh.gd").new()
var _age := 0.0
var _beat := 0.0
var buried := 0
var living: int:
	get: return _march.count + _flight.count

func _ready() -> void:
	for host in _hosts:
		var bodies := MultiMeshInstance3D.new()
		host.batch.mesh = _skin.build(host.airborne)
		bodies.multimesh = host.batch
		bodies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bodies)

func unleash(game) -> void:
	_age = 0.0
	_beat = 0.0
	buried = 0
	_flight.count = FIRST_FLIGHT + (game.peal - 1) * REINFORCEMENTS
	_march.count = STRENGTH - _flight.count
	var player: Vector3 = game.player.position
	var foot := Vector3(player.x, 0, player.z)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4139 * game.peal
	_skin.material.set_shader_parameter("age", 0.0)
	for host in _hosts:
		var turn := Basis(Vector3.UP, game.peal + (PI if host.airborne else 0.0))
		for i in host.count:
			var mob := host.fighters[i]
			mob.seed = rng.randf()
			mob.pain = 0.0
			mob.size = rng.randf_range(0.90, 1.24)
			mob.hp = 2 + floori((game.peal - 1) * 0.5) + int(host.airborne or mob.size > 1.15)
			mob.pace = rng.randf_range(9.0, 14.0) + 1.1 * game.peal + (6.0 if host.airborne else 0.0)
			var offset := turn * host.formation[i]
			offset.y = 0
			offset = offset.normalized() * (38.0 + 112.0 * sqrt(float(i) / host.count))
			var point := foot + offset
			if point.length_squared() > game.RADIUS * game.RADIUS:
				point = (foot - offset).limit_length(game.RADIUS)
			point.y = maxf(0, player.y) + rng.randf_range(9, 40) if host.airborne else game.ground.height_at(point) + HIP * mob.size
			mob.center = point
			_pose(host, i, player, 1.0, 0.0)
		host.batch.visible_instance_count = host.count

func advance(game, delta: float) -> void:
	if living == 0:
		return
	_age += delta
	_beat += delta
	_skin.material.set_shader_parameter("age", _age)
	var period: float = 1.21 - 0.055 * game.peal
	var strike := _beat >= period
	if strike:
		_beat = fmod(_beat, period)
	var swing := 1.0 - smoothstep(0.0, 0.26, minf(_beat, period - _beat))
	var player: Vector3 = game.player.position
	var target := player + Vector3.UP * HIP
	var foot := Vector3(player.x, 0, player.z)
	var radius: float = game.RADIUS
	var dive := smoothstep(2.0, 8.0, -player.y)
	var attackers := 0
	for host in _hosts:
		var turn := Basis(Vector3.UP, game.peal + (PI - _age * 0.29 if host.airborne else _age * 0.12))
		var i := 0
		while i < host.count:
			var mob := host.fighters[i]
			var offset := turn * host.formation[i]
			var approach := Vector3(offset.x, 0, offset.z)
			if dive > 0.0:
				approach -= approach.normalized() * (2.4 * dive)
			var goal := foot + approach
			if goal.length_squared() > radius * radius:
				goal = goal.normalized() * (2.0 * radius - goal.length())
			goal.y = target.y + offset.y + 2.0 * dive if host.airborne else mob.center.y
			var step := mob.pace * delta
			var next := mob.center.move_toward(goal, step)
			if host.airborne:
				if next.y < HIP:
					next.y = maxf(next.y, game.ground.height_at(next) + HIP)
			else:
				var floor_y: float = game.ground.height_at(next)
				if floor_y < -8.0:
					host.remove(i)
					buried += 1
					continue
				next.y = floor_y + HIP * mob.size
			var gap := next.distance_squared_to(target)
			if gap < REACH * REACH:
				var side := Vector3(next.x - foot.x, 0, next.z - foot.z)
				side = side.normalized() * REACH if side != Vector3.ZERO else Vector3.RIGHT * REACH
				next.x = foot.x + side.x
				next.z = foot.z + side.z
			var run := 1.0 if step == 0 else minf(1.0, next.distance_to(mob.center) / step)
			mob.center = next
			mob.pain = maxf(0, mob.pain - delta * 6.0)
			if strike and gap < 3.8 * 3.8:
				attackers += 1
			_pose(host, i, player, run, swing if gap < 5.0 * 5.0 else 0.0)
			i += 1
		host.batch.visible_instance_count = host.count
	if attackers > 0:
		game._hurt(2 + game.peal + mini(attackers - 1, 3))

func _pose(host: Host, i: int, player: Vector3, run: float, swing: float) -> void:
	var mob := host.fighters[i]
	var facing := Vector3(player.x - mob.center.x, 0, player.z - mob.center.z).normalized()
	if facing == Vector3.ZERO:
		facing = Vector3.BACK
	var basis := Basis(Vector3.UP.cross(facing), Vector3.UP, facing)
	host.batch.set_instance_transform(i, Transform3D(basis.scaled(Vector3.ONE * mob.size), mob.center))
	host.batch.set_instance_custom_data(i, Color(mob.seed, run, swing, mob.pain))

func nearest(from: Vector3) -> Vector3:
	var best := INF
	var point := Vector3.INF
	for host in _hosts:
		for i in host.count:
			var center := host.fighters[i].center
			var distance := center.distance_squared_to(from)
			if distance < best:
				best = distance
				point = center
	return point

func blast(center: Vector3, radius: float, damage: int) -> int:
	return beam(center, center, radius, damage)

func beam(origin: Vector3, end: Vector3, width: float, damage: int) -> int:
	var hits := 0
	var reach := width * width
	var sphere := origin == end
	for host in _hosts:
		for i in range(host.count - 1, -1, -1):
			var mob := host.fighters[i]
			var point := origin if sphere else Geometry3D.get_closest_point_to_segment(mob.center, origin, end)
			if mob.center.distance_squared_to(point) <= reach:
				hits += 1
				mob.hp -= damage
				if mob.hp <= 0:
					host.remove(i)
				else:
					mob.pain = 1.0
		host.batch.visible_instance_count = host.count
	return hits
