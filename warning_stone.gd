extends MeshInstance3D

const Watcher = preload("res://watcher.gd")
const WINDUP := 0.53
const FLIGHT := 0.75
var _thrower: Watcher
var _next := 4.0
var _age := -1.0
var _start: Vector3
var target: Vector3
var landed := 0

func _init() -> void:
	visible = false
	var stone := SphereMesh.new()
	stone.radial_segments = 6
	stone.rings = 3
	var surface := StandardMaterial3D.new()
	surface.albedo_color = Color("745147")
	surface.emission_enabled = true
	surface.emission = Color("59312b")
	stone.material = surface
	mesh = stone
	scale = Vector3(0.31,0.22,0.26)

func advance(delta: float, player: CharacterBody3D, pack: Array[Watcher], sound) -> void:
	if not visible:
		_next -= delta
		if _next > 0:
			return
		_next = 0.4
		var best := 38.0
		for hunter in pack:
			if not hunter.visible or hunter.fallen > 0 or hunter.strike > 0:
				continue
			var distance := hunter.position.distance_to(player.position)
			if distance < best and distance > 7:
				_thrower = hunter
				best = distance
		if not _thrower:
			return
		visible = true
		_age = 0
	if not is_instance_valid(_thrower) or _thrower.fallen > 0 or not _thrower.visible:
		if is_instance_valid(_thrower):
			_thrower.throw_phase = -1
		_thrower = null
		if _age < WINDUP:
			hide()
			return
	var previous := _age
	_age += delta
	if _thrower:
		_thrower.throw_phase = minf(1,_age/0.88)
	if _age < WINDUP:
		position = _thrower.throwing_hand()
		return
	if previous < WINDUP:
		_start = _thrower.throwing_hand()
		var forward := -player.basis.z
		target = player.position+forward*(5.2+maxf(0,player.velocity.dot(forward))*FLIGHT)
		target.y = 0.13
		sound.echo("bough",_start)
	if _thrower and _age >= 0.88:
		_thrower.throw_phase = -1
		_thrower = null
	var t := (_age-WINDUP)/FLIGHT
	if t < 1:
		position = _start.lerp(target,t)+Vector3.UP*(13.0*t*(1.0-t))
		rotate_x(delta*17)
	else:
		if previous < WINDUP+FLIGHT:
			sound.echo("impact",target)
			landed += 1
		var skip := clampf((t-1.0)*2.5,0,1)
		position = target+Vector3.UP*sin(skip*PI)*0.43+_start.direction_to(target)*skip*0.52
	if _age > 4:
		visible = false
		_next = randf_range(6,13)
