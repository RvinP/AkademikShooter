extends "res://siege_gear.gd"

enum { HARPOON, SCATTER, PULSE, LANCE }
const WEAPONS := [
	{"slot": Props.STAKE, "name": "Harpun", "interval": 0.9, "trail": Props.HARPOON, "light": Color("ffd08f")},
	{"slot": Props.BELLOWS, "name": "Rozrzutnik grotów", "interval": 1.35, "trail": Props.STAKE, "light": Color("ff9844")},
	{"slot": Props.COIL, "name": "Miotacz impulsów", "interval": 0.45, "trail": Props.COIL, "light": Color("72dfff")},
	{"slot": Props.HARPOON, "name": "Ciężka lanca", "interval": 1.8, "trail": Props.HARPOON, "light": Color("78ffda")}
]
const FAN := 3
const SPACING := 0.052
const MOUTH := Vector3(0,82,-494)

var _darts: MultiMesh
var _pump: MeshInstance3D
var _needle: Node3D

func kind_slot(kind: int) -> int:
	return WEAPONS[kind].slot

func kind_name(kind: int) -> String:
	return WEAPONS[kind].name

func interval(kind: int) -> float:
	return WEAPONS[kind].interval

func _ready() -> void:
	super()
	for weapon in WEAPONS:
		names[weapon.slot] = weapon.name
	var spike: MeshInstance3D = _tools[Props.STAKE].get_node("Spike")
	var barb: Node3D = _stock.get_child(Props.HARPOON).get_node("Barb").duplicate()
	spike.add_child(barb)
	barb.scale = Vector3(0.69,0.63,0.8)
	barb.position = Vector3(0,33,-360)
	var bellows: MeshInstance3D = _tools[Props.BELLOWS]
	_pump = bellows.get_node("Bladder")
	_needle = bellows.get_node("Needle")
	levels[Props.BELLOWS] = FAN*2+1
	_darts = _batch(bellows,spike.mesh,levels[Props.BELLOWS])
	for i in range(-FAN,FAN+1):
		var arc := Basis(Vector3.BACK,-i*PI/6)
		var nozzle := Transform3D(Basis(Vector3.UP,-i*SPACING)*arc,MOUTH+arc.y*86)
		_fittings[Props.BELLOWS].set_instance_transform(i+FAN,nozzle)
		var dart := nozzle.scaled_local(Vector3(0.68,0.68,0.93))
		dart.origin -= dart.basis*Vector3(0,86,-568)
		_darts.set_instance_transform(i+FAN,dart)
	levels[Props.COIL] = 5
	levels[Props.HARPOON] = 6
	var tanks := _batch(_tools[Props.HARPOON],_pump.mesh,2)
	for i in 2:
		var frame := Basis.from_scale(Vector3(0.72,0.72,1.05))
		tanks.set_instance_transform(i,Transform3D(frame,Vector3(110*i-55,78,-317)))
	tanks.visible_instance_count = 2

func _carry(phase: float, time: float) -> void:
	if time <= _last_time:
		return
	super(phase,time)
	var offset := Vector3(79,-53,0)
	var age := time-_shot_at if _slot == _shot_slot else 2.0
	match _slot:
		Props.STAKE:
			offset += Vector3(70,-50,0)*sin(loading*PI)
		Props.BELLOWS:
			var pressure := smoothstep(0,0.08,age) - smoothstep(0.23,1.12,age)
			offset += Vector3(16,12,53)*pressure
		Props.HARPOON:
			var kick := smoothstep(0,0.08,age) - smoothstep(0.09,0.58,age)
			offset += Vector3(55+21*kick,-45+20*kick,76*kick)
	_rig.position += offset*_rig.scale.x

func hold(slot: int, phase: float, t: float, time: float) -> void:
	if slot != _shot_slot:
		_shot_slot = -1
	var age := time-_shot_at if slot == _shot_slot else 2.0
	if slot == Props.COIL:
		t = clampf(age/0.32,0,1)
	elif slot == Props.HARPOON:
		t = 0.45*smoothstep(0,0.09,age) + 0.55*smoothstep(0.15,1.56,age)
	super(slot,phase,t,time)
	var tool := _tools[slot]
	match slot:
		Props.BELLOWS:
			var pressure := smoothstep(0,0.08,age) - smoothstep(0.23,1.12,age)
			_pump.scale = Vector3(1+0.14*pressure,1+0.14*pressure,1-0.42*pressure)
			_needle.rotation.z -= 2.4*pressure
			_darts.visible_instance_count = roundi(_darts.instance_count*smoothstep(0.53,1.1,age))
			_flash(tool,MOUTH+Vector3.UP*86,age)
		Props.COIL:
			_flash(tool,tool.get_node("Discharge").position,age)
		Props.HARPOON:
			_flash(tool,Vector3(0,84,-378),age)

func fire_at(kind: int, stage: Node3D, camera: Camera3D, trails: Node3D, phase: float, time: float, lethal := false) -> bool:
	var eye := camera.global_position
	var ray := -camera.global_basis.z
	var distance := eye.distance_to(stage.aim)
	trails.begin(WEAPONS[kind].trail,camera,0)
	halo.get_child(0).light_color = WEAPONS[kind].light
	trails.start = shoot(kind_slot(kind),phase,time)
	var center: bool = stage.shoot(eye,ray,lethal)
	var hit := center
	var end := eye+ray*(distance if center else 180.0)
	if center:
		trails.impact(-1,"boss",end,ray,false)
	if kind == SCATTER:
		hit = _fan(trails,stage,eye,ray,distance,center,lethal)
	elif kind == LANCE:
		_tow(trails,end,center)
	if not center:
		trails.miss(end,1)
	trails.finish()
	return hit

func _fan(trails: Node3D, stage: Node3D, eye: Vector3, ray: Vector3, distance: float, hit: bool, lethal: bool) -> bool:
	var up: Vector3 = trails.frame.basis.y
	for i in range(-FAN,FAN+1):
		if i == 0:
			continue
		var line := ray.rotated(up,-i*SPACING)
		var struck: bool = not hit and stage.shoot(eye,line,lethal)
		var tip := eye+line*(distance if struck else 180.0)
		if struck:
			hit = true
			trails.impact(-1,"boss",tip,line,false)
		var nozzle := _fittings[Props.BELLOWS].get_instance_transform(i+FAN)
		var start := _tools[Props.BELLOWS].to_global(nozzle.origin)
		trails._strip(start,tip,up*0.009,Color("ffc773"))
		trails._strip(tip,tip-line*1.6,up*0.059,Color("ff953a"))
	return hit

func _tow(trails: Node3D, end: Vector3, hit: bool) -> void:
	var start: Vector3 = trails.start
	var frame: Basis = trails.frame.basis
	var tint: Color = WEAPONS[LANCE].light if hit else trails.STEEL
	var last := start
	for i in range(1,49):
		var t := i/48.0
		var radial := frame.x.rotated(frame.z,t*TAU*4)
		var point := start.lerp(end,t)+radial*sin(t*PI)*0.43
		trails._strip(last,point,frame.y*0.028,tint)
		last = point
	if hit:
		for i in 12:
			var radial := frame.x.rotated(frame.z,i*TAU/12)
			trails._strip(end+radial*0.48,end+radial*2.35,radial.cross(frame.z)*0.093,tint)
