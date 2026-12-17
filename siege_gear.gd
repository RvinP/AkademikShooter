extends "res://night_gear.gd"

const Props = preload("res://night_props.gd")
const BLUED := Color("39434a")
const WALNUT := Color("8f5033")
const LEATHER := Color("402c28")
const CANVAS := Color("767557")
const EDGE := Color("deebf2")
const FLAME := Color("ffac4a")

var heavy := Node3D.new()
var marksman := Node3D.new()
var loading := 0.0
var _left := Node3D.new()
var _right := Node3D.new()
var _hand_start: int
var _magazines: Dictionary[Node3D, Node3D]
var _muzzles: Dictionary[Node3D, Vector3]
var _blast := OmniLight3D.new()
var _flash_until := 0.0

func _init() -> void:
	names = NAMES.duplicate()
	names[Props.SWORD] = "Miecz stalowy"
	names[Props.RIFLE] = "Automat"
	names.append("Miecz dwuręczny")
	names.append("Karabin wyborowy")
	tools.append(heavy)
	tools.append(marksman)

func _hands() -> void:
	_hand_start = _rig.get_child_count()
	super()

func _sleeve(wrist: Vector3, axis: Vector3, arm: Vector3) -> void:
	var hand := _left if wrist.x < 0 else _right
	_rig.add_child(hand)
	while _rig.get_child(_hand_start) != hand:
		_rig.get_child(_hand_start).reparent(hand,false)
	super(wrist,axis,arm)
	_hand_start = _rig.get_child_count()

func _weapons() -> void:
	_steel(sword,false)
	_steel(heavy,true)
	_rifle(spark,false)
	_rifle(marksman,true)
	for color in [EDGE,STEEL,BLUED,SILVER]:
		_materials[color].metallic = 0.62
		_materials[color].roughness = 0.29 if color == EDGE else 0.43
	_rig.add_child(halo)
	halo.hide()
	_part(halo,_ball,Vector3(0,0,-36),Vector3(64,64,126),PAPER)
	for i in 5:
		var ray := Vector3.RIGHT.rotated(Vector3.BACK,TAU*i/5)
		_span(_part(halo,_ball,Vector3.ZERO,Vector3.ONE,FLAME),Vector3.ZERO,ray*78+Vector3.FORWARD*57,16,12)
	_materials[FLAME].shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.add_child(_blast)
	_blast.light_color = Color("ffd08f")
	_blast.omni_range = 4.8
	_blast.light_energy = 1.65

func _steel(tool: Node3D, long: bool) -> void:
	var end := -126 if long else 8
	var guard := BLUED if long else BRASS
	var width := 79 if long else 52
	var length := 556 if long else 367
	var tip := 153 if long else 96
	_round(tool,Vector3((120+end)*0.5,0,0),33,120-end,LEATHER,true).rotation.z = PI/2
	for x in range(end,119,13):
		_round(tool,Vector3(x,0,0),35,4,WALNUT,true).rotation.z = 1.47
	_round(tool,Vector3(end,0,0),42,11,BRASS,true).rotation.z = PI/2
	_part(tool,_ball,Vector3(end-19,0,0),Vector3(44,55,50),guard)
	var span := 117 if long else 78
	for side in [-1,1]:
		_box(tool,Vector3(130,side*span*0.5,0),Vector3(21,span,29),guard,6).rotation.z = -side*0.15
		_part(tool,_ball,Vector3(138,side*span,0),Vector3(34,31,34),BRASS)
	_round(tool,Vector3(130,0,0),61,38,guard)
	_round(tool,Vector3(130,0,0),43,41,BRASS)
	_box(tool,Vector3(130,0,0),Vector3(20,20,45),LEATHER,2).rotation.z = PI/4
	for point in [false,true]:
		var bevel := CylinderMesh.new()
		bevel.radial_segments = 4
		bevel.rings = 0
		bevel.height = 1
		bevel.top_radius = 0.0 if point else 0.36
		bevel.bottom_radius = 0.36 if point else 0.5
		var size := tip if point else length
		var x := 135 + (length if point else 0) + size*0.5
		_part(tool,bevel,Vector3(x,0,0),Vector3(width,size,16),EDGE).rotation.z = -PI/2
	for side in [-1,1]:
		_box(tool,Vector3(138+length*0.46,0,side*6.2),Vector3(length*0.92,width*0.29,4),STEEL,1.8)
		_box(tool,Vector3(162+length*0.39,0,side*8.3),Vector3(length*0.78,5,1),BLUED)
		if long:
			_box(tool,Vector3(215,side*42,0),Vector3(17,35,17),guard,4).rotation.z = -side*0.62

func _rifle(gun: Node3D, scoped: bool) -> void:
	gun.position = Vector3.ZERO
	var stock := WALNUT if scoped else CANVAS
	var muzzle := -729 if scoped else -497
	_muzzles[gun] = Vector3(0,67,muzzle)
	_box(gun,Vector3(0,3,0),Vector3(33,95,43),LEATHER,8).rotation.x = -0.24
	_box(gun,Vector3(0,9,-31),Vector3(13,7,48),BLUED,3)
	_box(gun,Vector3(0,25,-54),Vector3(13,36,7),BLUED,3)
	_box(gun,Vector3(0,27,-30),Vector3(7,21,6),SILVER,2).rotation.x = 0.32
	_round(gun,Vector3(0,62,99),33,170,BLUED)
	_box(gun,Vector3(0,40,138),Vector3(48,73,137),stock,11)
	_box(gun,Vector3(0,75,136),Vector3(42,19,128),RUBBER,7)
	_box(gun,Vector3(0,31,208),Vector3(50,108,18),INK,7)
	_box(gun,Vector3(0,57,-65),Vector3(46,57,195),BLUED,8)
	_box(gun,Vector3(0,37,-104),Vector3(44,40,74),stock,6)
	_round(gun,Vector3(0,75,-61),38,196,INK)
	_box(gun,Vector3(0,93,-75),Vector3(29,9,180),BLUED,3)
	for i in 13:
		_box(gun,Vector3(0,99,-i*13),Vector3(31,6,8),RUBBER)
	for side in [-1,1]:
		_box(gun,Vector3(side*23,68,-73),Vector3(3,14,72),INK)
		_box(gun,Vector3(side*25,68,-75),Vector3(2,9,43),STEEL)
		for z in [8,-29,-125]:
			_round(gun,Vector3(side*23,53,z),8,3,STEEL,true).rotation.z = PI/2
	var mag := Node3D.new()
	_magazines[gun] = mag
	gun.add_child(mag)
	mag.position = Vector3(0,28,-104)
	mag.rotation.x = 0.09 if scoped else 0.24
	var depth := 62 if scoped else 133
	_box(mag,Vector3.DOWN*depth*0.5,Vector3(34,depth,62),RUBBER,5)
	_box(mag,Vector3.DOWN*depth,Vector3(39,12,65),INK,3)
	for z in [-17,0,17]:
		_box(mag,Vector3(0,-depth*0.49,z),Vector3(36,depth*0.78,6),BLUED,2)
	var barrel := -muzzle-155
	_round(gun,Vector3(0,67,-155-barrel*0.5),20,barrel,BLUED)
	_round(gun,Vector3(0,67,muzzle+26),32,52,INK)
	for i in 3:
		_round(gun,Vector3(0,67,muzzle+6+i*11),34,4,STEEL)
	_box(gun,Vector3(0,58,-263),Vector3(45,53,208),stock,11)
	for i in 8:
		_box(gun,Vector3(0,69,-187-i*22),Vector3(46,10,14),INK,3)
	if scoped:
		_scope(gun)
	else:
		for z in [-344,-15]:
			_box(gun,Vector3(0,101,z),Vector3(27,18,17),BLUED,4)
			for side in [-1,1]:
				_box(gun,Vector3(side*12,113,z),Vector3(6,23,11),INK,2)
		_box(gun,Vector3(0,112,-344),Vector3(4,17,5),PAPER)

func _scope(gun: Node3D) -> void:
	for z in [-119,-28]:
		_box(gun,Vector3(0,114,z),Vector3(24,36,18),INK,4)
		_round(gun,Vector3(0,133,z),43,18,BLUED)
	_round(gun,Vector3(0,133,-62),35,253,INK)
	_round(gun,Vector3(0,133,-193),61,65,BLUED)
	_round(gun,Vector3(0,133,45),54,61,RUBBER)
	for z in [21,29,37,69]:
		_round(gun,Vector3(0,133,z),57,4,BLUED)
	_round(gun,Vector3(0,133,76),51,4,INK)
	_round(gun,Vector3(0,133,79),41,3,Color("274459"))
	_round(gun,Vector3(-8,144,81),7,1,STEEL)
	_round(gun,Vector3(0,157,-73),32,23,BLUED,true)
	_round(gun,Vector3(0,162,-73),33,3,BRASS,true)
	_round(gun,Vector3(33,69,-8),10,46,STEEL,true).rotation.z = PI/2
	_part(gun,_ball,Vector3(56,69,-8),Vector3.ONE*23,LEATHER)

func pickup(slot: int) -> Node3D:
	var model := super(slot)
	if slot == Props.SWORD or slot == Props.HEAVY:
		model.scale = Vector3.ONE * (0.00155 if slot == Props.SWORD else 0.00132)
		model.rotation.z = 0.76
		model.position = Vector3(-0.33,-0.31,0)
	elif slot == Props.RIFLE or slot == Props.MARKSMAN:
		model.scale = Vector3.ONE * 0.00148
		model.rotation = Vector3(0,-1.34,0.2)
		model.position = Vector3(-0.35 if slot == Props.MARKSMAN else -0.2,-0.08,0)
	return model

func shoot(slot: int, phase: float, time: float) -> Vector3:
	_flash_until = time + 0.048
	hold(slot,phase,0,time)
	return halo.global_position

func hold(slot: int, phase: float, swing: float, time: float) -> void:
	var active := tools[slot]
	var gun := active == spark or active == marksman
	halo.visible = gun and time < _flash_until
	_left.transform = Transform3D.IDENTITY
	_right.transform = Transform3D.IDENTITY
	if not gun and active != sword and active != heavy:
		super(slot,phase,swing,time)
		return
	_select(active)
	if gun:
		pose(0,phase,swing*0.28,loading)
		var dip := sin(loading*PI)
		var pull := smoothstep(0.0,0.44,loading) - smoothstep(0.58,0.89,loading)
		var kick := swing*(0.036 if active == marksman else 0.018)
		_rig.position += Vector3(-0.014,-0.046 if active == marksman else -0.03,-0.029+kick)
		_rig.rotation += Vector3(0.095,0.108,-0.32*dip)
		_magazines[active].position.y = 28-139*pull
		var support := Vector3(0,53,-245).lerp(Vector3(0,-9-139*pull,-104),minf(dip*2.7,1))
		_left.basis = Basis(Vector3.UP,-PI/2)
		_left.position = support - _left.basis*Vector3(-65,-9,-11)
		_right.basis = Basis(Vector3.RIGHT,-0.24)*Basis(Vector3.BACK,PI/2)
		_right.position = -_right.basis*Vector3(65,-9,-11)
		halo.position = _muzzles[active]
	else:
		pose(0,phase,0,0)
		var long := active == heavy
		_rig.position += Vector3(-0.085*swing,-0.018,-0.031-0.045*swing)
		_rig.rotation += Vector3(-0.81-0.6*swing,(0.43 if long else 0.59)+1.4*swing,1.14+0.54*swing)
		if not long:
			_left.position = _rig.transform.affine_inverse() * Vector3(-0.09,-0.24,-0.09)
	_arms(_left.transform,_right.transform)
