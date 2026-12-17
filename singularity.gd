extends Node3D

var _core := MeshInstance3D.new()
var _disc := ShaderMaterial.new()
var _corona := ShaderMaterial.new()
var _infall := ShaderMaterial.new()
var _light := OmniLight3D.new()

func _init() -> void:
	hide()

func _ready() -> void:
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.disable_fog = true
	black.albedo_color = Color.BLACK
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.material = black
	_core.mesh = sphere
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)

	_disc.shader = preload("res://singularity_disc.gdshader")
	var belt := PlaneMesh.new()
	belt.size = Vector2(5.2,5.2)
	belt.material = _disc
	var disc := MeshInstance3D.new()
	disc.mesh = belt
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core.add_child(disc)

	_infall.shader = preload("res://singularity_infall.gdshader")
	var strip := QuadMesh.new()
	strip.subdivide_width = 15
	strip.material = _infall
	var debris := MultiMesh.new()
	debris.transform_format = MultiMesh.TRANSFORM_3D
	debris.mesh = strip
	debris.instance_count = 112
	for i in debris.instance_count:
		debris.set_instance_transform(i,Transform3D.IDENTITY)
	debris.custom_aabb = AABB(Vector3(-4,-3,-4),Vector3(8,6,8))
	var swarm := MultiMeshInstance3D.new()
	swarm.multimesh = debris
	swarm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core.add_child(swarm)

	_corona.shader = preload("res://singularity_corona.gdshader")
	var veil := QuadMesh.new()
	veil.size = Vector2(8.8,8.8)
	veil.material = _corona
	var glow := MeshInstance3D.new()
	glow.mesh = veil
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)
	_light.light_color = Color("ff4120")
	_light.omni_range = 5.6
	add_child(_light)

func pose(progress: float, eye: Vector3) -> void:
	var offset := eye - global_position
	var distance := offset.length()
	visible = distance > 0.03 and progress < 1.0
	if not visible:
		return
	var up := Vector3.FORWARD if absf(offset.y) > 0.999*distance else Vector3.UP
	var size := minf(1.0,distance*0.19)
	global_basis = Basis.looking_at(offset,up,true).scaled(Vector3.ONE*size)
	var opening := smoothstep(0.0,0.16,progress)
	var collapse := smoothstep(0.875,0.945,progress)
	var radius := (0.32 + 0.81*opening + 0.37*smoothstep(0.16,0.875,progress))*(1.0-collapse)
	_core.visible = radius > 0.01
	if _core.visible:
		_core.rotation = Vector3(0.23 + 0.05*sin(progress*12.0),0,0.17 + 0.08*sin(progress*7.0))
		_core.scale = Vector3.ONE*radius
		var spin := progress + 0.14*collapse
		_disc.set_shader_parameter("spin",spin)
		_infall.set_shader_parameter("spin",spin)
	var ratio := radius*size/distance
	_corona.set_shader_parameter("rim",radius/sqrt(1.0-ratio*ratio))
	_corona.set_shader_parameter("progress",progress)
	var flash := smoothstep(0.917,0.945,progress)*(1.0-smoothstep(0.945,1.0,progress))
	_light.light_energy = radius*(3.0+0.38*sin(progress*53.0)) + 11.0*flash
