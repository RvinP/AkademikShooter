extends "res://gear.gd"

enum { RAIL, MORTAR, ARC }
const CORES := [Color("48fff0"),Color("ff7a21"),Color("a08aff")]
const MUZZLES := [Vector3(0,51,-640),Vector3(0,72,-413),Vector3(0,51,-492)]
const OXIDE := Color("933f29")
const COPPER := Color("c07a48")
const BLUE := Color("475965")
const GLOVES := {SKIN: Color("503e33"), NAIL: Color("2e2422"), CUFF: Color("565445"), SLEEVE: Color("373c34")}

var _finish := ShaderMaterial.new()
var _hand_start: int
var _barrels: Array[Node3D] = [_camera,_projector,_nova]

func _devices() -> void:
	_finish.shader = preload("res://titan_steel.gdshader")
	_rail()
	_mortar()
	_repeater()
	for node in [_camera,_flash,_projector,_slide,_nova,_orbit]:
		_bake(node)

func _hands() -> void:
	_box(_rig,Vector3(0,6,-91),Vector3(64,43,246),INK,9)
	for side in [-1,1]:
		var z := -164 if side < 0 else -12
		_round(_rig,Vector3(side*63,0,z),25,98,RUBBER,true).rotation.z = PI/2
		for ring in [46,107]:
			_round(_rig,Vector3(side*ring,0,z),32,7,BLUE,true).rotation.z = PI/2
		_box(_rig,Vector3(side*35,12,z),Vector3(17,45,38),BLUE,5)
	_hand_start = _rig.get_child_count()
	super()
	_bake(_rig)

func _sleeve(wrist: Vector3, axis: Vector3, _arm: Vector3) -> void:
	var side := signf(wrist.x)
	var shift := Vector3(side*12,6,-152 if side < 0 else 0)
	for i in range(_hand_start,_rig.get_child_count()):
		_rig.get_child(i).position += shift
	var elbow := Vector3(side*213,-159,127)
	_finger(wrist+shift-axis*22,elbow,78,82,SLEEVE)
	_finger(wrist+shift-axis*21,wrist+shift-axis*31,65,58,CUFF)
	for y in [-22,-8,6]:
		_part(_rig,_ball,shift+Vector3(side*84,y,7),Vector3(22,12,10),NAIL)
	_hand_start = _rig.get_child_count()

func _screw(parent: Node3D, at: Vector3) -> void:
	_round(parent,at,8,2,STEEL)
	_box(parent,at+Vector3.BACK,Vector3(5,1.6,1),INK).rotation.z = at.x*0.1

func _rail() -> void:
	var gun: Node3D = _camera
	_box(gun,Vector3(0,44,-81),Vector3(101,68,227),BLUE,12)
	_box(gun,Vector3(0,50,32),Vector3(89,53,10),INK,4)
	for x in [-36,36]:
		for y in [34,66]:
			_screw(gun,Vector3(x,y,38))
	_text(gun,Vector3(0,58,38),"IGLICA",10,SILVER)
	for x in range(-20,21,8):
		_box(gun,Vector3(x,40,38),Vector3(5,7,2),CORES[RAIL])
	_round(gun,Vector3(0,51,-395),18,482,CORES[RAIL])
	for side in [-1,1]:
		_box(_flash,Vector3(side*29,51,-402),Vector3(29,55,476),BLUE,7)
		_box(_flash,Vector3(side*15,51,-402),Vector3(6,43,476),COPPER,2)
		_box(_flash,Vector3(side*29,79,-395),Vector3(12,4,463),STEEL,1)
		_box(gun,Vector3(side*34,78,-78),Vector3(15,9,180),INK,3)
		for i in 8:
			_box(gun,Vector3(side*34,83,-8-i*19),Vector3(17,7,9),BLUE,2)
		for z in [-596,-457,-318,-179]:
			_box(gun,Vector3(side*33,51,z),Vector3(47,73,43),INK,7)
			for band in [-11,0,11]:
				_box(gun,Vector3(side*33,51,z+band),Vector3(50,76,7),COPPER,3)
			_box(gun,Vector3(side*33,90,z),Vector3(7,3,33),CORES[RAIL])

func _mortar() -> void:
	var gun: Node3D = _projector
	_round(_slide,Vector3.ZERO,147,180,OXIDE)
	for z in [-82,82]:
		_round(_slide,Vector3.BACK*z,154,15,BLUE)
	_round(_slide,Vector3.BACK*91,130,6,INK)
	_round(_slide,Vector3.BACK*96,31,9,STEEL)
	_round(_slide,Vector3.BACK*101,19,3,BLUE)
	for i in 6:
		var angle := TAU*i/6
		var axis := Vector3.UP.rotated(Vector3.BACK,angle)
		var port := axis*43 + Vector3.BACK*94
		_round(_slide,port,37,5,BLUE)
		_round(_slide,port+Vector3.BACK*3,31,5,BRASS)
		_round(_slide,port+Vector3.BACK*6,22,2,COPPER)
		_round(_slide,port+Vector3.BACK*8,13,3,CORES[MORTAR])
		_box(_slide,axis*74,Vector3(25,11,149),INK,4).rotation.z = angle
		for x in [-7,7]:
			_box(_slide,axis*80+axis.cross(Vector3.BACK)*x,Vector3(4,3,140),STEEL).rotation.z = angle
	_round(gun,Vector3(0,72,-277),99,249,BLUE)
	_round(gun,Vector3(0,72,-372),118,82,OXIDE)
	for z in [-400,-343,-208]:
		_round(gun,Vector3(0,72,z),125,17,INK)
		_round(gun,Vector3(0,72,z),127,6,BRASS)
	for i in 6:
		_round(gun,Vector3(0,72,-225-i*17),109,9,STEEL)
	_box(gun,Vector3(0,137,-364),Vector3(20,25,48),BLUE,5)
	_box(gun,Vector3(0,141,-339),Vector3(5,12,3),CORES[MORTAR])

func _repeater() -> void:
	var gun := _nova
	_box(gun,Vector3(0,40,-87),Vector3(88,61,243),BLUE,12)
	_round(gun,Vector3(0,50,31),69,20,INK)
	_round(gun,Vector3(0,50,41),59,6,COPPER)
	_round(gun,Vector3(0,50,45),51,4,RUBBER)
	for i in 11:
		var angle := (i-5)*0.28
		var mark := Vector3(0,50,47)+Vector3.UP.rotated(Vector3.BACK,angle)*20
		_box(gun,mark,Vector3(2,6,2),OXIDE if i < 3 else SILVER).rotation.z = angle
	_orbit.position = Vector3(0,50,49)
	_box(_orbit,Vector3(0,8,0),Vector3(2,24,2),CORES[ARC])
	_round(_orbit,Vector3.ZERO,10,5,BRASS)
	_round(gun,Vector3(0,51,-345),34,294,CORES[ARC])
	for i in 10:
		_round(gun,Vector3(0,51,-211-i*26),55,12,COPPER)
	for side in [-1,1]:
		var x: int = side*48
		_round(gun,Vector3(x,51,-242),21,411,STEEL)
		for i in 3:
			var z := -74-i*124
			_round(gun,Vector3(x,51,z),36,103,INK)
			for band in 6:
				_round(gun,Vector3(x,51,z-42+band*16),49,9,COPPER)
			_round(gun,Vector3(x,51,z+51),40,6,CORES[ARC])
		_box(gun,Vector3(side*31,51,-438),Vector3(21,27,90),BLUE,7).rotation.y = side*0.48
		_part(gun,_ball,Vector3(side*14,51,-475),Vector3.ONE*23,CORES[ARC])
		_round(gun,Vector3(side*20,85,-92),25,48,INK,true)
		for i in 4:
			_round(gun,Vector3(side*20,72+i*9,-92),31,5,SILVER,true)
		_round(gun,Vector3(side*20,111,-92),22,9,COPPER,true)
		_part(gun,_ball,Vector3(side*20,121,-92),Vector3.ONE*15,CORES[ARC])

func _bake(pivot: Node3D) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for part in pivot.get_children():
		if not part is MeshInstance3D:
			continue
		var arrays: Array = part.mesh.surface_get_arrays(0)
		var tint: Color = part.material_override.albedo_color
		var color: Color = GLOVES.get(tint,tint)
		color.a = 0.0 if tint in GLOVES else (1.0 if tint in CORES else 0.5)
		var start := vertices.size()
		var frame: Transform3D = part.transform
		vertices.append_array(frame * arrays[Mesh.ARRAY_VERTEX])
		var normal_frame := Transform3D(frame.basis.inverse().transposed(),Vector3.ZERO)
		normals.append_array(normal_frame * arrays[Mesh.ARRAY_NORMAL])
		colors.resize(vertices.size())
		for i in range(start,vertices.size()):
			normals[i] = normals[i].normalized()
			colors[i] = color
		for index in arrays[Mesh.ARRAY_INDEX]:
			indices.append(start+index)
		part.free()
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = vertices
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_COLOR] = colors
	surface[Mesh.ARRAY_INDEX] = indices
	var baked := ArrayMesh.new()
	baked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
	_part(pivot,baked,Vector3.ZERO,Vector3.ONE,INK).material_override = _finish
