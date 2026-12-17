extends "res://night_gear.gd"

const Props = preload("res://night_props.gd")
const ARMS = preload("res://siege_arms.glb")
const LEFT_GRIP := Vector3(-65,-9,-11)
const RIGHT_GRIP := Vector3(65,-9,-11)

var heavy := Node3D.new()
var marksman := Node3D.new()
var loading := 0.0
var _kit: Node
var _finish := ShaderMaterial.new()
var _left: MeshInstance3D
var _right: MeshInstance3D
var _magazines: Dictionary[Node3D, MeshInstance3D]
var _blast := OmniLight3D.new()
var _shot_at := -1.0
var _fired: Node3D
var _last_time := -1.0
var _aim := Vector3.ZERO
var _lag := Vector2.ZERO
var _cutting := false
var _cut_at := -1.0

func _init() -> void:
	names = NAMES.duplicate()
	names[Props.SWORD] = "Miecz stalowy"
	names[Props.RIFLE] = "Automat"
	names.append("Miecz dwuręczny")
	names.append("Karabin wyborowy")
	tools.append(heavy)
	tools.append(marksman)

func _mount(parent: Node3D, part: NodePath, at := Vector3.ZERO) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = _kit.get_node(part).mesh
	item.material_override = _finish
	item.layers = LAYER
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.position = at
	parent.add_child(item)
	return item

func _devices() -> void:
	_kit = ARMS.instantiate()
	_finish.shader = preload("res://siege_finish.gdshader")
	_finish.set_shader_parameter("patina",preload("res://siege_patina.png"))
	for tool in tools:
		_rig.add_child(tool)
		tool.position = Vector3(0,-6,-13)
	_mount(bar,"PryBar")
	_mount(sword,"Sabre")
	_mount(heavy,"Claymore")
	for tool in [stars,prism,bell,comet]:
		_mount(tool,"Handle")
	_mount(stars,"Axle")
	stars.add_child(wheel)
	wheel.position = Vector3(0,87,-23)
	_mount(wheel,"Wheel")
	prism.add_child(shards)
	shards.position.y = 85
	_mount(shards,"Prism")
	bell.add_child(chime)
	chime.position.y = 145
	_mount(chime,"Chime")
	_mount(comet,"Cradle")
	comet.add_child(fire)
	fire.position = Vector3(-17,68,0)
	fire.rotation.z = -0.62
	_mount(fire,"Meteor")
	for gun in [spark,marksman]:
		gun.position = Vector3.ZERO
		_mount(gun,"Carbine" if gun == spark else "Marksman")
		_magazines[gun] = _mount(gun,"CarbineMag" if gun == spark else "MarksmanMag",Vector3(0,28,-104))
		_magazines[gun].rotation.x = 0.24 if gun == spark else 0.09
	_rig.add_child(halo)
	halo.hide()
	_mount(halo,"Flash")
	halo.add_child(_blast)
	_blast.light_color = Color("ffd08f")
	_blast.omni_range = 4.8
	_blast.light_energy = 1.65

func _hands() -> void:
	_left = _mount(_rig,"Left")
	_right = _mount(_rig,"Right")
	for side in [-1,1]:
		sleeves[Vector3(side*68,-68,29)] = _mount(_rig,"Sleeve")
	_kit.free()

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
	_shot_at = time
	_fired = tools[slot]
	halo.rotation.z += 2.4
	hold(slot,phase,0,time)
	return halo.global_position

func _carry(phase: float, time: float) -> void:
	var delta := time - _last_time
	if delta <= 0.0:
		return
	_last_time = time
	var camera := get_parent_node_3d()
	var frame := camera.global_basis if camera else Basis.IDENTITY
	var turn := frame.transposed() * _aim
	_aim = -frame.z
	_lag = (_lag * exp(-delta*14.0) + Vector2(turn.x,turn.y)*0.46).limit_length(0.065)
	var breath := sin(time*1.83)
	rotation = Vector3(_lag.y + breath*0.004,-_lag.x,-_lag.x*0.65 + sin(phase-0.64)*0.009)
	position = Vector3(_lag.x*0.05,_lag.y*0.05 + breath*0.0014,cos(phase*2.0)*0.0012)

func hold(slot: int, phase: float, swing: float, time: float) -> void:
	_carry(phase,time)
	var active := tools[slot]
	if not active.visible:
		_switch = 0.78
		_cut_at = -1.0
		_cutting = false
	var gun := active == spark or active == marksman
	halo.visible = active == _fired and time - _shot_at < 0.048
	_left.transform = Transform3D.IDENTITY
	_right.transform = Transform3D.IDENTITY
	if not gun and active != bar and active != sword and active != heavy:
		super(slot,phase,swing,time)
		if active == prism:
			shards.scale.x = 1.0
			shards.rotation.y = 0.52*swing
		elif active == comet:
			fire.scale = Vector3.ONE
			fire.rotation.y = time*0.69 + swing
		return
	_select(active)
	if gun:
		_aim_rifle(active,phase,time)
	else:
		_cut(active,phase,swing,time)
	_arms(_left.transform,_right.transform)

func _aim_rifle(active: Node3D, phase: float, time: float) -> void:
	var scoped := active == marksman
	var age := time - _shot_at if active == _fired else 1.0
	var t := age / (0.32 if scoped else 0.16)
	var kick := smoothstep(0.0,0.13,t) * (1.0 - smoothstep(0.14,0.7,t))
	var lift := kick - 0.14 * (smoothstep(0.49,0.72,t) - smoothstep(0.72,1.0,t))
	pose(0,phase,0,loading)
	var dip := sin(loading*PI)
	_rig.position += Vector3(-0.014,-0.046 if scoped else -0.03,-0.029 + kick*(0.024 if scoped else 0.013))
	_rig.rotation += Vector3(0.095 + lift*(0.082 if scoped else 0.038),0.108 + lift*0.013,-0.32*dip - kick*0.023)
	halo.position = Vector3(0,67,-729 if scoped else -497)
	if halo.visible:
		halo.scale = Vector3.ONE * (1.0 - smoothstep(0.012,0.054,age)*0.72)
	var reach := smoothstep(0.0,0.18,loading) - smoothstep(0.79,0.99,loading)
	var pull := smoothstep(0.19,0.43,loading) - smoothstep(0.57,0.76,loading)
	var mag := _magazines[active]
	mag.position = Vector3(-34*pull*pull,28-153*pull,-104-24*pull)
	mag.rotation = Vector3((0.09 if scoped else 0.24) + 0.21*pull,0,-0.2*pull)
	var support := Vector3(0,46,-245).lerp(mag.transform * Vector3.DOWN * (33 if scoped else 62),reach)
	support += Vector3(-34,-43,0) * sin(reach*PI)
	_left.basis = Basis(Vector3.UP,-PI/2) * Basis(Vector3.BACK,reach*PI/2 - pull*0.2)
	_left.position = support - _left.basis*LEFT_GRIP
	_right.basis = Basis(Vector3.RIGHT,-0.24)*Basis(Vector3.BACK,PI/2)
	_right.position = -(_right.basis*RIGHT_GRIP)

func _cut(active: Node3D, phase: float, swing: float, time: float) -> void:
	if swing > 0.0 and not _cutting:
		_cut_at = time
	_cutting = swing > 0.0
	var long := active == heavy
	var t := (time - _cut_at) / (0.48 if long else 0.28)
	var arc := smoothstep(0.0,0.34,t) - smoothstep(0.4,1.0,t)
	var follow := smoothstep(0.16,0.43,t) - smoothstep(0.5,0.97,t)
	pose(0,phase,0,0)
	if active == bar:
		_rig.position += Vector3(-0.013-0.066*arc,0.011*arc,-0.013-0.045*arc)
		_rig.rotation += Vector3(-0.18-0.48*follow,0.16+0.74*arc,0.76+1.07*arc)
	else:
		_rig.position += Vector3(-0.085*arc,-0.018-0.019*follow,-0.031-0.045*arc)
		_rig.rotation += Vector3(-0.81-0.6*follow,(0.43 if long else 0.59)+1.4*arc,1.14+0.54*follow)
		if not long:
			_left.position = _rig.transform.affine_inverse() * Vector3(-0.09,-0.24,-0.09)
