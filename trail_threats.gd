extends Node3D

const Echo = preload("res://trail_echo.gd")
const Props = preload("res://night_props.gd")
const Trail = Echo.Trail
const ELDERS := Echo.Elders.PILGRIM+1
const WARNING := 1.65
const RADIUS := 2.55
const REACH := 88.0
enum { SKY = -4, CHOIR, FLOCK, IDLE }

var slain := 0
var attacker := IDLE
var wind := 0.0
var _feet: Array[StaticBody3D] = []
var _wait := 0.25
var _age := 0.0
var _last := -1
var _mark := MeshInstance3D.new()
var _pulse := MeshInstance3D.new()
var _stone := MeshInstance3D.new()
var _launch: Vector3
var _ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.ZERO,1)

func _ready() -> void:
	var game = get_parent()
	if not game.underground:
		for i in Echo.GIANTS.size():
			var foot: Vector3 = Echo.GIANTS[i]
			var size := Vector3(16,6,16)
			if i < ELDERS:
				size = Vector3(5*Echo.Elders.SCALE,6,5*Echo.Elders.SCALE)
				if foot.z < -100:
					size = Vector3(12,6,19) if foot.x < 0 else Vector3(22,6,29)
			var body := StaticBody3D.new()
			body.add_to_group(&"giant_footprint")
			add_child(body)
			_feet.append(body)
			game._box(body,foot+Vector3.UP*3,size)
			if slain & (1 << i):
				_retire(game,i)
	var ring := TorusMesh.new()
	ring.inner_radius = RADIUS-0.18
	ring.outer_radius = RADIUS
	ring.rings = 48
	ring.ring_segments = 6
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("ff682d")
	ring.material = glow
	_mark.mesh = ring
	_pulse.mesh = ring
	_mark.add_child(_pulse)
	var rock := SphereMesh.new()
	rock.radial_segments = 9
	rock.rings = 5
	var ember := StandardMaterial3D.new()
	ember.albedo_color = Color("350e0a")
	ember.emission_enabled = true
	ember.emission = Color("e34614")
	rock.material = ember
	_stone.mesh = rock
	_stone.scale = Vector3(2.4,1.9,2.1)
	for part: MeshInstance3D in [_mark,_pulse,_stone]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part: MeshInstance3D in [_mark,_stone]:
		part.hide()
		add_child(part)

func offer(shot) -> void:
	var game = get_parent()
	var eye: Vector3 = game.camera.global_position
	for i in _feet.size():
		if slain & (1 << i) or eye.distance_squared_to(Echo.GIANTS[i]) > 140*140:
			continue
		if i < ELDERS:
			game.elders.offer(i,shot,_hit.bind(game,i))
		else:
			game.echoes.gods.offer(i-ELDERS,shot,_hit.bind(game,i))

func _hit(tool: int, _damage: int, game, i: int) -> void:
	if tool != Props.STAKE:
		game.sound.play("crack")
		game._notice("Pancerz olbrzyma   /   Znajdź gwoździarkę")
		return
	slain |= 1 << i
	_retire(game,i)
	game.hit_time = 0.18
	game.sound.echo("elder",Echo.GIANTS[i]+Vector3.UP*8)
	game._notice(Echo.NAMES[i]+"   /   Pokonano olbrzyma")

func _retire(game, i: int) -> void:
	_feet[i].collision_layer = 0
	game.echoes.silence(i)
	if i < ELDERS:
		game.elders._elders[i].base.hide()
	else:
		game.echoes.gods._gods[i-ELDERS].hide()
	if attacker == i:
		_finish()

func _giant(foot: Vector3, echo) -> int:
	if _last < 0 and echo.kind == Echo.GIANT:
		return echo.index
	for step in _feet.size():
		var i := (_last+1+step)%_feet.size()
		if not (slain & (1 << i)) and foot.distance_squared_to(Echo.GIANTS[i]) <= REACH*REACH:
			return i
	return IDLE

func _choose(game, foot: Vector3) -> void:
	var echo = game.echoes
	var nameplate: String
	var cue := "roar"
	var source: Vector3
	var shore := foot.distance_squared_to(Trail.LAKES[0]) < 68*68
	if not game.underground and echo.sky.approaching():
		if not echo.sky.dive(foot+Vector3.UP):
			return
		attacker = SKY
		nameplate = "Nalot"
		cue = "bough"
		source = foot+Vector3.UP*15
	elif _wait > 0:
		return
	elif shore or foot.distance_squared_to(Trail.Mouth.EXIT) < 54*54:
		source = Trail.LAKES[0]+Vector3.UP if shore else Trail.Mouth.EXIT+Vector3.UP*2.7
		_ray.exclude = []
		_ray.from = source
		if _sheltered(foot):
			_wait = 0.25
			return
		attacker = FLOCK
		nameplate = "Rój"
		cue = "bough"
		echo.flock.flush(source,_ray.to,WARNING)
	elif foot.distance_squared_to(Trail.LAKES[1]) < 68*68 and game.choir.visible:
		attacker = CHOIR
		nameplate = "Chór"
		source = game.choir.position
		game.choir.lunge(game.outside,foot+Vector3.UP*1.35,WARNING)
	else:
		attacker = _giant(foot,echo)
		if attacker == IDLE:
			return
		_last = attacker
		nameplate = Echo.NAMES[attacker]
		source = _head(game)
		_ray.exclude = [_feet[attacker].get_rid()]
	_age = 0.0
	_mark.position = Vector3(foot.x,0.16,foot.z)
	_mark.show()
	_pulse.scale = Vector3.ONE*0.1
	game.sound.warn(cue,source)
	game.warn(nameplate)

func _sheltered(foot: Vector3) -> bool:
	_ray.to = foot+Vector3.UP*1.35
	return not get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()

func _head(game) -> Vector3:
	if attacker < ELDERS:
		return game.elders._elders[attacker].skull.global_position
	return game.echoes.gods._gods[attacker-ELDERS].head.global_position

func _throw(game, t: float) -> bool:
	wind = smoothstep(0.0,0.36,t)*(1.0-smoothstep(0.4,0.8,t))
	if t < 0.36:
		return false
	if not _stone.visible:
		_launch = _head(game)
		_stone.position = _launch
		_stone.show()
	var flight := (t-0.36)/0.64
	var point := _launch.lerp(_mark.position,flight)+Vector3.UP*(45.0*flight*(1.0-flight))
	_ray.from = _stone.position
	_ray.to = point
	var block := get_world_3d().direct_space_state.intersect_ray(_ray)
	if not block.is_empty():
		game.sound.echo("impact",block.position)
		return true
	_stone.position = point
	_stone.rotation.x = 9.0*(t-0.36)
	return false

func _finish() -> void:
	_wait = 5.6 if attacker >= 0 else 10.0
	attacker = IDLE
	wind = 0
	_mark.hide()
	_stone.hide()

func advance(delta: float, game) -> void:
	var foot: Vector3 = game.player.position
	if attacker == IDLE:
		_wait -= delta
		_choose(game,foot)
		return
	_age += delta
	var t := minf(1.0,_age/WARNING)
	_pulse.scale = Vector3.ONE*lerpf(0.1,1.0,t)
	if attacker >= 0 and _throw(game,t):
		_finish()
		return
	if t < 1:
		return
	game.sound.echo("impact",_mark.position)
	var offset := foot-_mark.position
	if offset.x*offset.x+offset.z*offset.z <= RADIUS*RADIUS:
		if attacker != FLOCK or not _sheltered(foot):
			game._hurt(16 if attacker >= 0 or attacker == SKY else 10)
	_finish()
