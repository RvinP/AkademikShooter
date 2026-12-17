extends Node3D

const TITLE := "Pożeracze"
const TIP := "Uciekaj w bok przed szarańczą."
const SPEED := 14.0
const START := -21.0
const FIRST_BITE := -8.0
const LAST_BITE := 14.0
const WIDTH := 3.15
const DEPTH := 6.3

var _swarm := MultiMeshInstance3D.new()
var _flight := ShaderMaterial.new()

func _release(locust: Mesh) -> void:
	var brood := MultiMesh.new()
	brood.transform_format = MultiMesh.TRANSFORM_3D
	brood.use_custom_data = true
	brood.mesh = locust
	brood.instance_count = 760
	brood.custom_aabb = AABB(Vector3(-7, -2, -9), Vector3(14, 21, 11))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5155
	for i in brood.instance_count:
		brood.set_instance_transform(i, Transform3D.IDENTITY)
		brood.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	_flight.shader = preload("res://plague_5.gdshader")
	_flight.set_shader_parameter("span", Vector2(WIDTH, DEPTH))
	_swarm.multimesh = brood
	_swarm.material_override = _flight
	_swarm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_swarm)

func advance(game, before: float, age: float) -> void:
	if before < 0.0:
		_release(game.herald._strike.multimesh.mesh)
	var front := START + age * SPEED
	_swarm.position.z = front
	_flight.set_shader_parameter("age", age)
	var previous := START + before * SPEED
	for z in range(int(FIRST_BITE), int(LAST_BITE) + 1, 2):
		if previous < z and z <= front:
			game.scar(Vector3(0, 0, z), WIDTH + 0.3)
	if front >= FIRST_BITE and front <= LAST_BITE:
		var feet := to_local(game.player.position)
		if absf(feet.y) < 4 and absf(feet.x) <= WIDTH and feet.z >= front - DEPTH and feet.z <= front:
			game._hurt(26)
