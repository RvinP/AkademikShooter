extends Node3D

const Figure = preload("res://figure.gd")
const M = preload("res://masonry.gd")
const Shell = preload("res://boss_shell.gd")
const WARNING := 0xff351a

var core := OmniLight3D.new()
var warning := Node3D.new()
var rock := Node3D.new()
var _figure: Figure
var _rig: Skeleton3D
var _arm: int
var _elbow: int
var _other_arm: int
var _thigh: int
var _shin: int
var _spine: int
var _head: int
var _color: Color
var _height: float
var _side: int
var _recoil := 0.0
var _time := 0.0
var _collapse := 0.0
var _wave := Node3D.new()
var _iris: ShaderMaterial
var _spurs: Array[Node3D] = []
var _landing := 0.0

func setup(index: int, m: M, radius: float) -> void:
	var widow := index == 1
	name = "Wdowa nad Motławą" if widow else "Pożeracz Fundamentów"
	_side = -1 if widow else 1
	_height = 9.46 if widow else 8.53
	_color = Color("38ffb1") if widow else Color("ff4626")
	_figure = Figure.new(Figure.CLEANER if widow else Figure.REGULAR, true)
	add_child(_figure)
	_figure.scale = Vector3.ONE * ((13.1 if widow else 12.0) / _figure.height)
	_figure.visual.scale = Vector3(1.05, 1, 1.05) if widow else Vector3(1.38, 1, 1.23)
	_figure.shadow.scale.x = 1.46
	_rig = Shell.dress(_figure, Color("a0c6b8") if widow else Color("d2a695"))
	_spine = _rig.find_bone("Spine")
	_head = _rig.find_bone("Head")
	_arm = _rig.find_bone(("RightUpperArm" if widow else "LeftUpperArm") if Figure.hero else ("ArmR" if widow else "ArmL"))
	_elbow = _rig.find_bone(("RightLowerArm" if widow else "LeftLowerArm") if Figure.hero else ("ElbowR" if widow else "ElbowL"))
	_other_arm = _rig.find_bone(("LeftUpperArm" if widow else "RightUpperArm") if Figure.hero else ("ArmL" if widow else "ArmR"))
	_thigh = _rig.find_bone("RightUpperLeg" if Figure.hero else "LegR")
	_shin = _rig.find_bone("RightLowerLeg" if Figure.hero else "KneeR")
	_rig.set_bone_pose_scale(_arm, Vector3(1.26, 1.19, 1.28))
	Shell.new().jaws(_rig, widow)
	_growth(widow)
	add_child(core)
	core.position = Vector3(0, _height, 2.0)
	core.light_color = _color
	core.omni_range = 6.5
	var socket := Shell.new()
	var eye := MeshInstance3D.new()
	core.add_child(eye)
	eye.scale = Vector3.ONE * radius * 2.0
	_iris = socket.iris(eye, _color)
	for s: int in [-1, 1]:
		for i in 4:
			var y := (1.5 - i) * 0.84
			var root := Vector3(s * 1.45, y - 0.21, -1.88)
			var knuckle := Vector3(s * (1.64 - 0.23 * y * y), y, 0.084)
			var tip := Vector3(s * (1.22 - 0.31 * y * y), y * 1.11, 0.97)
			socket.curve(root, knuckle, tip, 0.42, Shell.SCALE, 0.12)
			socket.curve(tip - Vector3.BACK * 0.27, tip, tip + Vector3(-s * 0.27, -0.13, 0.37), 0.154, Shell.BONE)
	socket.fit(core)
	_ordnance(m)
	pose(0, false, 0, false)

func _growth(widow: bool) -> void:
	var shoulder := Shell.new()
	for i in 6:
		var root := Vector3(_side * 0.061, 0.031 - 0.027 * i, 0)
		var ridge := root + Vector3(_side * 0.13, 0.105 - 0.022 * i, -0.021)
		var tip := ridge + Vector3(_side * 0.069, 0.135 - 0.036 * i, -0.16 + 0.051 * i)
		shoulder.curve(root, ridge, tip, 0.089 - 0.005 * i, Shell.SCALE)
	shoulder.fit(Shell.attach(_rig, _arm))
	var hand := Shell.new()
	for i in 4:
		var palm := Vector3(_side * (0.03 * i - 0.019), -0.21, 0.073)
		var claw := palm + Vector3(_side * 0.009, -0.17, 0.075)
		hand.curve(palm, claw, claw + Vector3(-_side * 0.048, -0.126, 0.085 - 0.021 * i), 0.034, Shell.BONE)
	hand.fit(Shell.attach(_rig, _elbow))
	var back := Shell.attach(_rig, _spine)
	for s: int in [-1, 1]:
		var pivot := Node3D.new()
		back.add_child(pivot)
		pivot.position = Vector3(s * 0.094, 0.29, -0.098)
		_spurs.append(pivot)
		var quills := Shell.new()
		for i in 3:
			var root := Vector3(0, -0.088 * i, 0)
			var joint := root + Vector3(s * (0.311 + 0.092 * i), 0.505 - 0.124 * i, -0.19)
			if widow:
				quills.curve(root, (joint + root) * 0.5 + Vector3(0, -0.047, -0.12), joint, 0.068, Shell.SCALE, 0.042)
				quills.curve(joint, joint + Vector3(s * 0.13, -0.19, 0.16), joint + Vector3(s * 0.061, -0.48, 0.31), 0.064, Shell.BONE)
			else:
				var crest := root + Vector3(s * 0.245, 0.167 - i * 0.067, -0.18)
				quills.curve(root, crest, joint, 0.123 - 0.017 * i, Shell.SCALE)
		quills.fit(pivot)

func _ordnance(m: M) -> void:
	add_child(rock)
	rock.top_level = true
	rock.hide()
	m.at(rock)
	m.put(Vector3.ZERO, Vector3.ONE * 1.45, WARNING, M.GLOW, M.BALL)
	var debris := Shell.new()
	for i in 8:
		var axis := Vector3.UP.rotated(Vector3.RIGHT, i * 1.16).rotated(Vector3.UP, i * 2.4)
		debris.profile(Vector3.ZERO, axis, PackedVector2Array([
			Vector2(0, 0.27), Vector2(0.54, 0.57), Vector2(0.93, 0.43), Vector2(1.04 + 0.071 * sin(i), 0)
		]), 0x80695d, 0.0, 5)
	debris.fit(rock)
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
	_iris.set_shader_parameter("flare", 1.0)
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
	_figure.pose(delta * (0.73 if walking else 0.55), _figure.global_position + Vector3.BACK, walking)
	var step := _rig.get_bone_pose_rotation(_thigh).x if walking else 0.0
	var breath := sin(_time * 2.0 + _side)
	var lift := 0.0
	var draw := 0.0
	var throw_arm := 0.0
	if kick:
		lift = smoothstep(0.0, 0.66, charge) * (1.0 - smoothstep(0.75, 1.0, charge))
		_landing = smoothstep(0.85, 1.0, charge)
	else:
		_landing = move_toward(_landing, 0.0, delta * 2.5)
		draw = smoothstep(0.0, 0.27, charge) * (1.0 - smoothstep(0.28, 0.45, charge))
		throw_arm = smoothstep(0.27, 0.45, charge) * (1.0 - smoothstep(0.53, 1.0, charge))
	var lean := 0.13 + breath * 0.041 - 0.24 * draw + 0.27 * throw_arm - _recoil
	lean += 0.19 * _landing + 0.76 * _collapse
	_bend(_spine, Vector3.RIGHT, lean)
	_bend(_spine, Vector3.UP, _side * (-0.31 * draw + 0.17 * throw_arm))
	_bend(_spine, Vector3.BACK, -0.13 * lift)
	_bend(_head, Vector3.RIGHT, 0.31 - 0.52 * lean - _recoil + 0.42 * _collapse)
	_bend(_arm, Vector3.RIGHT, -0.21 - 2.36 * draw - 1.08 * throw_arm - _side * step)
	_bend(_elbow, Vector3.RIGHT, -0.34 - 0.91 * draw + 0.29 * throw_arm - 0.21 * lift)
	_bend(_arm, Vector3.BACK, _side * (0.19 + 0.24 * lift - 0.39 * throw_arm))
	_bend(_other_arm, Vector3.RIGHT, _side * step - 0.77 * draw + 0.37 * throw_arm - 0.43 * lift)
	_bend(_thigh, Vector3.RIGHT, -1.09 * lift - 0.67 * _collapse)
	_bend(_shin, Vector3.RIGHT, 1.18 * lift + 1.37 * _collapse)
	for i in 2:
		_spurs[i].rotation.z = (i * 2 - 1) * (0.04 * breath + 0.16 * draw - 0.2 * throw_arm - 0.14 * _landing)
	core.position.y = _height + 0.16 * sin(_time * 2.8) - 0.42 * _recoil
	core.scale = Vector3.ONE * (1.0 + 0.046 * sin(_time * 4) + _recoil * 0.48)
	core.light_color = _color.lerp(Color.WHITE, _recoil * 3)
	core.light_energy = 2.0 + charge * 3.8 + _recoil * 14
	_iris.set_shader_parameter("flare", maxf(_recoil * 3.0, 0.41 * charge))
	_wave.scale = Vector3.ONE * maxf(0.01, 1.0 - charge)
	rock.rotation = Vector3(_time * 4, _time * 6, 0)

func _bend(id: int, axis: Vector3, angle: float) -> void:
	_rig.set_bone_pose_rotation(id, Quaternion(axis, angle) * _rig.get_bone_pose_rotation(id))
