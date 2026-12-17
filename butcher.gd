extends RefCounted

const Model = preload("res://butcher.glb")
const HEEL := Vector3(0, -0.41, 0.39)
const TIP := Vector3(0, -0.39, 1.14)

var _model := Model.instantiate() as Node3D
var _belly: Node3D = _model.get_node("Carcass")
var _skull: Node3D = _belly.get_node("Skull")
var _jaw: Node3D = _skull.get_node("Gullet")
var _arm: Node3D = _belly.get_node("RightArm")
var _forearm: Node3D = _arm.get_node("RightForearm")
var blade: Node3D = _forearm.get_node("Cleaver")
var _free_arm: Node3D = _belly.get_node("LeftArm")
var _fist: Node3D = _free_arm.get_node("LeftForearm")
var _left: Node3D = _model.get_node("LeftThigh")
var _right: Node3D = _model.get_node("RightThigh")
var _skin := ShaderMaterial.new()
var _stride := 0.0
var _weight := 0.0
var _foot: Vector3
var lift := 0.0
var cut := 0.0

func _init(head: Node3D, grain: Texture2D) -> void:
	head.add_child(_model)
	_model.position.y = -head.position.y
	_foot = head.position
	_skin.shader = preload("res://butcher.gdshader")
	_skin.set_shader_parameter("grain", grain)
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _skin

func mouth() -> Vector3:
	return _jaw.to_global(Vector3(0, -0.07, 0.31))

func _step(leg: Node3D, phase: float) -> void:
	var swing := maxf(0.0, cos(phase)) * _weight
	leg.rotation.x = -0.48 * sin(phase) * _weight - 0.36 * swing
	leg.position.y = 1.055 + 0.052 * swing - 0.092 * _weight * pow(sin(phase), 2)
	leg.get_child(0).rotation.x = 0.72 * swing

func pose(delta: float, time: float, moving: bool, head: Vector3, bile: float) -> void:
	_weight = move_toward(_weight, 1.0 if moving else 0.0, delta * 5.5)
	_stride += _foot.distance_to(head) * PI / 1.04
	_foot = head
	_step(_left, _stride)
	_step(_right, _stride + PI)
	var sway := sin(_stride) * _weight
	var drag := sin(_stride - 0.55) * _weight
	var breath := sin(time * 2.85) + 0.25 * sin(time * 5.7)
	var up := lift - cut
	var idle := 1.0 - lift
	_belly.position = Vector3(sway * 0.055, 1.04 + breath * 0.018 - 0.078 * sway * sway - 0.12 * cut, 0.17 * cut)
	_belly.rotation = Vector3(0.03 * breath - 0.08 * up + 0.17 * cut, -0.08 * drag + 0.11 * up - 0.15 * cut, -0.075 * drag + 0.065 * up)
	_belly.scale = Vector3(1.0 + 0.015 * breath, 1.0, 1.0 + 0.039 * breath + 0.09 * bile)
	_skull.rotation = Vector3(0.04 * breath + 0.065 * drag - 0.31 * bile + 0.11 * cut, -_belly.rotation.y, 0.07 * sin(time * 1.63) - 0.18 * up)
	_jaw.rotation.x = 0.075 * (1.0 + breath) + 0.71 * bile + 0.17 * up
	_free_arm.rotation = Vector3(-0.15 + 0.42 * sway - 0.68 * up + 0.63 * cut, -0.22, -0.1 - 0.22 * lift)
	_fist.rotation.x = -0.41 - 0.17 * drag - 0.22 * up
	_arm.rotation = Vector3(-0.23 - 0.29 * sway - 2.18 * up + 0.08 * cut, 0.21 * up - 0.44 * cut, 0.1 + 0.19 * up - 0.41 * cut)
	_forearm.rotation.x = -0.49 - 0.11 * drag - 0.34 * up + 0.11 * cut
	blade.rotation = Vector3(1.01 - 0.33 * up - 0.31 * cut + 0.06 * breath * idle, 0.45 * idle, -0.26 * idle)
	_skin.set_shader_parameter("bile", bile)
	_skin.set_shader_parameter("glint", up * up)
