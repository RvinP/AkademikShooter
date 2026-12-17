extends "res://titan_arms.gd"

const NAMES := ["Iglica", "Rój", "Burznik"]
const DESCRIPTIONS := ["Działo szynowe • przebija cele", "Moździerz • wybuch kasetowy", "Szybkie wyładowania w jeden cel"]
const INTERVALS := [0.50,0.42,0.125]
const KICK := [0.85,1.0,0.39]
const REACH := 900.0
const BLAST := 85.0

var _trail := MeshInstance3D.new()
var _ribbon := ImmediateMesh.new()
var _glow := StandardMaterial3D.new()
var _light := OmniLight3D.new()
var _time := 0.0
var _life := 0.0

func _ready() -> void:
	super()
	_rig.scale = Vector3.ONE*0.00078
	_slide.position = Vector3(0,54,-87)
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow.vertex_color_use_as_albedo = true
	_glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail.mesh = _ribbon
	_trail.top_level = true
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail)
	_trail.global_transform = Transform3D.IDENTITY
	_light.omni_range = 4.0
	add_child(_light)
	hold(RAIL,0,0,0)

func hold(slot: int, phase: float, swing: float, time: float) -> void:
	for i in _barrels.size():
		_barrels[i].visible = i == slot
	var kick: float = swing*swing*KICK[slot]
	_rig.position = Vector3(0.096+0.004*sin(phase),-0.114+0.003*sin(phase*2)+0.0015*sin(time*2.7),-0.216+kick*0.029)
	_rig.rotation = Vector3(0.032+kick*0.045,0.091,-0.064+0.017*sin(phase)+kick*0.043)
	match slot:
		RAIL:
			_flash.position.z = kick*45
		MORTAR:
			_slide.rotation.z = smoothstep(0.0,0.76,swing)*TAU/6
		ARC:
			_orbit.rotation.z = 0.86-1.94*swing+0.08*sin(time*17)
	_finish.set_shader_parameter("charge",1.0-swing+0.12*sin(time*6))
	_fill.light_energy = 0.048+kick*0.065
	_life = maxf(0,_life-(time-_time))
	_time = time
	_trail.visible = _life > 0
	_glow.albedo_color.a = minf(1,_life*9)
	_light.visible = _life > 0.065
	_light.light_energy = maxf(0,_life-0.065)*8

func fire(slot: int, eye: Vector3, ray: Vector3, targets: Array[Vector3], radius: float) -> Dictionary[int,int]:
	var hits: Dictionary[int,int] = {}
	var closest := -1
	var stop := REACH
	if ray.y < 0 and eye.y > 0:
		stop = minf(stop,-eye.y/ray.y)
	for i in targets.size():
		if not targets[i].is_finite():
			continue
		var offset := targets[i]-eye
		var distance := ray.dot(offset)
		var chord := radius*radius-(offset-ray*distance).length_squared()
		if distance <= 0 or chord < 0:
			continue
		var entry := maxf(0,distance-sqrt(chord))
		if entry >= stop:
			continue
		if slot == RAIL:
			hits[i] = 12
		else:
			stop = entry
			closest = i
	var point := eye+ray*stop
	if slot == ARC and closest != -1:
		hits[closest] = 3
	elif slot == MORTAR and stop < REACH:
		for i in targets.size():
			if not targets[i].is_finite():
				continue
			var gap := maxf(0,targets[i].distance_to(point)-radius)
			if gap <= BLAST:
				hits[i] = 10 if i == closest else 9-roundi(gap*3/BLAST)
	_shot(slot,point,stop < REACH,hits,targets,radius)
	return hits

func _shot(slot: int, point: Vector3, contact: bool, hits: Dictionary[int,int], targets: Array[Vector3], radius: float) -> void:
	var muzzle: Vector3 = _rig.to_global(MUZZLES[slot])
	var tint: Color = CORES[slot]
	_life = 0.105 if slot == ARC else 0.18
	_light.global_position = muzzle
	_light.light_color = tint
	_light.visible = true
	_light.light_energy = 1.0
	_trail.visible = true
	_glow.albedo_color.a = 1
	_ribbon.clear_surfaces()
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_glow)
	_burst(muzzle,0.04,tint)
	if slot == ARC:
		_arc(muzzle,point,tint)
	else:
		_streak(muzzle,point,tint,0.004)
	if slot == RAIL:
		for i in hits:
			_burst(targets[i].move_toward(muzzle,radius),14.5,tint)
	if contact:
		_burst(point,21.0 if slot == MORTAR else 9.5,tint)
		if slot == MORTAR:
			for i in 6:
				var axis := global_basis*Vector3.RIGHT.rotated(Vector3.BACK,TAU*i/6+_time)
				var bomblet := point+axis*(BLAST*0.72)
				_streak(point,bomblet,tint,0.0025)
				_burst(bomblet,15.0,tint)
	_ribbon.surface_end()

func _arc(a: Vector3, b: Vector3, tint: Color) -> void:
	var previous := a
	for i in range(1,21):
		var t := i*0.05
		var angle := _time*115+i*2.41+sin(i*4.3)
		var side := global_basis*Vector3.RIGHT.rotated(Vector3.BACK,angle)
		var point := a.lerp(b,t)
		var spread := minf(13.0,point.distance_to(a)*0.043)*sin(t*PI)
		point += side*spread
		_streak(previous,point,tint,0.0025)
		if i%3 == 0:
			var fork := point+side*spread*1.6
			_streak(point,fork,tint,0.0013)
			_streak(fork,fork.lerp(b,0.08)+side*spread,tint,0.0008)
		previous = point

func _burst(point: Vector3, size: float, tint: Color) -> void:
	for i in 11:
		var axis := global_basis*Vector3.RIGHT.rotated(Vector3.BACK,TAU*i/11+_time*9)
		_streak(point,point+axis*size*(0.78+0.26*sin(i*7.5)),tint,0.002)

func _streak(a: Vector3, b: Vector3, tint: Color, width: float) -> void:
	var normal := (b-a).cross(global_basis.z).normalized()
	var start := normal*(width*a.distance_to(global_position))
	var end := normal*(width*b.distance_to(global_position))
	_strip(a,b,start*2.5,end*2.5,Color(tint,0.32))
	_strip(a,b,start,end,tint)

func _strip(a: Vector3, b: Vector3, start: Vector3, end: Vector3, tint: Color) -> void:
	_ribbon.surface_set_color(tint)
	_ribbon.surface_add_vertex(a-start)
	_ribbon.surface_add_vertex(a+start)
	_ribbon.surface_add_vertex(b+end)
	_ribbon.surface_add_vertex(b+end)
	_ribbon.surface_add_vertex(b-end)
	_ribbon.surface_add_vertex(a-start)
