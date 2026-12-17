extends "res://locust_queen.gd"

const NEST := Vector3(-6,0,-15)
const HEALTH := 108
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
var mark: MeshInstance3D
var rush: float:
	get:
		return 1.0-impact_in/1.1 if swarm and impact_in > 0 else -1.0

func awaken(game) -> void:
	position = NEST - Vector3.UP*10
	var ring := TorusMesh.new()
	ring.inner_radius = STING_RADIUS-0.09
	ring.outer_radius = STING_RADIUS+0.09
	var venom := StandardMaterial3D.new()
	venom.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	venom.albedo_color = Color(1,0.19,0.025)
	ring.material = venom
	mark = MeshInstance3D.new()
	mark.mesh = ring
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.hide()
	game.add_child(mark)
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
		_track(game.player,delta)
		_fire(game,delta)
		if health > 0:
			_attack(game,delta)
	else:
		fallen += delta
		rotation.z = 1.3*smoothstep(0,1.3,fallen)
		position.y = -10*smoothstep(0.65,3.8,fallen)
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
	pose(age,windup,sting,to_local(target),health <= HEALTH/2,game.hit_time/0.12)
	var raised := smoothstep(0.2,RISE,age)*(1.0-smoothstep(0.1,1.2,fallen))
	game.gear.pose(age,game.step_phase,game.player.get_real_velocity().length_squared() > 0.1,kick,heat,raised)

func _track(body: CharacterBody3D, delta: float) -> void:
	position.y = -10*(1.0-smoothstep(0,RISE,age))
	if impact_in <= -0.35 or age <= RISE:
		position.x = move_toward(position.x,NEST.x+1.4*sin(age*1.1),delta*1.6)
	var offset := body.position-position
	offset.y = 0
	if offset.length_squared() < 5.5*5.5:
		var edge := position + (offset.normalized() if not offset.is_zero_approx() else Vector3.BACK)*5.5
		body.position = Vector3(edge.x,body.position.y,edge.z)
	if impact_in <= -0.35 or age <= RISE:
		rotation.y = atan2(offset.x,offset.z)

func _on_target(camera: Camera3D, center: Vector3, size: float) -> bool:
	var ray := -camera.global_basis.z
	var offset := to_global(center)-camera.global_position
	return offset.dot(ray) > 0 and offset.cross(ray).length_squared() <= size*size

func _fire(game, delta: float) -> void:
	shot_wait = maxf(0,shot_wait-delta)
	heat = maxf(0,heat-delta*(0.76 if cooling else 0.22))
	if heat == 0:
		cooling = false
	if age < RISE or shot_wait > 0 or cooling or not (game.attacking or game.click_slot >= 0):
		return
	game.sound.play("salvo")
	shot_wait = 0.14
	kick = 1.0
	heat = minf(1,heat+0.09)
	cooling = heat >= 1
	var headshot := _on_target(game.camera,HEAD,1.55)
	if not headshot and not _on_target(game.camera,BODY,3.2):
		return
	game.hit_time = 0.12
	game.sound.play("chitin")
	health = maxi(0,health-(3 if headshot else 1))
	if health == 0:
		impact_in = 0
		mark.hide()
		game.sound.play("shatter")
		game.sound.play("deluge")

func _attack(game, delta: float) -> void:
	attack_in -= delta
	if attack_in <= 0:
		swarm = not swarm
		origin = to_global(HEAD)
		target = game.player.position
		target.y = 1.2 if swarm else 0.0
		impact_in = 1.1 if swarm else 1.0
		attack_in = 1.95 if health <= HEALTH/2 else 2.8
		game.sound.play("hive" if swarm else "sting")
		mark.position = target+Vector3.UP*0.08
		mark.visible = not swarm
	else:
		var before := impact_in
		impact_in -= delta
		if before > 0 and impact_in <= 0:
			mark.hide()
			if threatened(game.player.position):
				game._hurt(32 if swarm else 38)
