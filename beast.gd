extends Node3D

const EMBER := Color(2.2, 0.21, 0.035)
const HORN := Color("942937")
const BONE := Color("e8bb7e")
const HIDE := Color("311525")

var seals: Array[MeshInstance3D] = []
var glow := OmniLight3D.new()
var skull := Node3D.new()
var growth := 0.0

func _ready() -> void:
	add_child(skull)
	skull.position = Vector3(0,1.66,0.2)
	_piece(skull, Vector3.ZERO, Vector3(0.5,0.44,0.45), HIDE)
	_piece(skull, Vector3(0,-0.1,0.19), Vector3(0.37,0.21,0.22), HORN)
	_piece(skull, Vector3(0,-0.125,0.27), Vector3(0.32,0.102,0.1), Color.BLACK)
	for s in [-1,1]:
		_piece(skull, Vector3(s*0.095,0.035,0.212), Vector3(0.137,0.049,0.043), EMBER).rotation.z = s*0.34
		_piece(skull, Vector3(s*0.12,0.086,0.17), Vector3(0.21,0.088,0.14), HORN).rotation.z = s*0.38
		_piece(skull, Vector3(s*0.18,0.11,0), Vector3(0.18,0.34,0.22), HORN, true).rotation.z = -s*1.14
		_piece(skull, Vector3(s*0.334,0.2,0), Vector3(0.14,0.31,0.14), BONE, true).rotation.z = -s*0.18
		for i in 3:
			_piece(skull, Vector3(s*(0.03+0.047*i),-0.123,0.312), Vector3(0.045,0.067+i*0.021,0.04), BONE, true).rotation.z = PI
		_piece(self,Vector3(s*0.35,1.42,0.02), Vector3(0.5,0.53,0.67),HIDE)
		for i in 4:
			var spike := _piece(self, Vector3(s*(0.27+0.09*i),1.63-i*0.064,0), Vector3(0.19,0.54,0.25), HORN, true)
			spike.rotation.z = -s*(0.48+i*0.26)
	for i in range(-1,2):
		seals.append(_piece(self, Vector3(0.125*i,1.18+abs(i)*0.07,0.29), Vector3(0.085,0.16,0.08), EMBER))
	add_child(glow)
	glow.position = Vector3(0,1.47,0.6)
	glow.light_color = Color("ff673b")
	glow.omni_range = 3.8

func _piece(parent: Node3D, at: Vector3, size: Vector3, tint: Color, cone := false) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	if cone:
		var tip := CylinderMesh.new()
		tip.top_radius = 0
		tip.height = 1
		item.mesh = tip
	else:
		item.mesh = SphereMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.39
	if tint == EMBER:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	item.material_override = mat
	item.position = at
	item.scale = size
	parent.add_child(item)
	return item

func advance(delta: float, time: float) -> void:
	growth = minf(1, growth + delta * 1.4)
	get_parent_node_3d().scale = Vector3.ONE.lerp(Vector3(1.95,1.38,1.83), smoothstep(0,1,growth))
	skull.rotation.x = sin(time * 4.5) * 0.1
	glow.light_energy = 1.6 + sin(time * 7) * 0.45
