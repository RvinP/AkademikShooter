extends Node3D

signal struck(amount: int)
signal warning

const PERIOD := 4.2
const WINDUP := 1.35
const LAUNCH := 0.25
const RETRACT := 0.6
const OPEN := RETRACT + 0.45
const REACH := 5.2
const START := Vector3(0, 10, 24)
const Tissue = preload("res://worm_tissue.gd")

var maximum := 8
var health := maximum
var hint: String
var aim: Vector3
var vulnerable: bool
var danger := 0.0

var _body := preload("res://hadal_body.gd").new()
var _sea := ShaderMaterial.new()
var _snow := ShaderMaterial.new()
var _jaw := MeshInstance3D.new()
var _throat: ShaderMaterial
var _age := 0.0
var _cycle := OPEN
var _flinch := 0.0
var _fall := 0.0
var _lock: Vector3
var _side := 1

func _ready() -> void:
	_water()
	add_child(_body)
	_teeth()
	advance(0.0, START)

func advance(delta: float, eye: Vector3) -> void:
	_age += delta
	_sea.set_shader_parameter("age", _age)
	_snow.set_shader_parameter("age", _age)
	_flinch = maxf(0, _flinch - delta)
	if health == 0:
		_fall += delta
		_body.sink(_fall)
		return
	var before := _cycle
	_cycle += delta
	if before < PERIOD - WINDUP and _cycle >= PERIOD - WINDUP:
		_lock = eye
		_side = -_side
		warning.emit()
	if _cycle >= PERIOD:
		_cycle -= PERIOD
		if eye.distance_squared_to(_lock) <= REACH * REACH:
			struck.emit(34)
	danger = clampf(1.0 - (PERIOD - _cycle) / WINDUP, 0.0, 1.0)
	var opening := smoothstep(RETRACT, OPEN, _cycle) * (1.0 - smoothstep(0.0, LAUNCH, danger))
	opening *= 1.0 - smoothstep(0.0, 0.43, _flinch)
	if opening < 0.04:
		opening = 0
	vulnerable = opening > 0.0
	aim = _body.track(_lock if danger > 0 else eye, _age, opening, danger, _flinch)
	hint = "Celuj w czarną źrenicę" if vulnerable else "Poczekaj, aż otworzy oko"
	if danger > 0:
		hint = "Unik w bok lub w pionie!"
	_lunge()

func shoot(origin: Vector3, direction: Vector3) -> bool:
	if not vulnerable or not _body.hits_pupil(origin, direction):
		return false
	health -= 1
	vulnerable = false
	_flinch = 1.45
	_body.blink()
	if health == 0:
		danger = 0.0
		hint = ""
		_jaw.hide()
	elif danger == 0:
		hint = "Poczekaj, aż otworzy oko"
	return true

func _lunge() -> void:
	_jaw.visible = danger >= LAUNCH or _cycle < RETRACT
	if not _jaw.visible:
		return
	var extension := 0.24 * smoothstep(LAUNCH, 0.56, danger) + 0.76 * smoothstep(0.56, 1.0, danger)
	if danger == 0:
		extension = 1.0 - smoothstep(0.04, RETRACT, _cycle)
	var root := _body.to_global(Vector3(_side * 32, -20, 33))
	_jaw.look_at_from_position(root, _lock, Vector3.UP, true)
	_jaw.global_position = root.lerp(_lock, extension)
	_throat.set_shader_parameter("heat", extension)

func _teeth() -> void:
	var tissue := Tissue.new()
	var hide := Color("163242")
	var throat := Color("a63529")
	var tube: Array[Vector4] = []
	for i in 36:
		var depth := 35 - i
		var radius := 3.9 + 0.32 * sin(i * 2.4) + depth * 0.07
		tube.append(Vector4(0, 0, -depth * 4.0, radius))
	tube.append(Vector4(0, 0, -1, 2.9))
	tube.append(Vector4(0, 0, -9, 0.01))
	tissue.grow(tube, hide, throat, 1.0, 32, 0.16)
	for i in 24:
		var angle := Basis(Vector3.BACK, i * TAU / 24)
		var length := 3.4 + 0.85 * cos(i * PI)
		tissue.grow([Vector4(3, 0, -4, 0.75), Vector4(3.7, 0, 0, 0.53),
			Vector4(3.2, 0, length * 0.65, 0.32), Vector4(2.2, 0, length, 0.01)],
			throat, Color("ffdf97"), 0.83, 8, 0.84, angle)
	_throat = tissue.material
	_jaw.mesh = tissue.finish()
	add_child(_jaw)

func _water() -> void:
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("447783")
	env.ambient_light_energy = 0.5
	env.fog_enabled = true
	env.fog_light_color = Color("092432")
	env.fog_density = 0.005
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(Vector3(0.5, -1, -0.3))
	sun.light_color = Color("82d5e0")
	sun.light_energy = 0.74
	add_child(sun)
	_sea.shader = preload("res://hadal_water.gdshader")
	_sea.set_shader_parameter("patina", preload("res://siege_patina.png"))
	var vault := MeshInstance3D.new()
	vault.mesh = SphereMesh.new()
	vault.scale = Vector3.ONE * 800
	vault.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vault.material_override = _sea
	add_child(vault)
	_snow.shader = preload("res://hadal_snow.gdshader")
	var dust := MultiMesh.new()
	dust.transform_format = MultiMesh.TRANSFORM_3D
	dust.mesh = QuadMesh.new()
	dust.instance_count = 3600
	var rng := RandomNumberGenerator.new()
	rng.seed = 4791
	for i in dust.instance_count:
		var pos := Vector3(rng.randf(), rng.randf(), rng.randf()) * 100.0 - Vector3.ONE * 50.0
		dust.set_instance_transform(i, Transform3D(Basis.IDENTITY, pos))
	var motes := MultiMeshInstance3D.new()
	motes.multimesh = dust
	motes.extra_cull_margin = 60.0
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.material_override = _snow
	add_child(motes)
