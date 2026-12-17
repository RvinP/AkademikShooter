extends Node3D

const Figure = preload("res://figure.gd")
const M = preload("res://masonry.gd")
const Shell = preload("res://boss_shell.gd")
const Body = preload("res://foundry_dead.gd")
const WARNING := 0xff351a

var core := OmniLight3D.new()
var warning := Node3D.new()
var rock := Node3D.new()
var _figure: Figure
var _body: Body
var _color: Color
var _height: float
var _side: int
var _recoil := 0.0
var _time := 0.0
var _collapse := 0.0
var _wave := Node3D.new()
var _iris: ShaderMaterial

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
	_body = Body.new(_figure, index, _side, Color("a0c6b8") if widow else Color("d2a695"), _color, true)
	add_child(core)
	core.position = Vector3(0, _height, 2.0)
	core.light_color = _color
	core.omni_range = 6.5 * global_basis.y.length()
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
	_body.pose(delta, _time, walking, charge, kick, _recoil, _collapse)
	core.position.y = _height + 0.16 * sin(_time * 2.8) - 0.42 * _recoil
	core.scale = Vector3.ONE * (1.0 + 0.046 * sin(_time * 4) + _recoil * 0.48)
	core.light_color = _color.lerp(Color.WHITE, _recoil * 3)
	core.light_energy = 2.0 + charge * 3.8 + _recoil * 14
	_iris.set_shader_parameter("flare", maxf(_recoil * 3.0, 0.41 * charge))
	_wave.scale = Vector3.ONE * maxf(0.01, 1.0 - charge)
	rock.rotation = Vector3(_time * 4, _time * 6, 0)
