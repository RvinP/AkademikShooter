extends Node3D

signal damage(amount: int)
signal breach(panel: StaticBody3D)
signal sound(cue: String)
signal surfaced
signal cleared

const Routes = preload("res://swarm_routes.gd")
const Props = preload("res://night_props.gd")
const Outbreak = preload("res://outbreak.gd")
const Maw = preload("res://roof_worm.gd")
const ROOF := Vector3(0,24,14)
const Sentinels = preload("res://sentinels.gd")

var boss
var _burrowing := false
var health := 0
var maximum := 0
var impact: Vector3
var routes: Routes

func _site(foot: Vector3, facing: Vector3) -> Vector3:
	var floor_point := Vector3(foot.x, 0, foot.z)
	routes.chase(foot)
	var best := routes.cell(floor_point)
	var score := INF
	for i in routes.points.size():
		var distance := routes.distance[i]
		if distance < 3 or distance > 20:
			continue
		var point := routes.points[i]
		var offset := point - floor_point
		var rank := absf(offset.length() - 7) - 2 * offset.normalized().dot(facing)
		if not routes.open_space(point):
			rank += 5.0
		if rank >= score or not routes.clear(floor_point + Vector3.UP, point + Vector3.UP):
			continue
		best = i
		score = rank
	return routes.points[best]

func summon(number: int, hp: int, foot: Vector3, facing: Vector3, dorm) -> void:
	_burrowing = number == 2
	maximum = hp
	health = hp
	var spawn := _site(foot, facing)
	if dorm:
		boss = Outbreak.new()
		boss.breach.connect(breach.emit)
	else:
		boss = Sentinels.new()
	_mount()
	if dorm:
		boss.setup(number, spawn, routes, dorm)
	else:
		boss.setup(number, spawn, routes)
	sound.emit("roar")

func _mount() -> void:
	boss.damage.connect(damage.emit)
	boss.attack.connect(sound.emit)
	add_child(boss)

func pistol_reach(eye: Vector3, ray: Vector3) -> float:
	var reach := Props.reach(Props.PISTOLS)
	if not boss:
		return reach
	var center: Vector3 = boss.target()
	if not _aimed(Props.PISTOLS,eye,ray,center,boss.radius,0):
		return reach
	var offset := center-eye
	return maxf(0,offset.dot(ray) - sqrt(maxf(0,boss.radius*boss.radius-offset.cross(ray).length_squared())))

func _aimed(tool: int, eye: Vector3, ray: Vector3, center: Vector3, radius: float, level: int) -> bool:
	if not center.is_finite():
		return false
	var offset := center - eye
	if offset.length() - radius > Props.reach(tool,level):
		return false
	var alignment := ray.dot(offset.normalized())
	match tool:
		Props.CLAWS, Props.SWORD, Props.BELLOWS:
			if alignment < (0.8 if tool == Props.BELLOWS else 0.55):
				return false
		_:
			if tool not in [Props.FLAIL, Props.NOVA] and (alignment <= 0 or offset.cross(ray).length_squared() > radius * radius):
				return false
	return routes.clear(eye, center)

func strike(tool: int, eye: Vector3, ray: Vector3, level := 0) -> bool:
	if not boss or not _aimed(tool,eye,ray,boss.target(),boss.radius,level):
		return false
	var power := 3
	match tool:
		Props.PISTOLS, Props.CLAWS: power = 2
		Props.STAKE: power = 6
		Props.NOVA: power = 5
	apply_hit(power)
	return true

func apply_hit(power: int) -> void:
	impact = boss.target()
	health = maxi(0, health - power)
	boss.flash()
	if _burrowing and health * 2 <= maximum:
		_burrowing = false
		health = maximum / 2
		boss.queue_free()
		boss = Maw.new()
		boss.position = ROOF
		_mount()
		surfaced.emit()
	elif health == 0:
		boss.queue_free()
		boss = null
		cleared.emit()
