extends MultiMeshInstance3D

var _origin: Vector3
var _target: Vector3
var _phase := 0.0

func _init() -> void:
	visible = false
	var wing := SurfaceTool.new()
	wing.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3.ZERO,Vector3(0,0,-0.36),Vector3(0.47,0,-0.31),Vector3(0.47,0,-0.31),Vector3(0,0,-0.36),Vector3(0.96,0,0.08)]:
		wing.add_vertex(v)
	var skin := StandardMaterial3D.new()
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.albedo_color = Color("10090d")
	wing.set_material(skin)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = wing.commit()
	multimesh.instance_count = 96

func flush(origin: Vector3, eye: Vector3) -> void:
	_origin = origin
	_target = eye+origin.direction_to(eye)*7
	_phase = 0
	visible = true

func advance(delta: float) -> void:
	if not visible:
		return
	_phase += delta
	if _phase > 4.4:
		visible = false
		return
	for i in 48:
		var t := clampf((_phase-i*0.019)/3.4,0.0,1.0)
		var p := _origin.lerp(_target,t)
		p += Vector3(4.5*sin(7.6*i+3*t),1.9*sin(i*8.46)+sin(t*PI)*6.0+1,2.1*sin(i*47.3))
		var beat := 1.12*sin(24*_phase+i*3.86)
		var size := smoothstep(0,0.13,t)*(1.0-smoothstep(0.85,1.0,t))
		for side in 2:
			var s := 1-2*side
			var basis := Basis.looking_at(_origin-_target,Vector3.UP)*Basis(Vector3.BACK,s*beat)
			multimesh.set_instance_transform(2*i+side,Transform3D(basis.scaled_local(Vector3(s,1,1)*size),p))
