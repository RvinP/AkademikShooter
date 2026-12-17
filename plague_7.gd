extends Node3D

const TITLE := "Pęknięcie ziemi"
const TIP := "Zejdź ze szczeliny lub przygotuj się do skoku."
const IMPACT := 1.57
const SPACING := 4.2
const BEAT := 0.125
const STEPS := 14

var _rock := ShaderMaterial.new()
var _front := OmniLight3D.new()
var _next := 0
var _passed := false

func _ready() -> void:
	var slab := CylinderMesh.new()
	slab.top_radius = 0.72
	slab.bottom_radius = 1.0
	slab.radial_segments = 6
	slab.rings = 0
	var plates := MultiMesh.new()
	plates.transform_format = MultiMesh.TRANSFORM_3D
	plates.use_custom_data = true
	plates.mesh = slab
	plates.instance_count = STEPS*6
	var rng := RandomNumberGenerator.new()
	rng.seed = 713
	for i in plates.instance_count:
		var step := floori(i/6.0)
		var side := 1 if i%2 else -1
		var z := (step-10)*SPACING
		var half := rng.randf_range(0.65,1.45)
		var axis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(half,1.4*half,1.25))
		var site := Vector3(side*rng.randf_range(0.5,2.1),-2.7,z+rng.randf_range(-1.9,1.9))
		plates.set_instance_transform(i,Transform3D(axis,site))
		plates.set_instance_custom_data(i,Color(_arrival(step),side,rng.randf_range(4.0,11.0),rng.randf()))
	plates.custom_aabb = AABB(Vector3(-20,-8,-51),Vector3(40,26,75))
	var escarpment := MultiMeshInstance3D.new()
	escarpment.multimesh = plates
	_rock.shader = preload("res://plague_7.gdshader")
	_rock.set_shader_parameter("across",global_basis.x)
	escarpment.material_override = _rock
	escarpment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(escarpment)
	_front.light_color = Color("ff602b")
	_front.omni_range = 15.0
	add_child(_front)

func _arrival(step: int) -> float:
	return IMPACT + BEAT*(step-10)

func time_to_impact(player_position: Vector3, age: float) -> float:
	var foot := to_local(player_position)
	if _passed or absf(foot.x) >= 3.8 or foot.z > (STEPS-10.5)*SPACING:
		return -1.0
	return IMPACT + foot.z*BEAT/SPACING - age

func advance(game, _before: float, age: float) -> void:
	_rock.set_shader_parameter("age",age)
	_front.position = Vector3(0,2,(age-_arrival(10))*SPACING/BEAT)
	_front.light_energy = 8.0*(1.0-smoothstep(1.7,2.3,age))
	if not _passed:
		var foot := to_local(game.player.position)
		if foot.z <= _front.position.z:
			_passed = true
			var jumping: bool = game.elapsed-game.last_jump_at < 0.56 and not game.player.is_on_floor()
			if not jumping and absf(foot.y) < 4 and absf(foot.x) < 3.8 and foot.z <= (STEPS-10.5)*SPACING:
				game._hurt(46)
	while _next < STEPS and age >= _arrival(_next):
		if game.player.is_on_floor():
			game.jump_grace_until = game.elapsed + 0.16
		var z := (_next-10)*SPACING
		game.scar(Vector3(0.8*sin(2.4*_next),0,z),6.8)
		_next += 1
