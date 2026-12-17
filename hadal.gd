extends Node3D

signal struck(amount: int)
signal warning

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
var vertical := false

var _body := preload("res://hadal_body.gd").new()
var _water := preload("res://brine.gd").new(1)
var _jaw := MeshInstance3D.new()
var _throat: ShaderMaterial
var _age := 0.0
var _volley := preload("res://trench_beast.gd").Volley.new()
var _flinch := 0.0
var _fall := 0.0
var _lock: Vector3
var _side := 1

func _ready() -> void:
	add_child(_water)
	add_child(_body)
	_teeth()
	_volley.elapsed = OPEN
	advance(0.0, START)

func advance(delta: float, eye: Vector3) -> void:
	_age += delta
	_water.advance(delta)
	_flinch = maxf(0, _flinch - delta)
	if health == 0:
		_fall += delta
		_body.sink(_fall)
		return
	if _volley.returning:
		danger = _volley.advance(delta, RETRACT, 1.05)
	else:
		danger = _volley.advance(delta, 2.58, 1.2)
	if _volley.starting:
		_lock = eye
		vertical = _volley.returning
		if not vertical:
			_side = -_side
	if _volley.impact:
		var distance := absf(eye.y - _lock.y) if vertical else eye.distance_to(_lock)
		if distance <= REACH:
			struck.emit(34)
	var opening := 0.0
	if not _volley.returning:
		opening = smoothstep(RETRACT, OPEN, _volley.elapsed) * (1.0 - smoothstep(0.0, LAUNCH, danger))
		opening *= 1.0 - smoothstep(0.0, 0.43, _flinch)
	if opening < 0.04:
		opening = 0
	vulnerable = opening > 0.0
	aim = _body.track(_lock if danger > 0 else eye, _age, opening, danger, _flinch)
	hint = "Celuj w czarną źrenicę" if vulnerable else "Poczekaj, aż otworzy oko"
	if danger > 0:
		hint = "Szeroka paszcza! Spacja w górę lub Ctrl w dół" if vertical else "Unik w bok lub w pionie!"
	elif _volley.returning:
		hint = "Uwaga, wraca!"
	_lunge()
	if _volley.starting:
		warning.emit()

func shoot(origin: Vector3, direction: Vector3, lethal := false) -> bool:
	if not vulnerable or not _body.hits_pupil(origin, direction):
		return false
	health = 0 if lethal else health - 1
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
	_jaw.visible = danger >= LAUNCH or _volley.elapsed < RETRACT
	if not _jaw.visible:
		return
	var extension := 0.24 * smoothstep(LAUNCH, 0.56, danger) + 0.76 * smoothstep(0.56, 1.0, danger)
	if danger == 0:
		extension = 1.0 - smoothstep(0.04, RETRACT, _volley.elapsed)
	var root := _body.to_global(Vector3(_side * 32, -20, 33))
	if vertical:
		root = Vector3(_lock.x, _lock.y, _body.position.z + 48)
	_jaw.look_at_from_position(root, _lock, Vector3.UP, true)
	_jaw.scale.x = 1.0 + 17.0 * smoothstep(0.0, 0.75, extension) if vertical else 1.0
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
