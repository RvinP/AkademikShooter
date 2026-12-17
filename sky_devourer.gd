extends Node3D

const SPAN := 500.0
const INK := Color("1b131d")
const BONE := Color("b3826e")
var _wings: Array[Node3D] = []
var _maws: Array[Node3D] = []
var _skin := preload("res://worm_tissue.gd").new()
var _wait := 0.0
var _age := -1.0
var _anchor: Vector3
var _forward: Vector3
var _target := Vector3.INF

func _init(delay: float) -> void:
	_wait = delay
	visible = false
	_skin.material.shader = preload("res://sky_devourer.gdshader")
	_skin.material.set_shader_parameter("grain",preload("res://siege_patina.png"))
	_skin.grow([Vector4(0,39,-134,1),Vector4(0,19,-68,27),Vector4(0,7,-23,41),Vector4(0,4,0,45),Vector4(0,1,24,31),Vector4(0,3,33,1)],INK,Color("3a1c24"),0.78,34)
	for s: float in [-1,1]:
		for i in 4:
			var x := s*(6.0+6.6*i)
			var y := 18.0-1.6*i
			_skin.grow([Vector4(x,y,6,6),Vector4(x,y,28-3*i,4.2),Vector4(x,y-1,31-3*i,0.4)],Color("751313"),Color("ff3922"),0.43,12,2.4)
			_skin.grow([Vector4(x,y+3,4,7),Vector4(x*1.6,y+9,13-5*i,4),Vector4(x*2.7,y+24,0,0.2)],INK,BONE,0.66,9)
	_skin.attach(self)
	for s: float in [-1,1]:
		var wing := Node3D.new()
		add_child(wing)
		_wings.append(wing)
		_skin.grow([Vector4(0,0,-12,21),Vector4(57*s,14,0,22),Vector4(102*s,29,6,14),Vector4(168*s,22,-18,8),Vector4(s*SPAN/2,36,-63,0.4)],INK,INK,0.65,14)
		for i in 42:
			var r := i/42.0
			var x := 34+155*r
			var y := 8+18*sin(PI*0.88*r)
			var z := 2-23*r*r
			var length := (110+17*sin(i*8.766))*(1-r*0.73)
			_skin.grow([Vector4(x*s,y,z,8),Vector4((x+15)*s,y-8,z-length*0.43,8),Vector4((x+45)*s,y+4*cos(i*4.2)-21,z-length,0.07)],INK,Color("43272b"),0.39,7)
		for j in 8:
			var x := 75+14*j
			_skin.grow([Vector4(s*x,22,0,5),Vector4(s*(x+18),12,20,3),Vector4(s*(x+23),-14,21,0.07)],INK,BONE,1,7)
		_skin.attach(wing)
	for j in 10:
		var petal := Node3D.new()
		add_child(petal)
		_maws.append(petal)
		petal.position = Vector3(0,-5,18)
		_skin.grow([Vector4(0,18,-16,11),Vector4(0,19,7,10),Vector4(0,12,21,5),Vector4(0,5,30,0.02)],INK,BONE,0.61,12)
		for k in 6:
			_skin.grow([Vector4(0,16,2+3*k,3),Vector4(0,10-k,5+3*k,1.52),Vector4(0,6-k,3+3*k,0.03)],INK,BONE,1,6)
		_skin.attach(petal)

func approaching() -> bool:
	return visible and _age >= 4.8 and not _target.is_finite()

func dive(target: Vector3) -> bool:
	if _age < 6.7:
		return false
	_target = target
	return true

func advance(delta: float, camera: Camera3D, sound) -> void:
	if not visible:
		_wait -= delta
		if _wait > 0:
			return
		visible = true
		_age = 0
		_anchor = camera.global_position
		_target = Vector3.INF
		_forward = -camera.global_basis.z
		_forward.y = 0
		_forward = _forward.normalized()
		rotation.y = atan2(-_forward.x,-_forward.z)
		sound.play("near")
	var last := _age
	_age += delta
	if _age >= 10:
		visible = false
		_wait = randf_range(47,76)
		return
	var dive := smoothstep(2.6,8.7,_age)
	var gape := smoothstep(5.1,8.1,_age)
	var climb := smoothstep(8.3,10.0,_age)
	var eye := _anchor.lerp(camera.global_position,dive)
	if _target.is_finite():
		eye = eye.lerp(_target,smoothstep(6.7,7.65,_age))
	position = eye+_forward*(454-411*dive-157*climb)+Vector3.UP*(188-147*dive+137*climb)
	rotation.x = 0.22+0.29*dive-1.46*climb
	_skin.material.set_shader_parameter("presence",smoothstep(0,2.3,_age)*(1.0-climb))
	for i in _wings.size():
		_wings[i].rotation.z = (1-2*i)*(0.18*sin(_age*1.84)+0.32*gape)
	for i in _maws.size():
		_maws[i].basis = Basis(Vector3.BACK,i*TAU/10+0.1*_age)*Basis(Vector3.RIGHT,-gape*0.97-0.09*sin(_age*3+i))
	if last < 6.1 and _age >= 6.1:
		sound.play("crack")
