extends Node3D

const POSITIONS := [Vector3(24,0,-172), Vector3(-10,0,-515), Vector3(-26,0,-2330)]
const Tissue = preload("res://worm_tissue.gd")
const PIT := Color("030204")
const TAR := Color("100d0d")
const HIDE := Color("38251f")
const SCAR := Color("894433")
const BLOOD := Color("500c09")
const HORN := Color("977453")
const BONE := Color("dfcfaa")
const SIDES := [-1.0, 1.0]
enum { CARRIER, WIDOW, HUNGER }

class God extends Node3D:
	var chest := Node3D.new()
	var head := Node3D.new()
	var limbs: Array[Node3D] = []
	var jaws: Array[Node3D] = []
	var trophies: Array[Node3D] = []
	var toes := PackedVector3Array()
	var knees := PackedVector3Array()

	func _init(site: Vector3, yaw: float, waist: float, neck: Vector3) -> void:
		position = site
		rotation.y = yaw
		chest.position.y = waist
		head.position = neck
		add_child(chest)
		chest.add_child(head)
		hide()

var _gods: Array[God] = [
	God.new(POSITIONS[CARRIER], -0.75, 13.6, Vector3(0,0.5,4.6)),
	God.new(POSITIONS[WIDOW], 0.51, 11.2, Vector3(0,12.6,3.3)),
	God.new(POSITIONS[HUNGER], 0.94, 10.6, Vector3(0,15.7,2.7))
]
var _skin := Tissue.new()

func _init() -> void:
	_skin.material.shader = preload("res://forest_elders.gdshader")
	_skin.material.set_shader_parameter("grain", preload("res://siege_patina.png"))
	_carrier(_gods[CARRIER])
	_widow(_gods[WIDOW])
	_hunger(_gods[HUNGER])
	for god in _gods:
		add_child(god)

func _hinge(host: Node3D, at: Vector3, group: Array[Node3D]) -> Node3D:
	var joint := Node3D.new()
	joint.position = at
	host.add_child(joint)
	group.append(joint)
	return joint

func _ring(p: Vector3, radius: float) -> Vector4:
	return Vector4(p.x,p.y,p.z,radius)

func _hook(start: Vector3, bend: Vector3, tip: Vector3, width: float, root := HIDE, point := BONE) -> void:
	_skin.grow([_ring(start,width), _ring(start.lerp(bend,0.7),width*0.81), _ring(bend.lerp(tip,0.24),width*0.5), _ring(tip,0.009)], root, point, 0.8, 8)

func _eye(p: Vector3, r: float, light: Color) -> void:
	var depth := Vector3.BACK*r
	_skin.grow([_ring(p-depth,r*0.5),_ring(p-depth*0.32,r*1.1),_ring(p,r),_ring(p+depth*0.26,0.01)], TAR, PIT, 0.77, 18)
	_skin.grow([_ring(p,r*0.61),_ring(p+depth*0.31,r*0.54),_ring(p+depth*0.46,r*0.33),_ring(p+depth*0.49,0.01)], BLOOD, light, 0.87, 16, 1.0)

func _trophy() -> ArrayMesh:
	_skin.grow([Vector4(0,0.3,0,0.18),Vector4(0.13,-1,0,0.09),Vector4(-0.15,-3,0.21,0.11),Vector4(0,-3.9,0.2,0.32)], TAR, BLOOD, 1, 7)
	_skin.grow([Vector4(0,-3.35,0,0.05),Vector4(0,-3.6,0,0.99),Vector4(0,-4,0,1.26),Vector4(0,-4.58,0.22,0.93),Vector4(0,-4.94,0.32,0.55),Vector4(0,-5.95,0.75,0.38),Vector4(0,-6.2,0.82,0.52),Vector4(0,-6.4,0.86,0.02)], HORN, BONE, 0.76, 19)
	for s: float in SIDES:
		_skin.grow([Vector4(s*0.76,-3.93,0,0.41),Vector4(s*1.25,-3.8,0,0.39),Vector4(1.95*s,-3.57,-0.36,0.27),Vector4(2.27*s,-2.98,-0.28,0.17),Vector4(2.06*s,-2.14,0.3,0.01)], HORN, TAR, 1, 10)
		_skin.grow([Vector4(0.67*s,-4.36,0.2,0.34),Vector4(0.72*s,-4.32,0.65,0.45),Vector4(0.72*s,-4.36,0.84,0.39),Vector4(0.65*s,-4.39,0.93,0.01)], HIDE, PIT, 1, 11)
		_hook(Vector3(1.02*s,-4.15,0.22),Vector3(1.27*s,-4.9,0.53),Vector3(s*0.49,-5.53,0.66),0.23,BONE,HORN)
		_hook(Vector3(0.23*s,-6.27,1.03),Vector3(0.19*s,-6.03,1.17),Vector3(0.09*s,-5.49,1.1),0.17,PIT,PIT)
	return _skin.finish()

func _carrier(god: God) -> void:
	var skull := _trophy()
	for s: float in SIDES:
		for i in 4:
			var z := 1.5-i
			var hip := Vector3(s*2.35,13.6,z*2.4)
			var knee := Vector3(s*(10.3-1.42*absf(z)),20.6-i*0.56+sin(i+2*s),z*5.2)
			var toe := Vector3(s*(8.1-1.86*absf(z)),0,z*3.93)
			var hock := knee.lerp(toe,0.55)+Vector3(s*0.61,0,0.45)
			var leg := _hinge(god,Vector3.ZERO,god.limbs)
			god.toes.append(toe)
			god.knees.append(knee)
			_skin.grow([_ring(hip,1.19),_ring(hip.lerp(knee,0.21),1.48),_ring(hip.lerp(knee,0.7),0.58),_ring(knee,0.95),_ring(knee+Vector3(s,-0.84,0),0.81),_ring(hock,0.46),_ring(hock+Vector3.DOWN,0.63),_ring(toe.lerp(hock,0.18),0.19),_ring(toe+Vector3.DOWN*0.38,0.11)], HIDE, TAR, 0.82, 13)
			_hook(knee,knee+Vector3(0.4*s,1.6,0),knee+Vector3(0,2.2,-1),0.68,TAR,HORN)
			_hook(knee+Vector3(s,-0.5,0.38),hock+Vector3(0,1,0.65),toe.lerp(hock,0.2),0.31,SCAR,HIDE)
			for j in 4:
				var barb := hock.lerp(toe,0.12*j)
				_hook(barb,barb+Vector3(-s,0.49,0),barb+Vector3(-s*1.22,1.48-j*0.18,0.18),0.31,TAR,HORN)
			_skin.attach(leg)
			if i == 0:
				var trophy := _hinge(leg,hip.lerp(knee,0.7),god.trophies)
				trophy.scale = Vector3.ONE*(1.12+s*0.12)
				_skin.attach(trophy,skull)
		var pendant := _hinge(god.chest,Vector3(1.86*s,-1.7,1.56+s),god.trophies)
		pendant.scale = Vector3.ONE*(0.95-s*0.16)
		_skin.attach(pendant,skull)
	_skin.grow([Vector4(0,1.3,-7.3,0.03),Vector4(0,2,-6.5,1.9),Vector4(0,2.3,-4.3,3.58),Vector4(0,1,-1.1,3.91),Vector4(0,-0.3,1.6,3.15),Vector4(0,0,3.5,3.4),Vector4(0,0.45,5.1,1.75)], TAR, HIDE, 1.1, 26)
	for i in 11:
		var z := 3.5-i*0.86
		var y := 2.8-0.31*z
		_hook(Vector3(0,y-1,z),Vector3(0,y+1,z-0.1),Vector3(sin(i)*0.46,y+2.6+sin(i*0.7),z-2),0.68,TAR,HORN)
		for s: float in SIDES:
			var flank := Vector3(s*(3.52+0.31*cos(i)),y-2,z)
			_hook(Vector3(0,y,z),flank+Vector3(0,1.1,0),flank+Vector3(-0.6*s,-4.1,1.28),0.51,HORN,HIDE)
	_skin.attach(god.chest)
	_skin.grow([Vector4(0,0,-1.9,1.51),Vector4(0,0,-0.45,2.79),Vector4(0,0.23,1.08,2.56),Vector4(0,0.36,2,1.72),Vector4(0,0.35,2.48,0.05)], TAR, SCAR, 1.19, 24)
	for s: float in SIDES:
		for i in 3:
			var p := Vector3(s*(0.91+0.57*i),0.27+0.49*i,2.47-0.5*i)
			_eye(p,0.79-0.12*i,Color("ff9338"))
			_hook(p+Vector3(0,0.33,-0.39),p+Vector3(0.5*s,0.72,0.25),p+Vector3(s*1.4,1.85,-0.96),0.39,HORN,HIDE)
		for j in 6:
			var x := s*(0.18+j*0.26)
			_hook(Vector3(x,-0.6,1.85),Vector3(x,-1.79,2.54),Vector3(x*0.66,-3.3+sin(j*3.6),2.05),0.22,HIDE,BONE)
	_skin.attach(god.head)
	for s: float in SIDES:
		var jaw := _hinge(god.head,Vector3(s*1.85,-0.98,1.26),god.jaws)
		_skin.grow([Vector4(0,0.44,0,0.61),Vector4(s*0.5,-0.49,0.67,0.9),Vector4(s*0.7,-1.57,1.36,0.69),Vector4(s*0.46,-3,1.53,0.43),Vector4(-s*0.54,-4.36,1.49,0.22),Vector4(-s*1.65,-4.61,1.1,0.01)], HIDE,BONE,0.84,13)
		_skin.attach(jaw)

func _widow(god: God) -> void:
	for s: float in SIDES:
		var z := 1.58*s
		_skin.grow([Vector4(1.5*s,12.1,0,1.35),Vector4(2.3*s,10.4,0,1.87),Vector4(3.1*s,8.6,z,1.41),Vector4(3.8*s,6.6,z+1.12,0.72),Vector4(3.89*s,6.1,z+1.12,0.98),Vector4(4.5*s,4.84,z,0.82),Vector4(4.68*s,2.8,z-0.84,0.51),Vector4(4.76*s,0.86,z,0.47),Vector4(4.88*s,-0.29,z+0.36,0.88)], HORN,HIDE,1.11,16)
		for j in 4:
			var foot := Vector3(4.72*s,0.6,z)
			_hook(foot,foot+Vector3(s*(j-1),0,1.5),foot+Vector3(s*(j-1.24),-0.78,2.54-0.21*j),0.42,HIDE,TAR)
	_skin.attach(god)
	_skin.grow([Vector4(0,-1.6,0,1.31),Vector4(0,-0.32,0,3.09),Vector4(-0.72,1.79,-0.65,1.68),Vector4(-0.78,3.93,-1.4,1.42),Vector4(-0.4,5.64,-0.73,2.7),Vector4(0,8.54,0,4.72),Vector4(0,10.1,0.13,4.15),Vector4(0,10.85,0.23,2.31),Vector4(0,12.35,1.6,1.68),Vector4(0,12.6,3.45,1.47)], HIDE,HORN,0.63,27)
	for s: float in SIDES:
		for i in 8:
			var t := i/7.0
			var x := s*(2.62+2.35*t)
			var y := 4.65+i*0.72
			_skin.grow([Vector4(-0.6+0.6*t,y,-1.71,0.34),Vector4(0.71*x,y+0.22,-1.48,0.51),Vector4(x,y,-0.21,0.42),Vector4(0.8*x,y-0.62,0.61+1.35*t,0.36),Vector4(0.18*x,y-0.98,0.71+t*2.1,0.32),Vector4(-0.35+0.37*t,y-1.65,0.33+2*t,0.03)], HIDE,BONE,0.75,11)
		for i in 6:
			var a := 0.19+i*0.22
			var tip := Vector3(s*(2+10*sin(a)),9.5+10*cos(a)+sin(4.3*i+s),-3.1-i*0.4)
			_hook(Vector3(1.2*s,8.46,-0.87),Vector3(tip.x*0.75,tip.y-3,tip.z*0.44),tip,0.97,HIDE,HORN)
	_skin.attach(god.chest)
	for s: float in SIDES:
		var arm := _hinge(god.chest,Vector3(4.39*s,9.1,0),god.limbs)
		var wrist := Vector3(3.85*s,-13.7,2.44)
		_skin.grow([Vector4(-1.68*s,0,0,1.14),Vector4(0.56*s,-0.3,0,1.69),Vector4(1.64*s,-2.1,-0.18,1.29),Vector4(2.66*s,-5.76,-1.3,0.64),Vector4(3.03*s,-6.51,-1.64,0.86),Vector4(3.67*s,-8.22,-0.56,0.98),_ring(wrist+Vector3.UP*0.96,0.41),_ring(wrist,0.55),_ring(wrist+Vector3.DOWN*1.34,1.03),_ring(wrist+Vector3.DOWN*1.87,0.36)], HORN,SCAR,0.83,16)
		_hook(Vector3(3*s,-6.7,-1.48),Vector3(4.8*s,-8.46,0),wrist,0.48,BONE,HORN)
		for j in 5:
			var x := (j-2.0)*s
			var reach := 4.83-0.36*x*x
			_skin.grow([_ring(wrist+Vector3(0.3*x,-1.19,0),0.31),_ring(wrist+Vector3(0.58*x,-2.19,0.53),0.23),_ring(wrist+Vector3(0.82*x,-reach*0.83,1.38),0.18),_ring(wrist+Vector3(0.86*x,-reach,0.64),0.12),_ring(wrist+Vector3(0.81*x,-reach-0.33,-0.21),0.01)], SCAR,TAR,0.92,9)
		_skin.attach(arm)
	_skin.grow([Vector4(0,3.58,-0.49,0.03),Vector4(0,3.11,-0.3,1.93),Vector4(0,1.74,0,2.83),Vector4(0,0.18,0,2.55),Vector4(0,-1.6,0.31,1.85),Vector4(0,-3.9,0.52,1.46),Vector4(0,-4.56,0.63,0.04)], BONE,HIDE,0.94,24)
	_skin.grow([Vector4(0,0.89,2.09,0.06),Vector4(0,0,2.36,0.84),Vector4(0,-1.46,2.35,1.24),Vector4(0,-3.31,2,1.02),Vector4(0,-4.55,1.47,0.04)], PIT,PIT,0.44,19)
	for s: float in SIDES:
		_eye(Vector3(1.14*s,1.02,2.32),0.77,Color("ffe7bd"))
		_hook(Vector3(0,1.19,2.54),Vector3(1.26*s,1.95,2.6),Vector3(2.64*s,1.68,0.07),0.42,HORN,BONE)
		for i in 21:
			var a := -0.77+i*0.11
			var x := s*(2.85*cos(a)+0.26*sin(i*7.7))
			var z := -2.54*sin(a)
			var reach := 5.69+3.1*sin(1.73*i+s)+i*0.11
			_skin.grow([Vector4(0,3.28,-0.77,0.38),Vector4(x*0.69,2.93,z*0.68,0.67),Vector4(x,1.55,z,0.45),Vector4(x*1.12,-1.8,z-0.41,0.32),Vector4(x*0.86,-reach*0.76,z-0.49,0.19),Vector4(x*1.24,-reach,z+0.81,0.01)], TAR,PIT,0.62,7)
	_skin.attach(god.head)
	for s: float in SIDES:
		var jaw := _hinge(god.head,Vector3(s*0.65,0.35,2.06),god.jaws)
		_skin.grow([Vector4(0,0,-0.18,0.49),Vector4(0.81*s,-0.78,0,0.68),Vector4(0.97*s,-2.14,0.23,0.49),Vector4(0.64*s,-3.8,-0.03,0.39),Vector4(-0.27*s,-5.23,-0.52,0.02)], HORN,SCAR,0.88,12)
		for i in 10:
			var y := 0.56+i*0.4
			var p := Vector3(s*(0.24+0.61*sin(y*0.71)),-y,0.3-0.07*y)
			_hook(p,p+Vector3(-0.69*s,0,0.52),p+Vector3(-s*(1.13+0.32*sin(i*3.84)),0.28,0.21),0.19,BLOOD,BONE)
		_skin.attach(jaw)

func _hunger(god: God) -> void:
	var coil: Array[Vector4] = []
	for i in 68:
		var t := i/67.0
		var ray := Vector3.RIGHT.rotated(Vector3.UP,t*TAU*1.83)
		var p := ray*6.02*(1.0-smoothstep(0.59,1.0,t))+Vector3.UP*(t*11.4-0.46)
		coil.append(_ring(p,2.91+0.26*sin(33*t)))
		if i%2 == 0:
			_hook(p+ray*2.25,p+ray*3.54+Vector3.UP,p+ray*2.92+Vector3.UP*3.22,0.78,HIDE,HORN)
	_skin.grow(coil,TAR,HIDE,1.15,21)
	_skin.attach(god)
	_skin.grow([Vector4(0,-1.6,0,2.8),Vector4(-0.6,1,-0.56,3.21),Vector4(-2.87,3.75,-1.67,2.83),Vector4(-3.37,6,-2.23,2.51),Vector4(-1.8,8.6,-2.84,3.1),Vector4(0.96,11,-2.56,4.11),Vector4(1.46,13.51,-0.7,4.59),Vector4(0,15.48,2.29,4.23)], HIDE,SCAR,1.04,26)
	for s: float in SIDES:
		for i in 12:
			var a := -0.77+i*0.174
			var p := Vector3(s*(4.8+6.6*cos(a)),13.3+10.2*sin(a),-2.41)
			var root := Vector3(0,12.3+4*sin(a),-1.9)
			var fin := p+Vector3(s*(1.8+sin(i*1.85+s)),0.82+i*0.26,-2.6)
			_skin.grow([_ring(root,2.12),_ring(root.lerp(p,0.45)+Vector3.BACK,1.82),_ring(p,0.91),_ring(p.lerp(fin,0.63),0.52),_ring(fin,0.02)], TAR,HORN,0.73,11)
			_hook(root+Vector3.BACK,root.lerp(p,0.61)+Vector3.BACK*2.25,p+Vector3.BACK*0.54,0.44,BLOOD,SCAR)
	_skin.attach(god.chest)
	_skin.grow([Vector4(0,0,-4.1,1.46),Vector4(0,0,-2.91,4.52),Vector4(0,0,-0.8,6.43),Vector4(0,0,1.83,6.08),Vector4(0,0,3.17,5.58),Vector4(0,0,3.28,4.98),Vector4(0,0,2.21,4.51),Vector4(0,0,1.35,4.34),Vector4(0,0,0.46,3.61),Vector4(0,0,-0.61,3.12),Vector4(0,0,-0.74,0.03)], HIDE,PIT,0.95,43)
	_eye(Vector3(0,0,0.46),3.12,Color("8cfff3"))
	_skin.grow([Vector4(0,1.29,1.6,0.01),Vector4(0,0.36,1.95,0.33),Vector4(0,-0.5,1.94,0.31),Vector4(0,-1.34,1.6,0.01)], PIT,PIT,0.52,10)
	for i in 43:
		var turn := Basis(Vector3.BACK,i*TAU/43)
		var reach := 1.34+0.44*sin(i*4.32)
		for row in 2:
			var r := 4.03+1.1*row
			var z := 0.86+1.96*row
			_hook(turn*Vector3(0,r,z),turn*Vector3(0.33,r-0.74,z+1.05),turn*Vector3(-0.31,r-reach,z+0.16),0.28,BLOOD,BONE)
		if i%3 == 0:
			_hook(turn*Vector3(0,5.13,0),turn*Vector3(1.1,8.61+sin(i),-0.5),turn*Vector3(2.31,8.48+sin(i),-4.9),0.94,HIDE,HORN)
	_skin.attach(god.head)
	for i in 7:
		var turn := Basis(Vector3.BACK,i*TAU/7)
		var jaw := _hinge(god.head,turn*Vector3(0,5.29,2.05),god.jaws)
		_skin.grow([Vector4(0,0,-1.8,1.08),Vector4(0,0.47,0,1.86),Vector4(0,0.64,1.57,1.51),Vector4(0.36,0.39,3,1.21),Vector4(0.51,-0.31,4.19,0.69),Vector4(0.46,-1.71,5.21,0.37),Vector4(0.12,-3.12,5.51,0.01)], HIDE,BONE,0.68,14)
		for s: float in SIDES:
			_hook(Vector3(s*0.95,0,1.28),Vector3(s*1.81,-0.54,3.71),Vector3(s*1.33,-2.54,4.41),0.52,SCAR,HORN)
		_skin.attach(jaw)

func offer(index: int, shot, hit: Callable) -> void:
	var god := _gods[index]
	if not god.visible:
		return
	var chest := god.chest
	match index:
		CARRIER:
			shot.offer(god.head.global_position,3.0,hit)
			shot.offer(chest.global_position,4.35,hit)
			shot.offer(chest.to_global(Vector3(0,2,-4)),3.9,hit)
			for i in god.limbs.size():
				var leg := god.limbs[i]
				var knee := god.knees[i]
				for j in 10:
					shot.offer(leg.to_global(god.toes[i].lerp(knee,j/9.0)),1.35,hit)
				shot.offer(leg.to_global(knee.lerp(chest.position,0.25)),1.75,hit)
				shot.offer(leg.to_global(knee.lerp(chest.position,0.46)),1.85,hit)
		WIDOW:
			shot.offer(god.head.global_position,3.3,hit)
			shot.offer(chest.to_global(Vector3(0,8,0)),4.8,hit)
			shot.offer(chest.to_global(Vector3(0,4,-0.7)),2.8,hit)
			shot.offer(chest.global_position,3.15,hit)
			for arm in god.limbs:
				var s := signf(arm.position.x)
				shot.offer(god.to_global(Vector3(4.8*s,1,1.58*s+0.6)),1.55,hit)
				shot.offer(god.to_global(Vector3(4.5*s,3.5,1.58*s)),1.42,hit)
				shot.offer(god.to_global(Vector3(3.85*s,6,1.58*s+0.8)),1.65,hit)
				shot.offer(god.to_global(Vector3(3.1*s,8.7,1.58*s)),1.9,hit)
				for j in 7:
					var offset := Vector3(s*minf(3.8,0.7+j),-2.7*j,clampf(j-3.1,-1.0,2.5))
					shot.offer(arm.to_global(offset),1.6,hit)
		HUNGER:
			shot.offer(god.head.global_position,6.7,hit)
			shot.offer(chest.to_global(Vector3(0,11,-2)),4.4,hit)
			shot.offer(chest.to_global(Vector3(-2.8,6,-2)),3.55,hit)
			shot.offer(chest.global_position,3.6,hit)
			for i in 12:
				var coil := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)*5.5
				shot.offer(god.to_global(coil+Vector3.UP*2.7),3.7,hit)
				shot.offer(god.to_global(coil*0.8+Vector3.UP*6.6),3.15,hit)

func pose(time: float, viewer: Vector3, called: int, reaction: float, slain: int, attacker: int, wind: float) -> void:
	for i in _gods.size():
		var god := _gods[i]
		var distance := god.position.distance_to(viewer)
		god.visible = not (slain & (1 << i)) and distance < 190.0
		if not god.visible:
			continue
		var cycle := time*(0.74-0.09*i)+i*2.7
		var breath := sin(cycle+0.29*sin(cycle*1.8))
		var lean := sin(cycle*0.53)
		var cry := reaction if i == called else 0.0
		var cast := wind if attacker == i else 0.0
		var near := 1.0-smoothstep(25.0,79.0,distance)+cry+cast
		var target := god.to_local(viewer)
		var turn := atan2(target.x,maxf(8.0,target.z))
		god.chest.rotation = Vector3(0.037*breath+0.29*cry+near*(0.04+0.07*i),0.19*turn,0.056*lean)
		god.chest.scale = Vector3(1.0+0.021*breath,1.0+0.026*breath,1.0+0.033*breath)
		var gaze := god.chest.to_local(viewer)-god.head.position
		var pitch := -atan2(gaze.y,Vector2(gaze.x,gaze.z).length())
		var yaw := atan2(gaze.x,maxf(8.0,gaze.z))
		god.head.rotation = Vector3(clampf(pitch,-0.31,0.89)+0.056*breath,clampf(yaw,-1.06,1.06),0.12*sin(cycle*0.67))
		god.chest.rotation.x -= cast*0.39
		god.head.rotation.x -= cast*0.52
		match i:
			CARRIER:
				for j in god.limbs.size():
					var step := maxf(0.0,sin(cycle+j*2.37)-0.58)
					var leg := god.limbs[j]
					leg.position = Vector3(0,step*2.86+cast*2.4 if j%4 == 0 else step*2.86,step*2.73*cos(cycle+j*2.37))
					leg.scale.y = 1.0-leg.position.y/god.chest.position.y
				for j in god.trophies.size():
					god.trophies[j].rotation = Vector3(0.18*sin(cycle*1.27+j),0.16*turn,0.21*sin(cycle*1.51+j*2))
			WIDOW:
				god.head.rotation.z += near*0.43
				for arm in god.limbs:
					var s := signf(arm.position.x)
					arm.rotation = Vector3(-0.18-0.14*sin(cycle+s),-0.08*s,s*(0.09*lean-0.19*near))
			HUNGER:
				for j in god.jaws.size():
					var unfurl := 0.23-0.55*near+0.16*sin(cycle+j*1.87)
					god.jaws[j].basis = Basis(Vector3.BACK,j*TAU/7)*Basis(Vector3.RIGHT,unfurl)
				continue
		for jaw in god.jaws:
			jaw.rotation.z = signf(jaw.position.x)*(0.11+near*0.23+0.09*sin(cycle*1.3))
