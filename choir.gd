extends Node3D

const FACES := [
	Vector4(-0.2,0.12,0.98,1.12), Vector4(0.9,0.67,0.38,0.91),
	Vector4(-1.25,0.28,0.19,0.85), Vector4(-0.49,1.51,-0.05,0.77),
	Vector4(0.77,-0.95,0.94,0.84), Vector4(-1.06,-0.98,0.80,0.61),
	Vector4(1.47,-0.24,-0.15,0.74)
]
var _heads := MultiMesh.new()
var _mist := MeshInstance3D.new()
var _center: Vector3
var _target: Vector3
var _attack_at := -10.0
var _duration := 1.0
var _skin := ShaderMaterial.new()

func _init(at: Vector3) -> void:
	_center = at
	position = at
	_skin.shader = preload("res://choir.gdshader")
	var head := SphereMesh.new()
	head.radial_segments = 96
	head.rings = 32
	head.radius = 1
	head.height = 2
	head.material = _skin
	_heads.transform_format = MultiMesh.TRANSFORM_3D
	_heads.mesh = head
	_heads.instance_count = FACES.size()
	var knot := MultiMeshInstance3D.new()
	knot.multimesh = _heads
	knot.extra_cull_margin = 2.5
	knot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(knot)
	var veil := QuadMesh.new()
	veil.size = Vector2(26,12)
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://choir_fog.gdshader")
	veil.material = glow
	_mist.mesh = veil
	_mist.position = Vector3(0,-1.7,-2.5)
	_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mist)
	hide()

func lunge(time: float, target: Vector3, duration: float) -> void:
	_target = target
	_attack_at = time
	_duration = duration

func pose(time: float, eye: Vector3, rush := 0.0) -> void:
	var gap := eye.distance_squared_to(_center)
	visible = gap < 92*92
	if not visible:
		return
	position = _center.lerp(eye,0.72*rush) + Vector3(0.56*sin(time*0.52),0.38*sin(time*0.93),0.36*cos(time*0.47))
	var t := (time-_attack_at)/_duration
	if t < 2:
		var charge := smoothstep(0.13,1.0,t)*(1.0-smoothstep(1.0,2.0,t))
		position = position.lerp(_target,charge)
	if absf(eye.x-position.x)+absf(eye.z-position.z) > 0.01:
		look_at(Vector3(eye.x,position.y,eye.z),Vector3.UP,true)
	_skin.set_shader_parameter("breath",time)
	for i in FACES.size():
		var p: Vector4 = FACES[i]
		var phase := time*1.6+i*7.7
		var offset := Vector3(p.x,p.y+sin(phase)*0.13,p.z+cos(phase)*0.12)
		var tilt := Basis.from_euler(Vector3(0.14+sin(phase)*0.18,p.x*0.22,cos(phase*0.7)*0.18))
		_heads.set_instance_transform(i,Transform3D(tilt.scaled_local(Vector3(0.86,1.21,0.83)*p.w),offset))
