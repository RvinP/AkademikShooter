extends Node3D

const Vessel = preload("res://chronopod_vessel.glb")
const Tissue = preload("res://worm_tissue.gd")
const DORMANT := Color("071424")

class Circuit:
	var steel := ShaderMaterial.new()
	var glass := StandardMaterial3D.new()

	func _init() -> void:
		steel.shader = preload("res://chronopod_steel.gdshader")
		glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		light(DORMANT)

	func light(tint: Color) -> void:
		steel.set_shader_parameter("signal_tint", tint)
		glass.albedo_color = tint

var _upper := Node3D.new()
var _lower := Node3D.new()
var _circuits: Array[Circuit] = []
var _iris := ShaderMaterial.new()
var _glint := OmniLight3D.new()

func _ready() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 60
	sphere.height = 120
	sphere.radial_segments = 160
	sphere.rings = 96
	_iris.shader = preload("res://deep_eye.gdshader")
	_iris.set_shader_parameter("patina", preload("res://siege_patina.png"))
	_iris.set_shader_parameter("pupil", Vector2(8, 8))
	var globe := MeshInstance3D.new()
	globe.position.z = -60
	globe.mesh = sphere
	globe.material_override = _iris
	globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(globe)
	add_child(_upper)
	add_child(_lower)
	for i in 6:
		_circuits.append(Circuit.new())
	var rng := RandomNumberGenerator.new()
	rng.seed = 604
	_lid(_lower, -1, rng)
	_lid(_upper, 1, rng)
	_glint.position = Vector3(0, -2, 13)
	_glint.omni_range = 31
	_glint.light_energy = 0
	add_child(_glint)

func _lid(host: Node3D, side: int, rng: RandomNumberGenerator) -> void:
	var skin := Tissue.new()
	for i in 11:
		var fold: Array[Vector4] = []
		var y := (1.7 + 4.1 * i) * side
		for j in 59:
			var x := 2.0 * j - 58
			var ripple := sin(0.31 * x + 1.7 * i) + 0.39 * cos(x * 0.81 - i)
			var z := 3.1 - 0.007 * (x * x + y * y) + 0.48 * ripple
			fold.append(Vector4(x, y + ripple * 0.48, z, 3.6 + ripple * 0.47))
		skin.grow(fold, Color("1b2c36"), Color("4e6870"), 0.89, 11, 0.19)
	for i in range(-5, 6):
		var x := i * 6.1 + rng.randf_range(-0.74, 0.74)
		var y := side * rng.randf_range(3.0, 5.5)
		var z := 6.1 - 0.007 * x * x
		var tier := mini(5, absi(i) + (1 if side > 0 else 0))
		_pod(host, Vector3(x, y, z), tier, rng)
		if i % 2:
			_pod(host, Vector3(x + 2.7, y + side * 8, z - 1), 5, rng)
		for j in 3:
			var cable: Array[Vector4] = []
			for k in 17:
				var t := k / 16.0
				var sway := sin(9.8 * t + x + j)
				var p := Vector3(x + sway * (0.8 + 4 * t), y + side * t * 31, z + t * (8 - 13 * t) + 0.5 * sway)
				cable.append(Vector4(p.x, p.y, p.z, (0.12 + 0.08 * j) * (1.0 - t)))
			skin.grow(cable, Color("788685"), Color("192430"), 0.91, 6, 0.3)
	skin.attach(host)

func _pod(host: Node3D, at: Vector3, tier: int, rng: RandomNumberGenerator) -> void:
	var pod: Node3D = Vessel.instantiate()
	var circuit := _circuits[tier]
	var size := 1.58 if tier == 0 else rng.randf_range(1.05, 1.42)
	pod.scale = Vector3.ONE * size
	pod.rotation = Vector3(rng.randf_range(-0.35, 0.21), PI + 0.011 * at.x, rng.randf_range(-0.44, 0.44))
	pod.position = at - pod.basis.y * 1.18
	if tier > 0:
		pod.get_node(^"Port").position.x -= rng.randf_range(0.0, 0.66)
		pod.get_node(^"Starboard").rotation.z = rng.randf_range(-0.27, 0.18)
	for part: MeshInstance3D in pod.find_children("*", "MeshInstance3D", true, false):
		part.material_override = circuit.glass if part.name.ends_with("Glass") else circuit.steel
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.lod_bias = 0.22
	host.add_child(pod)

func unseal(t: float) -> void:
	var wake := smoothstep(3.0, 5.4, t)
	var focus := smoothstep(5.4, 5.72, t)
	var swell := smoothstep(6.1, 7.5, t)
	for i in _circuits.size():
		var phase := t - 0.29 * i
		var light := smoothstep(0.67, 1.01, phase) * (1.0 - smoothstep(5.65, 5.93, phase))
		var tint := Color("ffad50").lerp(Color("c4ffda"), smoothstep(1.38, 1.86, phase))
		_circuits[i].light(DORMANT.lerp(tint, light))
	_glint.light_color = Color("ffa03a").lerp(Color("93ffdc"), smoothstep(1.36, 2.01, t))
	_glint.light_energy = smoothstep(0.6, 1.45, t) * (2.6 + 4.0 * wake) * (1.0 - focus)
	_upper.position.y = 12.8 * wake + swell
	_lower.position.y = -_upper.position.y
	_upper.rotation.z = 0.055 * wake
	_lower.rotation.z = -_upper.rotation.z
	_iris.set_shader_parameter("age", t)
	_iris.set_shader_parameter("gap", 11.8 * wake + swell)
	_iris.set_shader_parameter("gaze", Vector2(-4.3, 0.8) * (1.0 - focus))
	_iris.set_shader_parameter("pupil", Vector2(9.7 - 8.3 * focus + 6.5 * swell, 10.1 + 1.9 * swell))
