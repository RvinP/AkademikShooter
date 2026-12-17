@abstract
extends Node3D

signal struck(amount: int)
signal warning

const PERIOD := 5.2
const WINDUP := 2.0
const START := Vector3(0, 10, 24)
const Body = preload("res://trench_body.gd")

var maximum: int
var health: int
var hint: String
var aim: Vector3
var vulnerable: bool
var danger := 0.0

var _body: Body
var _heart := MeshInstance3D.new()
var _pulse := ShaderMaterial.new()
var _wave := MeshInstance3D.new()
var _current := ShaderMaterial.new()
var _age := 0.0
var _cycle := 0.4
var _flinch := 0.0
var _fall := 0.0

@abstract func _target(eye: Vector3) -> void
@abstract func _surge(eye: Vector3) -> void
@abstract func _caught(eye: Vector3) -> bool

func _init(hp: int, radii: Vector3, body: Body, wave: Mesh, shader: Shader) -> void:
	maximum = hp
	health = maximum
	_body = body
	var heart := SphereMesh.new()
	heart.radius = 1.0
	heart.height = 2.0
	_heart.mesh = heart
	_heart.scale = radii
	_pulse.shader = preload("res://trench_heart.gdshader")
	_heart.material_override = _pulse
	_current.shader = shader
	_wave.mesh = wave
	_wave.material_override = _current
	_wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _ready() -> void:
	add_child(_body)
	_body.add_child(_heart)
	add_child(_wave)
	advance(0.0, START)

func advance(delta: float, eye: Vector3) -> void:
	if health == 0:
		_fall += delta
		var f := smoothstep(0.0, 2.4, _fall)
		_body.position = aim + Vector3(0, -104 * f, -24 * f)
		_body.rotation.z = -0.81 * f
		_body.scale = Vector3(1.0 - 0.73 * f, 1.0 - 0.4 * f, 1.0)
		_body.skin.set_shader_parameter("age", _age + _fall)
		_body.skin.set_shader_parameter("decay", f)
		return
	_age += delta
	_flinch = maxf(0.0, _flinch - delta)
	_cycle += delta
	var starting := danger == 0.0 and _cycle >= PERIOD - WINDUP
	if starting:
		_target(eye)
	if _cycle >= PERIOD:
		_cycle -= PERIOD
		if _caught(eye):
			struck.emit(35)
	danger = maxf(0.001, 1.0 - (PERIOD - _cycle) / WINDUP) if _cycle >= PERIOD - WINDUP else 0.0
	vulnerable = danger == 0.0 and _cycle >= 0.35 and _flinch == 0.0
	_heart.visible = vulnerable
	if vulnerable:
		_pulse.set_shader_parameter("age", _age)
		hint = "Strzelaj w złote serce"
	elif danger == 0.0:
		hint = "Poczekaj, aż odsłoni serce"
	_body.pose(_age, danger, _flinch / 0.36)
	_body.skin.set_shader_parameter("age", _age)
	_body.skin.set_shader_parameter("charge", danger)
	aim = _body.global_position
	_wave.visible = danger > 0.0
	if _wave.visible:
		_current.set_shader_parameter("charge", danger)
		_surge(eye)
	if starting:
		warning.emit()

func shoot(origin: Vector3, direction: Vector3, lethal := false) -> bool:
	if not vulnerable:
		return false
	var offset := (aim - origin) / _heart.scale
	var ray := (direction / _heart.scale).normalized()
	if offset.dot(ray) <= 0.0 or offset.cross(ray).length_squared() > 1.0:
		return false
	health = 0 if lethal else health - 1
	vulnerable = false
	_heart.hide()
	_flinch = 0.36
	hint = "Poczekaj, aż odsłoni serce" if health > 0 else ""
	return true
