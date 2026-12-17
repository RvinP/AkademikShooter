extends "res://siege_gear.gd"

enum { HARPOON, SCATTER, PULSE, LANCE }
const Relic = preload("res://flood_relic.gd")
const CHARGE_TIME := 0.85
const WEAPONS := [
	{"slot": Props.STAKE, "name": "Gwóźdź Arki", "interval": 0.9, "trail": Props.HARPOON, "light": Color("ffd08f")},
	{"slot": Props.BELLOWS, "name": "Siedem Trąb", "interval": 1.35, "trail": Props.STAKE, "light": Color("ff9844")},
	{"slot": Props.COIL, "name": "Pieczęć Ciszy", "interval": 0.45, "trail": Props.COIL, "light": Relic.ICE},
	{"slot": Props.HARPOON, "name": "Sąd Ostateczny", "interval": 1.8, "trail": Props.HARPOON, "light": Relic.MINT}
]
const FAN := 3
const SPACING := 0.052
const MOUTH := Vector3(0,82,-494)

var charge := 0.0
var _compass: MeshInstance3D
var _darts: MultiMesh
var _pump: MeshInstance3D
var _needle: Node3D
var _seal: MeshInstance3D
var _crown: MeshInstance3D
var _jewels: MultiMesh
var _dawn: MeshInstance3D
var _radiance := OmniLight3D.new()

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
	var stake := _tools[Props.STAKE]
	_compass = _mount(stake.get_node("Ram"),Relic.new().compass(),Vector3(0,165,-223))
	var spike: MeshInstance3D = stake.get_node("Spike")
	var bellows: MeshInstance3D = _tools[Props.BELLOWS]
	_pump = bellows.get_node("Bladder")
	_needle = bellows.get_node("Needle")
	levels[Props.BELLOWS] = FAN*2+1
	_darts = _batch(bellows,spike.mesh,levels[Props.BELLOWS])
	var bells := _batch(bellows,Relic.new().trumpet(),_darts.instance_count)
	bells.visible_instance_count = bells.instance_count
	for i in range(-FAN,FAN+1):
		var arc := Basis(Vector3.BACK,-i*PI/6)
		var nozzle := Transform3D(Basis(Vector3.UP,-i*SPACING)*arc,MOUTH+arc.y*86)
		_fittings[Props.BELLOWS].set_instance_transform(i+FAN,nozzle)
		bells.set_instance_transform(i+FAN,nozzle)
		var dart := nozzle.scaled_local(Vector3(0.68,0.68,0.93))
		dart.origin -= dart.basis*Vector3(0,86,-568)
		_darts.set_instance_transform(i+FAN,dart)
	levels[Props.COIL] = 3
	_seal = _mount(_tools[Props.COIL],Relic.new().seal(),Vector3(-105,98,-212))
	var lance: MeshInstance3D = _tools[Props.HARPOON]
	var tanks := _batch(lance,_pump.mesh,2)
	for i in 2:
		var frame := Basis.from_scale(Vector3(0.72,0.72,1.05))
		tanks.set_instance_transform(i,Transform3D(frame,Vector3(110*i-55,78,-317)))
	tanks.visible_instance_count = 2
	_crown = _mount(lance,Relic.new().crown(),Vector3(-65,125,-160))
	_jewels = _batch(_crown,Relic.new().jewel(),7)
	for i in _jewels.instance_count:
		_jewels.set_instance_transform(i,Transform3D(Basis(Vector3.BACK,i*TAU/_jewels.instance_count),Vector3.ZERO))
	_dawn = _mount(_crown,Relic.new().dawn(),Vector3.ZERO)
	_dawn.hide()
	_radiance.light_color = Relic.MINT
	_radiance.light_cull_mask = LAYER
	_radiance.light_energy = 0
	_radiance.omni_range = 0.22
	_radiance.position.z = 105
	_crown.add_child(_radiance)

func _mount(socket: Node3D, mesh: Mesh, point: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.layers = LAYER
	part.material_override = _right.material_override
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position = point
	socket.add_child(part)
	return part

func _pressure(age: float) -> float:
	return smoothstep(0,0.08,age) - smoothstep(0.23,1.12,age)

func _recoil(age: float) -> float:
	return smoothstep(0,0.08,age) - smoothstep(0.09,0.58,age)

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
			var pressure := _pressure(age)
			offset += Vector3(43,-14,85)*pressure
			_rig.rotation.z += 0.13*pressure
		Props.HARPOON:
			var kick := _recoil(age)
			offset += Vector3(55+36*kick,-45-26*kick,83*kick)
			offset += Vector3(-16,12,28)*charge
			_rig.rotation.z -= 0.1*kick
	_rig.position += offset*_rig.scale.x

func hold(slot: int, phase: float, t: float, time: float) -> void:
	if slot != _shot_slot:
		_shot_slot = -1
	var age := time-_shot_at if slot == _shot_slot else 2.0
	if slot == Props.COIL:
		t = clampf(age/0.32,0,1)
	elif slot == Props.HARPOON:
		t = 1.0-0.15*_recoil(age)
	super(slot,phase,t,time)
	var tool := _tools[slot]
	match slot:
		Props.STAKE:
			_compass.rotation = Vector3(-0.2,-0.46,0.05+TAU*smoothstep(0.1,0.72,age))
		Props.BELLOWS:
			var pressure := _pressure(age)
			_pump.scale = Vector3(1+0.14*pressure,1+0.14*pressure,1-0.42*pressure)
			_needle.rotation.z -= 2.4*pressure
			_darts.visible_instance_count = roundi(_darts.instance_count*smoothstep(0.53,1.1,age))
			_flash(tool,MOUTH+Vector3(0,86,-79),age)
		Props.COIL:
			var stamp := smoothstep(0,0.05,age)-smoothstep(0.07,0.32,age)
			_seal.rotation = Vector3(-0.24,-0.59,0.37+PI*smoothstep(0,0.36,age))
			_seal.position.z = -212-58*stamp
			_seal.scale = Vector3.ONE*(1+0.16*stamp)
			_flash(tool,tool.get_node("Discharge").position,age)
		Props.HARPOON:
			_judgement(age,time)
			_flash(tool,Vector3(0,84,-378),age)

func _judgement(age: float, time: float) -> void:
	var lift := smoothstep(0,1,charge)
	var kick := _recoil(age)
	var ready_to_fire := charge >= 1
	_crown.position.y = 125+53*lift-22*kick
	_crown.rotation = Vector3(-0.16,-0.55,0.22+TAU*lift-PI*kick)
	_crown.scale = Vector3.ONE*(0.78+0.22*lift+0.19*kick)
	_jewels.visible_instance_count = floori(charge*_jewels.instance_count)
	_dawn.visible = ready_to_fire
	var pulse := 1.0+0.12*sin(time*11) if ready_to_fire else 0.0
	_dawn.scale = Vector3.ONE*(1+pulse*0.28)
	_radiance.light_energy = 0.013*lift+0.024*pulse+0.052*kick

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
	match kind:
		HARPOON:
			if center:
				_breath(trails,end)
		SCATTER:
			hit = _fan(trails,stage,eye,ray,distance,center,lethal)
		PULSE:
			if center:
				var radius := clampf(distance*0.038,0.32,2.4)
				_ring(trails,end,radius,Relic.ICE)
				_ring(trails,end,radius*0.72,Color(Relic.ICE,0.55))
		LANCE:
			_tow(trails,end,center)
	if not center:
		trails.miss(end,1)
	trails.finish()
	return hit

func _breath(trails: Node3D, end: Vector3) -> void:
	var start: Vector3 = trails.start
	var up: Vector3 = trails.frame.basis.y
	for i in 8:
		var t := (i+1)*0.012
		var point := start.lerp(end,t*t*4)
		_ring(trails,point+up*(0.02+i*0.013),0.008+0.012*absf(sin(i*2.7)),Color("a7f9ec"))

func _ring(trails: Node3D, point: Vector3, radius: float, tint: Color) -> void:
	var frame: Basis = trails.frame.basis
	var last := point+frame.x*radius
	for i in range(1,21):
		var radial := frame.x.rotated(frame.z,i*TAU/20)*radius
		trails._strip(last,point+radial,radial*0.045,tint)
		last = point+radial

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
		var start := _tools[Props.BELLOWS].to_global(nozzle*Vector3(0,0,-79))
		trails._strip(start,tip,up*0.009,Color("ffc773"))
		trails._strip(tip,tip-line*1.6,up*0.059,Color("ff953a"))
	return hit

func _tow(trails: Node3D, end: Vector3, hit: bool) -> void:
	var start: Vector3 = trails.start
	var frame: Basis = trails.frame.basis
	var tint: Color = WEAPONS[LANCE].light if hit else trails.STEEL
	var left := start
	var right := start
	for i in range(1,49):
		var t := i/48.0
		var offset := frame.x.rotated(frame.z,t*TAU*4)*sin(t*PI)*0.43
		var axis := start.lerp(end,t)
		trails._strip(left,axis-offset,frame.y*0.028,tint)
		trails._strip(right,axis+offset,frame.x*0.022,tint)
		left = axis-offset
		right = axis+offset
	if hit:
		for i in 12:
			var radial := frame.x.rotated(frame.z,i*TAU/12)
			trails._strip(end+radial*0.48,end+radial*2.35,radial.cross(frame.z)*0.093,tint)
