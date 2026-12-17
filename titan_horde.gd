extends Node3D

const Figure = preload("res://figure.gd")
const M = preload("res://masonry.gd")
const Body = preload("res://foundry_dead.gd")
const Shell = preload("res://boss_shell.gd")
const CHAR := 0x271c1e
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
var _body: Body
var _side: int
var _time: float
var _recoil := 0.0
var _fall := 0.0
var _iris: ShaderMaterial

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
	var glow := Color.hex((form.glow << 8) | 255)
	_body = Body.new(_actor, index, _side, form.skin, glow)
	_body.rig.add_child(core)
	_furnace(m, glow)
	_ordnance(m)
	pose(fmod(_time, 1.0), false, 0, false)

func _furnace(m: M, glow: Color) -> void:
	_body.socket(core)
	m.at(core)
	m.put(Vector3.FORWARD * 0.067, Vector3(0.52, 0.5, 0.3), CHAR, M.COPPER, M.BALL)
	var eye := MeshInstance3D.new()
	core.add_child(eye)
	eye.scale = Vector3(0.39, 0.43, 0.23)
	_iris = Shell.new().iris(eye, glow)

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
	_body.pose(delta, _time, walking, charge, kick, _recoil, _fall)
	core.transform = _body.rig.get_bone_global_pose(_body.spine).translated_local(Vector3(0, _actor.height * 0.09, 0.21))
	core.scale = Vector3.ONE * (1.0 + 0.054 * sin(_time * 5) + charge * 0.2 + _recoil * 0.8)
	_iris.set_shader_parameter("flare", maxf(_recoil * 3.0, charge * 0.48))
	if warning.visible:
		_wave.scale = Vector3.ONE * maxf(0.01, 1.0 - charge)
		rock.rotation = Vector3(_time * 4, _time * 6, 0)
