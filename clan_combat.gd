extends RefCounted

enum { HUNTER, MAMMOTH, MAW }
const LEASH := 40.0

class Fighter:
	var body: Node3D
	var kind: int
	var hp: int
	var speed: float
	var reach: float
	var damage: int
	var tell: float
	var radius: float
	var sweep := PhysicsShapeQueryParameters3D.new()
	var saved: Transform3D
	var fallen := 0.0
	var windup := 0.0
	var charge := 0.0
	var recovery := 0.0

	func _init(actor: Node3D, species: int, health: int, pace: float, range_m: float, harm: int, warning: float, width: float) -> void:
		body = actor
		kind = species
		hp = health
		speed = pace
		reach = range_m
		damage = harm
		tell = warning
		radius = width
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = 1.7
		sweep.shape = shape
		sweep.collision_mask = 1

var fighters: Array[Fighter] = []
var animal: Fighter
var active := false
var _ray := PhysicsRayQueryParameters3D.new()

func _init(tribe: Array, mammoth: Node3D, maw: Node3D) -> void:
	_ray.collision_mask = 1
	_ray.hit_from_inside = true
	for i in tribe.size():
		fighters.append(Fighter.new(tribe[i],HUNTER,54,4.4+0.19*i,2.25,12,0.54+0.04*(i%3),0.46))
	if mammoth.visible:
		animal = Fighter.new(mammoth,MAMMOTH,240,3.8,4.8,36,1.12,1.72)
	elif maw.visible:
		animal = Fighter.new(maw,MAW,116,7.2,3.9,22,0.72,1.13)
	if animal:
		fighters.append(animal)

func _clear(actor: Node3D, game) -> bool:
	_ray.from = actor.global_position + Vector3.UP*1.25
	_ray.to = game.player.global_position + Vector3.UP
	return actor.get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()

func nearby(target: Vector3, game) -> bool:
	for f in fighters:
		var radius := 11.0 if f.kind == MAMMOTH else 8.5
		if f.body.position.distance_squared_to(target) < radius*radius and _clear(f.body,game):
			return true
	return false

func _move(f: Fighter, motion: Vector3) -> float:
	var actor := f.body
	var world := actor.get_parent_node_3d().global_basis
	f.sweep.transform = Transform3D(Basis.IDENTITY,actor.global_position+Vector3.UP)
	f.sweep.motion = world*motion*1.2
	if actor.get_world_3d().direct_space_state.cast_motion(f.sweep)[0] < 1:
		return 0
	actor.position += motion
	return 1

func _approach(f: Fighter, toward: Vector3, delta: float) -> float:
	var wish := toward.normalized()
	for other in fighters:
		if other == f or other.hp <= 0:
			continue
		var offset := f.body.position-other.body.position
		var spacing := f.radius+other.radius+0.35
		if offset.length_squared() < spacing*spacing:
			wish += offset.normalized()*(spacing-offset.length())*1.8
	return _move(f,wish.limit_length(1.0)*f.speed*delta)

func _connect(f: Fighter, toward: Vector3, game) -> bool:
	var front := f.body.basis.z.normalized()
	if toward.length_squared() > f.reach*f.reach or toward.dot(front) < 0:
		return false
	var width := 1.75 if f.kind == MAMMOTH else 0.94
	if absf(toward.cross(front).y) > width or not _clear(f.body,game):
		return false
	game._hurt(f.damage)
	return true

func _fight(f: Fighter, toward: Vector3, delta: float, game) -> float:
	if f.charge > 0:
		var motion := f.body.basis.z.normalized()*12.0*delta
		var step := _move(f,motion)
		f.charge -= delta
		if _connect(f,toward-motion*step,game) or step < 1:
			f.charge = 0
		if f.charge <= 0:
			f.recovery = 1.8
		return step
	if f.windup > 0:
		f.windup = maxf(0,f.windup-delta)
		if f.windup == 0:
			if f.kind == MAMMOTH:
				f.charge = 1.12
			else:
				_connect(f,toward,game)
				f.recovery = 1.25
		return 0
	f.recovery = maxf(0,f.recovery-delta)
	if f.recovery > 0.89:
		return 0
	var goal := atan2(toward.x,toward.z)
	var turn := 2.1 if f.kind == MAMMOTH else 6.4
	f.body.rotation.y = rotate_toward(f.body.rotation.y,goal,turn*delta)
	var distance := toward.length()
	var range_m := 14.0 if f.kind == MAMMOTH else f.reach-0.31
	if distance <= range_m and _clear(f.body,game):
		if f.recovery == 0 and absf(angle_difference(f.body.rotation.y,goal)) < 0.08:
			f.windup = f.tell
			if f.kind != HUNTER:
				game.sound.echo("roar",f.body.global_position)
		return 0
	if f.body.basis.z.dot(toward) > 0:
		return _approach(f,toward,delta)
	return 0

func advance(delta: float, time: float, target: Vector3, game) -> void:
	var local := target.length_squared() < LEASH*LEASH
	for f in fighters:
		var run := 0.0
		if f.hp <= 0 or f.fallen > 0:
			var duration := 1.46 if f.kind == MAMMOTH else 0.64
			f.fallen = move_toward(f.fallen,1.0 if f.hp <= 0 else 0.0,delta/duration)
		elif local or f.windup > 0 or f.charge > 0:
			run = _fight(f,target-f.body.position,delta,game)
		var guard := 0.0
		var strike := 0.0
		if f.hp > 0:
			if f.windup > 0:
				strike = 1.0-smoothstep(0,0.22,f.windup)
				guard = smoothstep(0,0.23,f.tell-f.windup)*(1.0-strike)
			elif f.recovery > 0:
				strike = smoothstep(0.89,1.25,f.recovery)
		var pose_time := 0.0 if f.fallen == 1 else time
		match f.kind:
			HUNTER: f.body.pose(pose_time,run,strike,guard,f.fallen)
			MAMMOTH: f.body.pose(pose_time,run,guard,f.fallen)
			MAW: f.body.pose(pose_time,run,strike,guard,f.fallen)
