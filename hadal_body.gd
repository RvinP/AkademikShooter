extends MeshInstance3D

const RADIUS := 60.0
const PUPIL := Vector2(5.2, 8.6)
const Tissue = preload("res://worm_tissue.gd")

var _iris := ShaderMaterial.new()
var _fronds := MeshInstance3D.new()
var _gaze: Vector2
var _gap: float
var _height: float

func _ready() -> void:
	_iris.shader = preload("res://deep_eye.gdshader")
	_iris.set_shader_parameter("patina", preload("res://siege_patina.png"))
	_iris.set_shader_parameter("pupil", PUPIL)
	var globe := SphereMesh.new()
	globe.radius = RADIUS
	globe.height = RADIUS * 2
	globe.radial_segments = 216
	globe.rings = 112
	mesh = globe
	material_override = _iris
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mantle()

func track(eye: Vector3, age: float, opening: float, charge: float, flinch: float) -> Vector3:
	var recoil := smoothstep(0.9, 1.45, flinch)
	position = Vector3(14.5 * sin(age * 0.79), 5 + 7 * cos(age * 1.13), -125 + 4 * sin(age) - 7 * recoil)
	var ray := global_position.direction_to(eye)
	global_basis = Basis.looking_at(Vector3.BACK.slerp(ray, 0.7), Vector3.UP, true)
	var focus := ray * RADIUS
	var local := global_basis.transposed() * focus
	_gaze = Vector2(local.x, local.y)
	_gap = opening * (12.6 + 0.6 * sin(2.4 * age))
	_iris.set_shader_parameter("gaze", _gaze)
	_iris.set_shader_parameter("gap", _gap)
	_iris.set_shader_parameter("age", age)
	_iris.set_shader_parameter("flare", maxf(charge, recoil))
	_fronds.rotation.z = 0.08 * sin(age * 0.92)
	return global_position + focus

func hits_pupil(origin: Vector3, direction: Vector3) -> bool:
	var offset := origin - global_position
	var along := -offset.dot(direction)
	var chord := RADIUS * RADIUS - offset.cross(direction).length_squared()
	if chord < 0 or along <= 0:
		return false
	var distance := along - sqrt(chord)
	var hit := to_local(origin + direction * distance)
	var p := Vector2(hit.x, hit.y) - _gaze
	var lid := absf(p.y + 0.3 * sin(p.x * 0.33)) + 0.019 * hit.x * hit.x * _gap / 12.6
	return distance > 0 and hit.z > 0 and lid < _gap and (p / PUPIL).length_squared() < 1.0

func blink() -> void:
	_height = position.y
	_gap = 0
	_iris.set_shader_parameter("gap", _gap)
	_iris.set_shader_parameter("flare", 1.0)

func sink(seconds: float) -> void:
	var fall := smoothstep(0.0, 2.4, seconds)
	position.y = _height - 108 * fall
	rotation.z = -0.75 * fall
	scale = Vector3.ONE * (1.0 - 0.42 * fall)
	_iris.set_shader_parameter("flare", 1.0 - smoothstep(0, 0.9, seconds))

func _mantle() -> void:
	var skin := Tissue.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 932
	for side: int in [-1, 1]:
		for i in 28:
			var path: Array[Vector4] = []
			var width := rng.randf_range(1.0, 6.0)
			var reach := rng.randf_range(60, 128)
			var length := rng.randf_range(60, 143) * (-1 if i % 2 else 1)
			var depth := rng.randf_range(-32, 25)
			for j in 28:
				var f := j / 27.0
				var x := 29 + reach * (0.32 * f + 0.38 * sin(f * 3.6)) + 5 * sin(f * 8 + i)
				var y := length * (f - 0.03 * sin(9 * f + i))
				var z := 35 + (depth - 35) * f + 9 * sin(f * 4 + i)
				path.append(Vector4(x * side, y, z, width * (1.02 - f) * (1.0 + 0.12 * sin(f * 51))))
			skin.grow(path, Color("0c1e26"), Color("24505b"), 0.73, 10, 0.22)
	_fronds.mesh = skin.finish()
	add_child(_fronds)
