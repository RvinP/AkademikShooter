extends Node3D

const RESULT := 24.0
const SURFACE := 24.0
const CUES := {0.0: "alarm", 3.75: "breaker", 9.25: "hull", 12.3: "breaker", 15.7: "abyss", 18.58: "dive", 21.3: "pulse", 22.86: "pulse"}
var sea := preload("res://surge.gd").new()
var creature := preload("res://abyss.gd").new()
var deep := MeshInstance3D.new()
var iris := ShaderMaterial.new()
var lens := ShaderMaterial.new()
var time := 0.0
var _origin: Transform3D
var _env: Environment
var _sun: DirectionalLight3D
var _camera: Camera3D
var _audio: Node
var _impact: float

func start(camera: Camera3D, audio: Node, field: Node3D) -> void:
	_camera = camera
	_audio = audio
	_origin = camera.global_transform
	_impact = 2.5 + (_origin.origin.z + 140.0) / 39.0
	_env = get_world_3d().environment
	_sun = field.find_children("*","DirectionalLight3D",true,false)[0]
	add_child(sea)
	add_child(creature)
	iris.shader = preload("res://deep_eye.gdshader")
	lens.shader = preload("res://undertow.gdshader")
	for mat in [iris,lens]:
		mat.set_shader_parameter("patina",preload("res://siege_patina.png"))
	var globe := SphereMesh.new()
	globe.radius = 27.0
	globe.height = globe.radius * 2.0
	globe.radial_segments = 216
	globe.rings = 112
	deep.mesh = globe
	deep.material_override = iris
	deep.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(deep)
	deep.hide()
	advance(0.0)

func advance(delta: float) -> void:
	var last := time
	time += delta
	for cue: float in CUES:
		var at := _impact - 1.95 if cue == 3.75 else cue
		if last <= at and time > at:
			_audio.flood(CUES[cue])
	var dive := smoothstep(18.34,19.65,time)
	var sweep := smoothstep(_impact,9.3,time)
	var p := _origin.origin.lerp(Vector3(0,0,29),sweep)
	var water := sea.height_at(p,time)
	var lift := smoothstep(_impact - 0.64,_impact,time)
	var land := lerpf(_origin.origin.y,5.5,smoothstep(0.3,3.8,time))
	p.y = maxf(land,water + 2.1 + 0.27*sin(time*3.35))
	p = p.lerp(Vector3(0.35*sin(time),12.4+sin(time*2.0)*0.25,22),dive)
	var under := smoothstep(0.0,2.4,water-p.y)
	var shock := lift*(1.0-smoothstep(_impact,_impact+1.9,time))
	if under < 1:
		sea.advance(time)
		creature.advance(time)
	deep.visible = under > 0.0
	if deep.visible:
		deep.position = Vector3(1.0+sin(time*0.57)*0.65,13.2,lerpf(-56,-22,smoothstep(18.5,23.5,time)))
		iris.set_shader_parameter("t",time)
	_weather(under,shock)
	_look(p,sweep,dive,shock)
	lens.set_shader_parameter("t",time)
	lens.set_shader_parameter("depth",under)
	lens.set_shader_parameter("spray",shock)

func _look(p: Vector3, sweep: float, dive: float, shock: float) -> void:
	var aim := Vector3(0,SURFACE+2+20*smoothstep(11,15.5,time),-76)
	var bearing := Vector3(0,0.12,-1).slerp(p.direction_to(aim),sweep)
	var forward := bearing.slerp(Vector3(0.025,0.024,-1),dive)
	var roll := sin(1.42*time)*0.041*sweep + sin(5.3*time)*0.12*shock
	var pitch := -dive*(1.0-smoothstep(19.65,21.0,time))*0.22 + 0.018*cos(time*2.2)*sweep
	var facing := Basis.looking_at(forward) * Basis(Vector3.RIGHT,pitch) * Basis(Vector3.BACK,roll)
	_camera.global_transform = Transform3D(_origin.basis.slerp(facing,smoothstep(0.28,2.9,time)),p)
	_camera.fov = 77 - 20*smoothstep(9.4,16.9,time) + 21*smoothstep(17.7,18.9,time)

func _weather(under: float, shock: float) -> void:
	var storm := smoothstep(0.25,4.0,time)
	var flare := exp(-absf(time-4.1)*6.0)+exp(-absf(time-13.6)*4.2)
	var foam := smoothstep(18.55,18.85,time)*(1.0-smoothstep(18.86,21.2,time))
	_env.fog_light_color = Color("bcb0a0").lerp(Color("91b2bb"),storm).lerp(Color("084055"),under)
	_env.fog_light_energy = 0.61 + 0.27*storm + flare
	_env.fog_sky_affect = 0.69*storm
	_env.fog_density = 0.0058 + 0.0007*storm + 0.009*shock + 0.014*under + 0.092*foam
	_env.fog_sun_scatter = 0.36*(1.0-storm)
	_env.background_energy_multiplier = 1.0 - 0.58*storm + 0.75*flare
	_env.ambient_light_color = Color("aec7dc").lerp(Color("90b3bf"),storm).lerp(Color("074256"),under)
	_sun.light_color = Color("ffc083").lerp(Color("d6f4ff"),storm)
	_sun.light_energy = (1.65 - storm*0.31 + 2.3*flare)*(1.0-under)
