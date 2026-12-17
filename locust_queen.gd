extends Node3D

const Carving = preload("res://locust_queen_mesh.gd")
const HEAD := Vector3(0,4.35,2.4)
const BODY := Vector3(0,3.05,0)
const LINKS := 11
const BARB := 1.95

var _shell: ShaderMaterial
var _skin: ShaderMaterial
var _body: MeshInstance3D
var _head: MeshInstance3D
var _wings: Array[MeshInstance3D] = []
var _legs: Array[MeshInstance3D] = []
var _tail: Array[MeshInstance3D] = []
var _sting: MeshInstance3D
var _venom := OmniLight3D.new()
var _gait := 0.0
var _run := 0.0

func _init() -> void:
	var shape := Carving.new()
	_shell = shape.material
	_skin = _shell.duplicate()
	_skin.set_shader_parameter("portrait",true)
	_body = _part(self, shape.thorax())
	_head = _part(self, shape.portrait())
	_head.material_override = _skin
	var thigh := shape.femur()
	var sickle := shape.tibia()
	for s: int in [-1, 1]:
		var wing := shape.wing(s)
		for i in 2:
			var fan := _part(_body, wing)
			fan.position = Vector3(s*1.38,1.1-i*0.39,-0.84-i*0.66)
			fan.scale = Vector3.ONE * (1.0 if i == 0 else 0.79)
			_wings.append(fan)
		for i in 4:
			_legs.append(_part(self, thigh))
			_legs.append(_part(self, sickle))
	var link := shape.link()
	for i in LINKS:
		_tail.append(_part(self, link))
	_sting = _part(self, shape.stinger())
	_venom.light_color = Color("ff3b0d")
	_venom.omni_range = 4.8
	add_child(_venom)
	pose(0.0,0.0,0.0,Vector3.ZERO,false,0.0)

func _part(parent: Node3D, mesh: ArrayMesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	parent.add_child(part)
	return part

func _span(part: MeshInstance3D, start: Vector3, end: Vector3, outside: Vector3, width: float) -> void:
	var axis := end - start
	var right := outside.cross(axis).normalized()
	var ridge := axis.cross(right).normalized()
	part.transform = Transform3D(Basis(right*width,ridge*width,axis),start)

func stride(travel: float, speed: float, delta: float) -> void:
	_gait += maxf(3.1*delta,travel*TAU/5.6)
	_run = move_toward(_run,smoothstep(0,8,speed),delta*6)

func _stride(i: int, brace: float, fury: float, ground) -> void:
	var s := -1 if i < 4 else 1
	var row := i % 4
	var front := 1.0 - row/3.0
	var phase := _gait + i*2.7
	var step := maxf(sin(phase),0.0) * (1.0-brace)
	var spread := sin(front*PI)
	var outward := Vector3(s,0,0)
	var hip := _body.transform * Vector3(s*(1.44+0.38*spread),-0.2,-1.88+3.09*front)
	var knee := Vector3(s*(2.94+1.6*spread),4.15+front*0.55,-3.35+6.01*front)
	knee.y += 0.19*cos(phase) + 0.46*step - 0.61*brace + 0.17*fury
	var swing := -1.4*cos(phase)*_run
	knee.z += 0.26*sin(phase) + 0.29*front*brace + 0.47*swing
	var point := Vector3(s*(3.46+1.89*spread),-0.04,-4.21+8.54*front)
	point.z += swing + 0.24*s
	if ground:
		point.y += (ground.height_at(to_global(point))-global_position.y)/global_basis.y.length()
	point.y += (0.32+0.32*fury+0.61*_run)*step*step
	var girth := 0.87+0.26*front
	_span(_legs[2*i],hip,knee,Vector3.UP,girth)
	_span(_legs[2*i+1],knee,point,outward,girth)

func _strike(age: float, windup: float, sting: float, target: Vector3, charge: float) -> void:
	var sway := sin(age*1.81)*0.46
	var hook := Vector3(1.95+sway,7.11+0.26*cos(age*2.65),3.53)
	hook += windup*Vector3(0.64,1.53,-0.36)
	var tip := hook.lerp(target,sting)
	tip.y += 3.9*sting*(1.0-sting)
	var direction := Vector3(-0.32,-0.86,0.43).lerp(Vector3(0,-1,0.16),sting).normalized()
	var bulb := tip - direction*BARB
	var start := _body.transform * Vector3(0,0.34,-2.36)
	var crest := Vector3(5.47+sway,9.18+0.54*windup,-1.47)
	var reach := bulb - crest
	var bend := Vector3(-0.72,1.11,1.81).lerp(Vector3(reach.x*0.29,1.08,reach.z*0.42),sting)
	var last := start
	for i in LINKS:
		var next: Vector3
		if i < 5:
			next = start.bezier_interpolate(Vector3(3.21,3.74,-4.58),crest+Vector3(0.81,-1.49,-2.43),crest,(i+1)/5.0)
		else:
			next = crest.bezier_interpolate(crest+bend,bulb-direction*1.33,bulb,(i-4)/float(LINKS-5))
		var ridge := Vector3.RIGHT.lerp(Vector3.UP,clampf((i-2)*0.23,0.0,1.0))
		if i > 7:
			ridge = Vector3.UP.lerp(Vector3.LEFT,(i-7)/3.0)
		_span(_tail[i],last,next,ridge,1.04-0.048*i)
		last = next
	_span(_sting,bulb,tip,Vector3.LEFT,1.0)
	_venom.position = bulb.lerp(tip,0.58)
	_venom.light_energy = charge*6.2

func pose(age: float, windup: float, sting: float, target: Vector3, frenzy: bool, hit: float, ground = null) -> void:
	var fury := 1.0 if frenzy else 0.0
	var breath := sin(age*2.82+0.31*sin(age*4.01))
	var brace := maxf(windup,sting)
	var charge := brace*(0.85+0.15*sin(age*28.0))
	_body.position = BODY + Vector3(0.054*sin(age*1.4),0.082*breath-0.12*brace,-0.11*hit)
	_body.rotation = Vector3(0.028*breath-0.064*sting,0,0.037*sin(age*1.97))
	_head.position = HEAD
	_head.rotation = Vector3(0.15+0.038*breath-0.073*hit+0.055*sting,0.049*sin(age*1.55),0.042*sin(age*2.25)+0.089*hit)
	var gape := 0.042*breath+0.103*brace+0.038*fury+0.02*sin(age*11.37)
	_skin.set_shader_parameter("jaw",gape)
	_skin.set_shader_parameter("age",age)
	var pulse := Vector3(charge,fury,hit)
	_skin.set_shader_parameter("pulse",pulse)
	_shell.set_shader_parameter("pulse",pulse)
	for i in _wings.size():
		var s := -1 if i < 2 else 1
		var back := i%2
		var beat := sin(age*13.9+back*1.64+s*0.19)+0.36*sin(age*26.8)
		var flare := 0.19*brace + (0.068+0.072*fury)*beat
		_wings[i].rotation = Vector3(0.082*beat,s*(0.16+0.25*beat),s*(flare-back*0.47))
	for i in 8:
		_stride(i,brace,fury,ground)
	_strike(age,windup,sting,target,charge)
