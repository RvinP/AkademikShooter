extends "res://gear.gd"

const NAMES := ["Łom", "Miecz widmowy", "Gwiazdy", "Karabin iskrowy", "Pryzmat", "Dzwon", "Kometa"]
enum { PRISM = 4, BELL, COMET }
const VIOLET := Color("cb9aff")
const GOLD := Color("ffdf67")
const EMBER := Color("ff603b")
var names := NAMES
var bar := Node3D.new()
var sword := Node3D.new()
var stars := Node3D.new()
var spark := Node3D.new()
var prism := Node3D.new()
var bell := Node3D.new()
var comet := Node3D.new()
var tools: Array[Node3D] = [bar, sword, stars, spark, prism, bell, comet]
var shards := Node3D.new()
var chime := Node3D.new()
var fire := Node3D.new()
var wheel := Node3D.new()
var halo := Node3D.new()
var sleeves: Dictionary[Vector3, MeshInstance3D] = {}

func _sleeve(wrist: Vector3, axis: Vector3, _arm: Vector3) -> void:
	sleeves[wrist - axis * 18] = _part(_rig, _ball, Vector3.ZERO, Vector3.ONE, SLEEVE)

func _devices() -> void:
	for tool in tools:
		_rig.add_child(tool)
		tool.position = Vector3(0,-6,-13)
	for tool in [stars,prism,bell,comet]:
		_handle(tool)
	_crowbar()
	_weapons()
	stars.add_child(wheel)
	wheel.position = Vector3(0,87,-23)
	_round(wheel, Vector3.ZERO, 57, 14, BRASS)
	_round(wheel, Vector3.ZERO, 36, 16, TEAL)
	_round(wheel, Vector3.ZERO, 21, 17, MINT)
	var point := CylinderMesh.new()
	point.radial_segments = 4
	point.top_radius = 0
	point.bottom_radius = 0.5
	point.height = 1
	for i in 5:
		var angle := TAU*i/5
		var ray := Vector3.UP.rotated(Vector3.BACK, angle)
		_part(wheel, point, ray*47, Vector3(41,63,10), SILVER).rotation.z = angle+0.36
		_part(wheel, point, ray*44, Vector3(10,48,13), MINT).rotation.z = angle+0.36
	_prism(point)
	_bell()
	_comet(point)
	for tint in [VIOLET, GOLD, EMBER]:
		_materials[tint].shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func _handle(tool: Node3D) -> void:
	_box(tool, Vector3.ZERO, Vector3(153,28,30), TEAL, 6)
	for side in [-1,1]:
		_box(tool, Vector3(side*49,0,0), Vector3(9,33,33), BRASS, 3)

func _weapons() -> void:
	_handle(sword)
	_handle(spark)
	_blade()
	spark.add_child(halo)
	halo.position = Vector3(0,58,-59)
	_part(halo, _ball, Vector3.ZERO, Vector3(41,41,95), PAPER)
	for i in 3:
		var hoop := TorusMesh.new()
		hoop.inner_radius = 29 + i*9
		hoop.outer_radius = hoop.inner_radius + 5
		var ring := _part(halo, hoop, Vector3(0,0,28-i*42), Vector3.ONE, MINT if i == 1 else BRASS)
		ring.rotation = Vector3(PI*0.4,0,i*TAU/3)
	for side in [-1,1]:
		_box(spark, Vector3(side*65,32,-32), Vector3(19,72,29), BRASS, 7).rotation.x = -0.75
		_box(spark, Vector3(side*65,56,-90), Vector3(14,14,92), MINT, 5)

func _prism(point: CylinderMesh) -> void:
	prism.add_child(shards)
	shards.position.y = 85
	for i in range(-1,2):
		var angle := -i*0.52
		var axis := Vector3.UP.rotated(Vector3.BACK, angle)
		var center := Vector3(i*53,18-abs(i)*24,0)
		var height := 55.0 if i == 0 else 41.0
		var size := Vector3(45,height,39)
		_part(shards, point, center+axis*height*0.5, size, VIOLET).rotation.z = angle
		_part(shards, point, center-axis*height*0.5, size, TEAL).rotation.z = angle+PI
		_box(shards, center, Vector3(33,7,33), MINT).rotation = Vector3(0,PI/4,angle)

func _bell() -> void:
	bell.add_child(chime)
	chime.position.y = 145
	var skirt := CylinderMesh.new()
	skirt.top_radius = 0.26
	skirt.height = 1
	_part(chime, _ball, Vector3(0,-29,0), Vector3(65,61,65), BRASS)
	_part(chime, skirt, Vector3(0,-58,0), Vector3(116,65,116), BRASS)
	_round(chime, Vector3(0,-36,0), 74, 6, GOLD, true)
	_round(chime, Vector3(0,-88,0), 125, 13, TEAL, true)
	_round(chime, Vector3(0,-94,0), 131, 7, GOLD, true)
	_part(chime, _ball, Vector3(0,-102,0), Vector3.ONE*31, PAPER)

func _comet(point: CylinderMesh) -> void:
	comet.add_child(fire)
	fire.position = Vector3(-17,68,0)
	fire.rotation.z = -0.62
	for i in range(-1,2):
		var length := 125.0 if i == 0 else 87.0
		_part(fire, point, Vector3(i*29,length*0.5,-5), Vector3(50,length,42), GOLD if i == 0 else EMBER).rotation.z = -i*0.14
	_part(fire, _ball, Vector3.ZERO, Vector3.ONE*91, EMBER)
	_part(fire, _ball, Vector3(0,0,20), Vector3.ONE*69, GOLD)
	_part(fire, _ball, Vector3(0,0,43), Vector3.ONE*38, PAPER)

func _crowbar() -> void:
	var enamel := Color("fb5632")
	_round(bar, Vector3(20,0,0), 28, 330, enamel, true).rotation.z = PI/2
	for x in [-129, -111, 121, 139]:
		_round(bar, Vector3(x,0,0), 30, 8, PAPER, true).rotation.z = PI/2
	_box(bar, Vector3(-162,0,0), Vector3(39,26,16), SILVER, 4)
	var start := Vector3(185,0,0)
	for i in range(1,7):
		var end := Vector3(185,40,0) + Vector3.DOWN.rotated(Vector3.BACK, i*PI/6)*40
		var link := _round(bar, (start+end)*0.5, 28, 29, enamel if i < 4 else SILVER, true)
		link.quaternion = Quaternion(Vector3.UP, (end-start).normalized())
		start = end
	_box(bar, start + Vector3(-16,0,0), Vector3(38,23,17), SILVER, 5)

func _blade() -> void:
	_box(sword, Vector3(-89,0,0), Vector3(30,30,30), MINT, 5).rotation.z = PI/4
	_box(sword, Vector3(87,0,0), Vector3(17,142,24), BRASS, 7)
	_box(sword, Vector3(177,0,0), Vector3(170,46,16), MINT, 5)
	_box(sword, Vector3(262,0,0), Vector3(33,33,15), MINT).rotation.z = PI/4
	_box(sword, Vector3(175,0,0), Vector3(163,9,18), PAPER)
	_round(sword, Vector3(87,0,0), 43, 31, BRASS)
	_round(sword, Vector3(87,0,0), 28, 34, MINT)

func pickup(slot: int) -> Node3D:
	var model := tools[slot].duplicate() as Node3D
	model.visible = true
	model.position = Vector3.ZERO
	model.scale = Vector3.ONE * (0.0024 if slot < 2 else 0.0038)
	if slot < 2:
		model.rotation.z = 0.9
	return model

func _select(active: Node3D) -> void:
	for tool in tools:
		tool.visible = tool == active

func hold(slot: int, phase: float, swing: float, time: float) -> void:
	pose(0, phase, swing, 0)
	var active := tools[slot]
	_select(active)
	if active == bar or active == sword:
		_rig.rotation.z += 0.74 + swing*1.02
		_rig.rotation.y += swing*0.66
		_rig.position += Vector3(-0.049,0.013,-0.035)*swing
	elif active == stars:
		wheel.rotation.z = time*2.7 + swing
		_rig.position += Vector3(-0.03,0.01,-0.062)*swing
	elif active == spark:
		halo.rotation.z = time*4.2 + swing
		halo.scale = Vector3.ONE * (1.0 + swing*0.32)
	elif active == prism:
		shards.position.y = 85 + sin(time*3)*6
		shards.scale.x = 1 + swing*0.63
		_rig.position += Vector3(-0.035,0.008,-0.032)*swing
	elif active == bell:
		_rig.rotation.z += 0.22 + swing*0.48
		chime.rotation.z = sin(time*2.7)*0.07 - swing*1.1
	else:
		fire.scale = Vector3.ONE * (1 + sin(time*8)*0.05 + swing*0.32)
		fire.position.z = -swing*125
		_rig.rotation.x -= swing*0.36
		_rig.position += Vector3(0,0.012,0.023)*swing
	_arms()

func _arms(left := Transform3D.IDENTITY, right := Transform3D.IDENTITY) -> void:
	var local: Transform3D = _rig.transform.affine_inverse()
	for cuff in sleeves:
		var elbow := Vector3(0.075 + signf(cuff.x)*0.102, -0.16, -0.055)
		var grip := left if cuff.x < 0 else right
		_span(sleeves[cuff], grip * cuff, local * elbow, 76, 72)
