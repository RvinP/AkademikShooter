extends Node3D

const Queen = preload("res://locust_queen.gd")
const HEAD := Queen.HEAD
const BODY := Queen.BODY
const SWARM_WIDTH := 2.8

var form
var size := 1.0
var age := 0.0
var max_health := 0
var health := 0
var fallen := 0.0
var swarm := false
var attack_in := 0.0
var impact_in := -1.0
var impact_radius := 0.0
var origin := Vector3.ZERO
var target := Vector3.ZERO
var _speed := 0.0
var rush: float:
	get:
		return 1.0-impact_in/1.1 if swarm and impact_in > 0 else -1.0

func awaken(game, shape: GDScript) -> void:
	if form:
		form.free()
	form = shape.new()
	add_child(form)
	age = 0.0
	fallen = 0.0
	_speed = 0.0
	max_health = 36+12*game.peal
	health = max_health
	size = 2.6+0.65*(game.peal-1)
	impact_radius = 1.9+0.36*game.peal
	impact_in = -1.0
	attack_in = 3.1
	swarm = form is Queen
	var foot: Vector3 = game.player.position
	foot.y = 0
	var forward: Vector3 = -game.player.basis.z
	if game.peal == 1:
		forward = forward.rotated(Vector3.UP,-0.39)
	position = (foot+forward*14.5*size).limit_length(game.RADIUS-9.5*size)
	if position.distance_to(foot) < 11*size:
		position = foot-foot.normalized()*14.5*size
	var offset := foot-position
	rotation = Vector3(0,atan2(offset.x,offset.z),0)
	scale = Vector3.ONE*size
	position.y = game.ground.height_at(position)
	target = foot
	show()
	_pose(game)

func threatened(foot: Vector3) -> bool:
	var offset := Vector2(foot.x-target.x,foot.z-target.z)
	if absf(foot.y-target.y) > 4:
		return false
	if not swarm:
		return offset.length_squared() <= impact_radius*impact_radius
	var line := Vector2(target.x-origin.x,target.z-origin.z).normalized()
	return absf(line.cross(offset)) <= SWARM_WIDTH and line.dot(Vector2(foot.x-origin.x,foot.z-origin.z)) >= 0

func advance_fight(game, delta: float) -> void:
	age += delta
	if health > 0:
		_track(game,delta)
		_attack(game,delta)
	else:
		fallen += delta
		rotation.z = 1.3*smoothstep(0,1.3,fallen)
		position.y = game.ground.height_at(position)-10*size*smoothstep(0.65,game.FALL,fallen)
		if fallen >= game.FALL:
			hide()
	_pose(game)

func _pose(game) -> void:
	var windup := 0.0
	var strike := 0.0
	if not swarm and health > 0:
		if impact_in > 0:
			windup = 1.0-impact_in
			strike = 1.0-smoothstep(0,0.24,impact_in)
		else:
			strike = smoothstep(-0.35,0,impact_in)
	if visible:
		form.pose(age,windup,strike,to_local(target),health <= max_health/2,game.hit_time/0.12,game.ground if health > 0 else null)

func _track(game, delta: float) -> void:
	var body: CharacterBody3D = game.player
	var offset := body.position-position
	offset.y = 0
	var distance := offset.length()
	var direction := offset/distance if distance > 0 else basis.z.normalized()
	if distance < 7.5*size and absf(body.position.y-position.y) < 6*size:
		var edge := position+direction*7.5*size
		edge.y = maxf(body.position.y,game.ground.height_at(edge))
		body.position = edge
	var travel := 0.0
	if impact_in <= (0.0 if swarm else -0.35):
		rotation.y = rotate_toward(rotation.y,atan2(direction.x,direction.z),delta*3.6)
		var gap := maxf(0,distance-10.5*size)
		_speed = move_toward(_speed,minf(gap*5,25+game.peal),delta*(4.0 if age < 1.2 else 50.0))
		var next := Vector3(position.x,0,position.z)
		var step := direction*minf(gap,_speed*delta)
		var destination := (next+step).limit_length(game.RADIUS-9.5*size)
		travel = next.distance_to(destination)
		position = destination
	else:
		_speed = 0.0
	position.y = game.ground.height_at(position)
	if form is Queen:
		form.stride(travel/size,_speed/size,delta)

func hit_distance(start: Vector3, direction: Vector3, center: Vector3, radius: float) -> float:
	var offset := to_global(center)-start
	var along := direction.dot(offset)
	var depth := radius*radius*size*size-offset.cross(direction).length_squared()
	if along <= 0 or depth < 0:
		return INF
	return along-sqrt(depth)

func damage(game, amount: int) -> void:
	game.hit_time = 0.12
	game.sound.play("chitin")
	health = maxi(0,health-amount)
	if health == 0:
		impact_in = 0

func _attack(game, delta: float) -> void:
	var before := impact_in
	impact_in -= delta
	if before > 0:
		if not swarm:
			target.y = game.ground.height_at(target)
		if impact_in <= 0:
			if not swarm:
				game.ground.strike(target,2.0+game.peal)
			if threatened(game.player.position):
				game._hurt(32 if swarm else 22+4*game.peal)
	attack_in = maxf(0,attack_in-delta)
	if attack_in > 0:
		return
	var offset: Vector3 = game.player.position-position
	offset.y = 0
	if offset.length_squared() > 13.5*13.5*size*size or basis.z.normalized().dot(offset.normalized()) < 0.98:
		return
	swarm = (form is Queen and not swarm) or absf(game.player.position.y-position.y) > 5
	origin = to_global(HEAD)
	target = game.player.position
	target.y = target.y+1.2 if swarm else game.ground.height_at(target)
	impact_in = 1.1 if swarm else 1.0
	attack_in = (2.35 if health <= max_health/2 else 3.2)-0.08*game.peal
	game.sound.play("hive" if swarm else "sting")
