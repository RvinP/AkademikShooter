extends "res://locust_queen.gd"

const NEST := Vector3(-6,0,-15)
const HEALTH := 480
const CLEARANCE := 7.5
const STANDOFF := 10.5
const STING_REACH := 13.5
const STING_RADIUS := 3.6
const SWARM_WIDTH := 2.8
const RISE := 1.2

var age := 0.0
var health := HEALTH
var fallen := 0.0
var heat := 0.0
var cooling := false
var kick := 0.0
var shot_wait := 0.0
var swarm := true
var attack_in := 2.6
var impact_in := -1.0
var origin := Vector3.ZERO
var target := Vector3.ZERO
var _speed := 0.0
var _ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.ZERO,1)
var rush: float:
	get:
		return 1.0-impact_in/1.1 if swarm and impact_in > 0 else -1.0

func awaken(game) -> void:
	position = NEST
	var offset: Vector3 = game.player.position-position
	rotation.y = atan2(offset.x,offset.z)
	game.gear.show()
	game.sound.play("brood")
	show()
	advance_fight(game,0.0)

func threatened(foot: Vector3) -> bool:
	var offset := Vector2(foot.x-target.x,foot.z-target.z)
	if not swarm:
		return offset.length_squared() <= STING_RADIUS*STING_RADIUS
	var line := Vector2(target.x-origin.x,target.z-origin.z).normalized()
	return absf(line.cross(offset)) <= SWARM_WIDTH and line.dot(Vector2(foot.x-origin.x,foot.z-origin.z)) >= 0

func advance_fight(game, delta: float) -> void:
	age += delta
	kick = maxf(0,kick-delta/0.13)
	if health > 0:
		_track(game,delta)
		_fire(game,delta)
		if health > 0:
			_attack(game,delta)
	else:
		fallen += delta
		rotation.z = 1.3*smoothstep(0,1.3,fallen)
		position.y = game.ground.height_at(position)-10*smoothstep(0.65,3.8,fallen)
		if fallen >= 3.8:
			hide()
	var windup := 0.0
	var sting := 0.0
	if not swarm and health > 0:
		if impact_in > 0:
			windup = 1.0-impact_in
			sting = 1.0-smoothstep(0,0.24,impact_in)
		else:
			sting = smoothstep(-0.35,0,impact_in)
	pose(age,windup,sting,to_local(target),health <= HEALTH/2,game.hit_time/0.12,game.ground if health > 0 else null)
	var raised := 1.0-smoothstep(0.1,1.2,fallen)
	game.gear.pose(age,game.step_phase,game.player.get_real_velocity().length_squared() > 0.1,kick,heat,raised)

func _track(game, delta: float) -> void:
	var body: CharacterBody3D = game.player
	var offset := body.position-position
	offset.y = 0
	var distance := offset.length()
	var direction := offset/distance if distance > 0 else basis.z
	if distance < CLEARANCE:
		var edge := position+direction*CLEARANCE
		edge.y = maxf(body.position.y,game.ground.height_at(edge))
		body.position = edge
	var travel := 0.0
	if impact_in <= (0.0 if swarm else -0.35):
		rotation.y = rotate_toward(rotation.y,atan2(direction.x,direction.z),delta*3.6)
		var gap := maxf(0,distance-STANDOFF)
		_speed = move_toward(_speed,minf(gap*5,25),delta*(4.0 if age < RISE else 50.0))
		var next := Vector3(position.x,0,position.z)
		var step := direction*minf(gap,_speed*delta)
		var destination := (next+step).limit_length(game.RADIUS-9.5)
		travel = next.distance_to(destination)
		position = destination
	else:
		_speed = 0.0
	position.y = game.ground.height_at(position)
	_gait += maxf(3.1*delta,travel*TAU/5.6)
	_run = move_toward(_run,smoothstep(0,8,_speed),delta*6)

func _hit_distance(direction: Vector3, center: Vector3, radius: float) -> float:
	var offset := to_global(center)-_ray.from
	var along := direction.dot(offset)
	var depth := radius*radius-offset.cross(direction).length_squared()
	if along <= 0 or depth < 0:
		return INF
	return along-sqrt(depth)

func _fire(game, delta: float) -> void:
	shot_wait = maxf(0,shot_wait-delta)
	heat = maxf(0,heat-delta*(0.76 if cooling else 0.22))
	if heat == 0:
		cooling = false
	if shot_wait > 0 or cooling or not (game.attacking or game.click_slot >= 0):
		return
	game.sound.play("salvo")
	shot_wait = 0.14
	kick = 1.0
	heat = minf(1,heat+0.09)
	cooling = heat >= 1
	var sight: Transform3D = game.camera.get_camera_transform()
	var direction := -sight.basis.z
	_ray.from = sight.origin
	var head := _hit_distance(direction,HEAD,1.55)
	var shell := _hit_distance(direction,BODY,3.2)
	var distance := minf(head,shell)
	_ray.to = _ray.from+direction*minf(distance,game.camera.far)
	var terrain := get_world_3d().direct_space_state.intersect_ray(_ray)
	if not terrain.is_empty():
		game.ground.strike(terrain.position,1.6)
		return
	if distance == INF:
		return
	game.hit_time = 0.12
	game.sound.play("chitin")
	health = maxi(0,health-(3 if head <= shell else 1))
	if health == 0:
		impact_in = 0
		game.sound.play("shatter")

func _attack(game, delta: float) -> void:
	var before := impact_in
	impact_in -= delta
	if before > 0:
		if not swarm:
			target.y = game.ground.height_at(target)
		if impact_in <= 0:
			if not swarm:
				game.ground.strike(target,4.5)
			if threatened(game.player.position):
				game._hurt(32 if swarm else 38)
	attack_in = maxf(0,attack_in-delta)
	if attack_in > 0:
		return
	var offset: Vector3 = game.player.position-position
	offset.y = 0
	if swarm and offset.length_squared() > STING_REACH*STING_REACH:
		return
	if basis.z.dot(offset.normalized()) < 0.98:
		return
	swarm = not swarm
	origin = to_global(HEAD)
	target = game.player.position
	target.y = game.ground.height_at(target)+(1.2 if swarm else 0.0)
	impact_in = 1.1 if swarm else 1.0
	attack_in = 1.95 if health <= HEALTH/2 else 2.8
	game.sound.play("hive" if swarm else "sting")
