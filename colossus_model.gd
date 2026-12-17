extends Node3D

const Figure = preload("res://figure.gd")
const M = preload("res://masonry.gd")
const CHAR := 0x251d31
const HORN := 0xb99c89
const WARNING := 0xff351a

var core := OmniLight3D.new()
var warning := Node3D.new()
var rock := Node3D.new()
var _figure: Figure
var _rig: Skeleton3D
var _arm: int
var _knee: int
var _spine: int
var _color: Color
var _height: float
var _side: int
var _recoil := 0.0
var _time := 0.0
var _collapse := 0.0
var _wave := Node3D.new()

func setup(index: int, m: M, radius: float) -> void:
	var widow := index == 1
	name = "Wdowa nad Motławą" if widow else "Pożeracz Fundamentów"
	_side = -1 if widow else 1
	_height = 9.46 if widow else 8.53
	var glow := 0x38ffb1 if widow else 0xff4626
	_color = Color.hex((glow << 8) | 255)
	_figure = Figure.new(Figure.CLEANER if widow else Figure.REGULAR, true)
	add_child(_figure)
	_figure.scale = Vector3.ONE * ((13.1 if widow else 12.0) / _figure.height)
	_figure.visual.scale = Vector3(1.05, 1, 1.05) if widow else Vector3(1.38, 1, 1.23)
	_figure.shadow.scale.x = 1.46
	for mesh: MeshInstance3D in _figure.visual.find_children("*", "MeshInstance3D"):
		var skin: BaseMaterial3D = mesh.get_active_material(0).duplicate()
		skin.albedo_color = Color("71948f") if widow else Color("aa716c")
		skin.roughness = 0.54
		mesh.material_override = skin
	_rig = _figure.visual.find_children("*", "Skeleton3D")[0]
	_spine = _rig.find_bone("Spine")
	_arm = _rig.find_bone(("RightUpperArm" if widow else "LeftUpperArm") if Figure.hero else ("ArmR" if widow else "ArmL"))
	_knee = _rig.find_bone("RightUpperLeg" if Figure.hero else "LegR")
	_rig.set_bone_pose_scale(_arm, Vector3(1.42, 1.36, 1.5))
	_mask(m, widow, glow)
	_growth(m, widow, glow)
	add_child(core)
	core.position = Vector3(0, _height, 2.0)
	core.light_color = _color
	core.omni_range = 6.5
	m.at(core)
	m.put(Vector3.ZERO, Vector3.ONE * radius * 2, glow, M.GLOW, M.BALL)
	m.put(Vector3.BACK * radius * 0.79, Vector3(1.25, 2.34, 0.87), CHAR, M.COPPER, M.BALL)
	m.put(Vector3.BACK * radius * 1.06, Vector3(0.42, 1.72, 0.33), 0xfff9bb, M.GLOW, M.BALL)
	for j in 12:
		var radial := Basis(Vector3.BACK, TAU * j / 12)
		m.put(radial.y * radius, Vector3(0.42, 0.96, 0.5), HORN, M.STONE, M.SPIRE, radial)
	_ordnance(m)
	pose(0, false, 0, false)

func _bone(id: int) -> BoneAttachment3D:
	var attachment := BoneAttachment3D.new()
	_rig.add_child(attachment)
	attachment.bone_idx = id
	return attachment

func _mask(m: M, widow: bool, glow: int) -> void:
	m.at(_bone(_rig.find_bone("Head")), Vector3(0, 0.093, 0.108))
	m.put(Vector3.ZERO, Vector3(0.32, 0.32, 0.25), CHAR, M.COPPER, M.BALL)
	for side: int in [-1, 1]:
		var tilt := Basis(Vector3.BACK, side * 0.36)
		for i in (3 if widow else 1):
			var socket := Vector3(side * (0.072 + 0.012 * i), 0.008 + i * 0.038, 0.111 - i * 0.014)
			m.put(socket, Vector3(0.078 if widow else 0.13, 0.031, 0.05), glow, M.GLOW, M.BALL, tilt)
		for i in 3:
			var fang := Vector3(side * (0.022 + 0.036 * i), -0.109, 0.104 - 0.009 * i)
			m.put(fang, Vector3(0.041, 0.096 + i * 0.042, 0.049), HORN, M.STONE, M.SPIRE, Basis(Vector3.RIGHT, PI))
		var root := Vector3(side * 0.12, 0.05, 0)
		var tip := root + Vector3(side * 0.15, 0.078, -0.065)
		m.beam(root, tip, 0.083, CHAR)
		m.put(tip + Vector3.UP * 0.08, Vector3(0.1, 0.25, 0.11), HORN, M.STONE, M.SPIRE, tilt)

func _growth(m: M, widow: bool, glow: int) -> void:
	m.at(_bone(_arm))
	m.put(Vector3(0, -0.052, 0), Vector3(0.27, 0.28, 0.33), CHAR, M.COPPER, M.BALL)
	for i in 9:
		var spine := Basis(Vector3.BACK, -_side * (0.18 + i * 0.27)) * Basis(Vector3.RIGHT, 0.53 * sin(i * 2.4))
		var length := 0.32 - 0.013 * i
		var tip := spine.y * length
		m.put(tip * 0.55, Vector3(0.11, length, 0.1), CHAR, M.COPPER, M.SPIRE, spine)
		m.put(tip * 0.94, Vector3(0.035, 0.094, 0.038), glow, M.GLOW, M.SPIRE, spine)
	m.at(_bone(_spine), Vector3(0, 0.25, -0.13))
	for s: int in [-1, 1]:
		for i in 3:
			var root := Vector3(s * 0.12, -0.094 * i, 0)
			var joint := root + Vector3(s * (0.34 + 0.05 * i), 0.45 - 0.14 * i, -0.16)
			if widow:
				m.beam(root, joint, 0.068, CHAR)
				m.put(joint, Vector3.ONE * 0.091, glow, M.GLOW, M.BALL)
				var turn := Basis(Vector3.BACK, s * 0.44 + PI)
				m.put(joint + turn.y * 0.26, Vector3(0.098, 0.55, 0.11), HORN, M.STONE, M.SPIRE, turn)
			else:
				var axis := joint - root
				var turn := Basis(Quaternion(Vector3.UP, axis.normalized()))
				m.put(root + axis * 0.42, Vector3(0.24, axis.length(), 0.26), CHAR, M.COPPER, M.SPIRE, turn)
				m.beam(root, joint, 0.035, glow, M.GLOW)

func _ordnance(m: M) -> void:
	add_child(rock)
	rock.top_level = true
	rock.hide()
	m.at(rock)
	m.put(Vector3.ZERO, Vector3.ONE * 1.45, WARNING, M.GLOW, M.BALL)
	for i in 6:
		var turn := Basis(Vector3.UP, i * 2.4) * Basis(Vector3.RIGHT, i * 1.16)
		m.put(turn.y * 0.58, Vector3(0.92, 0.68, 0.87), 0x4c3b38, M.BRICK, M.BOX, turn)
	add_child(warning)
	warning.top_level = true
	warning.hide()
	warning.add_child(_wave)
	for host in [warning, _wave]:
		m.at(host)
		for i in 32:
			var radial := Vector3.BACK.rotated(Vector3.UP, TAU * i / 32)
			m.beam(radial, radial.rotated(Vector3.UP, TAU / 32), 0.045, WARNING if host == warning else 0xffbe47, M.GLOW)
			if i % 4 == 0:
				m.beam(radial, radial * 0.76, 0.043, WARNING, M.GLOW)

func recoil(dead: bool) -> void:
	_recoil = 0.32
	core.light_color = Color.WHITE
	core.light_energy = 7
	if dead:
		core.hide()
		rock.hide()
		warning.hide()
		_figure.stun = 1.0

func pose(delta: float, walking: bool, charge: float, kick: bool) -> void:
	_time += delta
	_recoil = maxf(0, _recoil - delta)
	if not core.visible:
		_collapse = minf(1, _collapse + delta * 0.85)
		_figure.position.y = -14 * _collapse * _collapse
		_figure.rotation.z = _side * _collapse * 0.88
		visible = _collapse < 1
	_figure.pose(delta * 0.67, _figure.global_position + Vector3.BACK, walking)
	var lean := 0.13 + sin(_time * 2) * 0.045 - 0.24 * charge - _recoil
	_bend(_spine, Vector3.RIGHT, lean)
	_bend(_arm, Vector3.RIGHT, -0.3 - (0.0 if kick else 1.91 * charge))
	_bend(_arm, Vector3.BACK, _side * 0.22)
	if kick:
		_bend(_knee, Vector3.RIGHT, -1.05 * charge)
	core.position.y = _height + 0.16 * sin(_time * 2.8) - 0.42 * _recoil
	core.scale = Vector3.ONE * (1.0 + 0.046 * sin(_time * 4) + _recoil * 0.48)
	core.light_color = _color.lerp(Color.WHITE, _recoil * 3)
	core.light_energy = 2.0 + charge * 3.8 + _recoil * 14
	_wave.scale = Vector3.ONE * maxf(0.01, 1.0 - charge)
	rock.rotation = Vector3(_time * 4, _time * 6, 0)

func _bend(id: int, axis: Vector3, angle: float) -> void:
	_rig.set_bone_pose_rotation(id, Quaternion(axis, angle) * _rig.get_bone_pose_rotation(id))
