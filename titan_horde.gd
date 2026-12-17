extends Node3D

const Figure = preload("res://figure.gd")
const M = preload("res://masonry.gd")
const CHAR := 0x271c1e
const RUST := 0x8c4c35
const FIRE := 0xff4216
const FORMS := [
	{title = "Pogorzelec", actor = Figure.PORTER, skin = Color("b68776"), width = 1.36, glow = 0xff5519},
	{title = "Żużelnica", actor = Figure.CLEANER, skin = Color("a0a698"), width = 1.15, glow = 0xffac37},
	{title = "Hutnik", actor = Figure.REGULAR, skin = Color("af7969"), width = 1.48, glow = 0xff3021},
	{title = "Zgliszczarz", actor = Figure.STUDENT, skin = Color("948b83"), width = 1.24, glow = 0xff7518}
]

var core := Node3D.new()
var warning := Node3D.new()
var rock := Node3D.new()
var _wave := Node3D.new()
var _actor: Figure
var _rig: Skeleton3D
var _arm: int
var _leg: int
var _spine: int
var _side: int
var _time: float
var _recoil := 0.0
var _fall := 0.0

func setup(index: int, m: M) -> void:
	var form: Dictionary = FORMS[index % FORMS.size()]
	name = "%s %d" % [form.title, index + 1]
	_side = 1 if index % 3 == 0 else -1
	_time = index * 1.73
	_actor = Figure.new(form.actor, true)
	add_child(_actor)
	_actor.scale = Vector3.ONE * ((7.4 + (index * 7 % 13) * 0.28) / _actor.height)
	_actor.visual.scale = Vector3(form.width, 1, 1.22)
	_actor.shadow.scale.x = form.width
	for mesh: MeshInstance3D in _actor.visual.find_children("*", "MeshInstance3D"):
		var skin: BaseMaterial3D = mesh.get_active_material(0).duplicate()
		skin.albedo_color = form.skin
		skin.roughness = 0.88
		mesh.material_override = skin
		mesh.lod_bias = 0.4
	_rig = _actor.visual.find_children("*", "Skeleton3D")[0]
	_spine = _rig.find_bone("Spine")
	_arm = _rig.find_bone(("LeftUpperArm" if _side > 0 else "RightUpperArm") if Figure.hero else ("ArmL" if _side > 0 else "ArmR"))
	_leg = _rig.find_bone("RightUpperLeg" if Figure.hero else "LegR")
	_rig.set_bone_pose_scale(_arm, Vector3(1.46, 1.22, 1.39))
	_rig.add_child(core)
	_furnace(m, form.glow, index)
	_ordnance(m)
	pose(fmod(_time, 1.0), false, 0, false)

func _furnace(m: M, glow: int, index: int) -> void:
	var mask := BoneAttachment3D.new()
	_rig.add_child(mask)
	mask.bone_idx = _rig.find_bone("Head")
	m.at(mask, Vector3(0, 0.092, 0.09))
	m.put(Vector3.ZERO, Vector3(0.31, 0.33, 0.26), CHAR, M.COPPER, M.BALL)
	for s: int in [-1, 1]:
		var tilt := Basis(Vector3.BACK, s * 0.31)
		m.put(Vector3(0.056 * s, 0.014, 0.12), Vector3(0.11, 0.024, 0.023), glow, M.GLOW, M.BALL, tilt)
		for i in 3:
			var jaw := Vector3((0.022 + 0.034 * i) * s, -0.084, 0.123 - 0.012 * i)
			m.put(jaw, Vector3(0.027, 0.13 - 0.017 * i, 0.037), RUST, M.COPPER, M.BOX, tilt)
		for i in 2 + index % 3:
			var start := Vector3(s * 0.096, 0.08 - i * 0.029, 0.015)
			var tip := start + Vector3(s * (0.054 + i * 0.037), 0.145 + 0.077 * sin(i * 5 + index), -0.102)
			m.beam(start, tip, 0.031, RUST)
	m.at(core)
	m.put(Vector3.FORWARD * 0.067, Vector3(0.52, 0.5, 0.3), CHAR, M.COPPER, M.BALL)
	m.put(Vector3.ZERO, Vector3(0.39, 0.43, 0.23), glow, M.GLOW, M.BALL)
	m.put(Vector3.BACK * 0.091, Vector3(0.16, 0.29, 0.087), 0xffedac, M.GLOW, M.BALL)
	for s: int in [-1, 1]:
		for i in 4:
			var rib := Vector3(s * (0.176 - i * 0.011), 0.147 - i * 0.095, 0.068)
			m.beam(rib, rib + Vector3(s * 0.092, 0.056, -0.216), 0.045, RUST)
			m.beam(rib, rib + Vector3(-s * 0.072, -0.05, 0.024), 0.036, CHAR)

func _ordnance(m: M) -> void:
	add_child(rock)
	rock.top_level = true
	rock.hide()
	m.at(rock)
	m.put(Vector3.ZERO, Vector3.ONE * 1.15, FIRE, M.GLOW, M.BALL)
	for i in 5:
		var turn := Basis(Vector3.UP, i * 2.4) * Basis(Vector3.RIGHT, i * 1.2)
		m.put(turn.y * 0.39, Vector3(0.78, 0.49, 0.65), CHAR, M.STONE, M.BOX, turn)
	add_child(warning)
	warning.top_level = true
	warning.hide()
	warning.add_child(_wave)
	for host in [warning, _wave]:
		m.at(host)
		for i in 24:
			var radial := Vector3.BACK.rotated(Vector3.UP, TAU * i / 24)
			m.beam(radial, radial.rotated(Vector3.UP, TAU / 24), 0.045, FIRE if host == warning else 0xffca57, M.GLOW)
			if i % 3 == 0 and host == warning:
				m.beam(radial, radial * 0.75, 0.045, FIRE, M.GLOW)

func recoil(dead: bool) -> void:
	_recoil = 0.29
	if dead:
		core.hide()
		warning.hide()
		rock.hide()
		_actor.stun = 1.0
		_actor.shadow.hide()

func pose(delta: float, walking: bool, charge: float, kick: bool) -> void:
	_time += delta
	_recoil = maxf(0, _recoil - delta)
	if not core.visible:
		_fall = minf(1, _fall + delta * 1.3)
		_actor.position.y = -12.0 * _fall * _fall
		_actor.rotation.z = _side * _fall
		visible = _fall < 1
	_actor.pose(delta * 0.72, _actor.global_position + Vector3.BACK, walking)
	var swing := charge if kick else sin(charge * PI)
	var lean := 0.11 + 0.042 * sin(_time * 2) - 0.21 * swing - _recoil
	_rig.set_bone_pose_rotation(_spine, Quaternion(Vector3.RIGHT, lean) * _rig.get_bone_pose_rotation(_spine))
	var limb := _leg if kick else _arm
	var bend := -1.2 * swing if kick else -0.23 - 2.14 * swing
	_rig.set_bone_pose_rotation(limb, Quaternion(Vector3.RIGHT, bend) * _rig.get_bone_pose_rotation(limb))
	core.transform = _rig.get_bone_global_pose(_spine).translated_local(Vector3(0, _actor.height * 0.09, 0.21))
	core.scale = Vector3.ONE * (1.0 + 0.054 * sin(_time * 5) + charge * 0.2 + _recoil * 0.8)
	if warning.visible:
		_wave.scale = Vector3.ONE * maxf(0.01, 1.0 - charge)
		rock.rotation = Vector3(_time * 4, _time * 6, 0)
