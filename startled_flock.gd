extends MultiMeshInstance3D

var _origin: Vector3
var _target: Vector3
var _phase := 0.0
var _flight := 3.25
var _heading: Basis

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

func flush(origin: Vector3, eye: Vector3, flight := 3.25) -> void:
	_origin = origin
	_target = eye
	_flight = flight
	var direction := eye-origin
	direction.y = 0
	if direction.is_zero_approx():
		direction = Vector3.FORWARD
	_heading = Basis.looking_at(-direction,Vector3.UP)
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
		var delay := i*0.011
		var t := clampf((_phase-delay)/(_flight-delay*0.8),0.0,1.0)
		var escape := maxf(0.0,_phase-_flight-delay*0.2)
		var p := _origin.lerp(_target,t)+_heading*Vector3(0,escape*6,escape*13)
		p += Vector3(2.4*sin(7.6*i+3*t),1.1*sin(i*8.46)+sin(t*PI)*5.0,2.1*sin(i*47.3))
		var beat := 1.12*sin(24*_phase+i*3.86)
		var size := smoothstep(0,0.13,t)*(1.0-smoothstep(3.6,4.4,_phase))
		for side in 2:
			var s := 1-2*side
			var basis := _heading*Basis(Vector3.BACK,s*beat)
			multimesh.set_instance_transform(2*i+side,Transform3D(basis.scaled_local(Vector3(s,1,1)*size),p))
