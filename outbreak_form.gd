extends Node3D

const M = preload("res://masonry.gd")
const Figure = preload("res://figure.gd")
const Worm = preload("res://worm.gd")
const Tissue = preload("res://worm_tissue.gd")
const ACID := 0xcaff39
const SPORE := 0xff8292
const INK := Color("27171a")
const FLESH := Color("9d5346")
const IVORY := Color("f5dab0")
const GRISTLE := Color("b89578")
const COLONIES := 16

var head := Node3D.new()
var spit: Node3D
var pools: Array[Node3D] = []
var growths: Array[Node3D] = []
var clouds: Array[Node3D] = []
var _light := OmniLight3D.new()
var _figure: Figure
var _limbs: Array[Node3D] = []
var _segments: Array[Node3D] = []
var _tissue := Tissue.new()
var _skin: Array[GeometryInstance3D] = []
var _flare := StandardMaterial3D.new()
var _flash := 0.0

func _joint(host: Node3D, pos := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	host.add_child(node)
	return node

func setup(wave: int, center: Vector3) -> void:
	add_child(head)
	head.position = center
	head.add_child(_light)
	_light.position.z = 0.84
	_light.omni_range = 3.8
	_light.light_color = [Color("d9ea85"), Color("ff9454"), Color("fd8b84")][wave - 1]
	if wave == 2:
		_worm()
	else:
		var m := M.new()
		if wave == 1:
			_porter(m)
		else:
			_plague(m)
		m.finish()
		m.free()
	_flare.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flare.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flare.albedo_color = Color(1.0, 0.82, 0.61, 0.72)
	_skin.assign(head.find_children("*", "GeometryInstance3D", true, false))

func flash() -> void:
	_flash = 0.09
	for piece in _skin:
		piece.material_overlay = _flare

func _porter(m: M) -> void:
	_figure = Figure.new(Figure.PORTER, true)
	head.add_child(_figure)
	_figure.position.y = -head.position.y
	_figure.visual.scale = Vector3(1.68, 1.43, 1.61)
	for mesh: MeshInstance3D in _figure.visual.find_children("*", "MeshInstance3D"):
		for i in mesh.mesh.get_surface_count():
			var skin: BaseMaterial3D = mesh.get_active_material(i).duplicate()
			skin.albedo_color = Color("92aea0")
			mesh.set_surface_override_material(i, skin)
	var sac := _joint(head, Vector3(-0.49, 0.24, -0.07))
	_limbs.append(sac)
	var bile := Color("c6da68")
	_tissue.grow([Vector4(0,-0.68,0,0.02), Vector4(0,-0.39,0,0.33), Vector4(-0.06,0.04,0,0.51), Vector4(0,0.47,-0.09,0.43), Vector4(0.1,0.64,-0.05,0.06)], INK, Color("97884a"), 0.94, 24)
	for i in 12:
		var turn := Basis(Vector3.UP, i * TAU / 12)
		var k := 0.06 * sin(i * 3.7)
		_tissue.grow([Vector4(0,-0.54,0.2,0.04), Vector4(0.05,-0.31,0.32,0.107), Vector4(k,0.1,0.42,0.18 + k), Vector4(0,0.44,0.34,0.1), Vector4(-0.11,0.6,0.12,0.02)], FLESH, bile, 0.83, 11, 0.57, turn)
		_tissue.grow([Vector4(0,-0.52,0.29,0.024), Vector4(0,-0.31,0.43,0.028), Vector4(k,0.08,0.56 + k,0.018), Vector4(0.07,0.42,0.42,0.011), Vector4(-0.01,0.54,0.32,0.003)], INK, FLESH, 1, 6, 0, turn)
	_tissue.attach(sac)
	var throat := _joint(head, Vector3(0,0.35,0.19))
	_limbs.append(throat)
	_tissue.grow([Vector4(0,0,-0.18,0.14), Vector4(0,0,0.06,0.21), Vector4(0,-0.05,0.19,0.11), Vector4(0,0,0.29,0.15)], INK, FLESH, 0.8, 18)
	_tissue.grow([Vector4(0,0,0.19,0.005), Vector4(0,0,0.27,0.11)], INK, bile, 0.83, 18, 1)
	_tissue.attach(throat)
	for side: int in [-1, 1]:
		for i in 3:
			var root := _joint(head, Vector3(side * 0.26, 0.18 - i * 0.22, -0.19))
			_limbs.append(root)
			var path: Array[Vector4] = []
			for j in 10:
				var p := Vector4(side * (0.19 * j - 0.014 * j * j), (0.27 - 0.088 * i) * j - 0.039 * j * j, 0.016 * j * j, 0.014 * (9.1 - j))
				path.append(p)
			_tissue.grow(path, FLESH, bile, 0.85, 10, 0.78)
			_tissue.attach(root)
	spit = _joint(self)
	spit.hide()
	m.at(spit)
	m.put(Vector3.ZERO, Vector3(0.45, 0.45, 0.66), ACID, M.GLOW, M.BALL)
	for i in 7:
		m.put(Vector3(0.14 * sin(i * 4.3), 0.13 * cos(i * 3.1), -0.23 - 0.1 * i), Vector3.ONE * (0.2 - 0.02 * i), 0x72fe1a, M.GLOW, M.BALL)
	for n in 2:
		var pool := _joint(self)
		pools.append(pool)
		pool.hide()
		m.at(pool)
		m.put(Vector3.ZERO, Vector3(2.64, 0.035, 2.64), 0x529f0b, M.GLOW, M.BALL)
		for i in 19:
			var p := Vector3(0.64 + 0.51 * sin(i * 1.73), 0.014, 0).rotated(Vector3.UP, i * 2.4)
			m.put(p, Vector3(0.53, 0.036, 0.51), 0x91ce0d, M.GLOW, M.BALL)
			m.put(p, Vector3(0.12, 0.13, 0.12), ACID, M.GLOW, M.BALL)

func _worm() -> void:
	_tissue.grow([Vector4(0,0,-0.81,0.41), Vector4(0,0,-0.56,0.69), Vector4(0,0,-0.48,0.57), Vector4(0,0,-0.32,0.66), Vector4(0,0,-0.16,0.73), Vector4(0,0,0.09,0.76), Vector4(0,0,0.38,0.69), Vector4(0,0,0.45,0.49)], INK, GRISTLE, 0.98, 36)
	_tissue.grow([Vector4(0,0,-0.31,0.002), Vector4(0,0,-0.2,0.24), Vector4(0,0,0.11,0.32), Vector4(0,0,0.21,0.3), Vector4(0,0,0.34,0.46), Vector4(0,0,0.45,0.49)], Color("090306"), FLESH, 0.98, 32)
	for i in 23:
		var turn := Basis(Vector3.BACK, TAU * i / 23)
		_tissue.grow([Vector4(0,0.41,0.32,0.057), Vector4(0,0.34,0.4,0.041), Vector4(0,0.19 + 0.05 * sin(i),0.38,0.003)], FLESH, IVORY, 0.75, 7, 0, turn)
	_tissue.attach(head)
	_tissue.grow([Vector4(0,-0.06,-0.39,0.13), Vector4(0,0,-0.15,0.26), Vector4(0,0.04,0.06,0.32), Vector4(0,0,0.28,0.24), Vector4(0,-0.12,0.44,0.1), Vector4(0,-0.18,0.46,0.015)], INK, FLESH, 0.58, 18)
	for i in range(-1, 2):
		var x := i * 0.135
		var length := 0.47 if i == 0 else 0.32
		_tissue.grow([Vector4(x,-0.06,0.21,0.074), Vector4(x,-0.13,0.36,0.08), Vector4(x,-0.24,0.48,0.056), Vector4(x * 0.84,-length,0.52,0.027), Vector4(x * 0.7,-length - 0.086,0.46,0.002)], Color("793e2a"), IVORY, 0.82, 10)
		_tissue.grow([Vector4(x,0.07,-0.23,0.052), Vector4(x,0.18,0.04,0.055), Vector4(x,0.12,0.23,0.032), Vector4(x,-0.01,0.38,0.01)], GRISTLE, FLESH, 0.58, 7, 0.27)
	var jaw := _tissue.finish()
	for i in 7:
		var turn := Basis(Vector3.BACK, TAU * i / 7)
		var joint := _joint(head, turn * Vector3(0, 0.57, 0.34))
		joint.basis = turn
		var hinge := _joint(joint)
		_limbs.append(hinge)
		_tissue.attach(hinge, jaw)
	_tissue.grow([Vector4(0,0,-0.56,0.29), Vector4(0,0,-0.35,0.53), Vector4(0,0,-0.21,0.6), Vector4(0,0,-0.11,0.62), Vector4(0,0,-0.06,0.55), Vector4(0,0,-0.01,0.59), Vector4(0,0,0.09,0.57), Vector4(0,0,0.19,0.49), Vector4(0,0,0.34,0.52), Vector4(0,0,0.55,0.35)], GRISTLE, Color("572e2b"), 0.92, 26)
	for side: int in [-1, 1]:
		for j in 4:
			var turn := Basis(Vector3.BACK, side * (0.36 + j * 0.43))
			_tissue.grow([Vector4(0,0.45,0.16,0.097), Vector4(0,0.58,0.08,0.079), Vector4(0,0.69,-0.05,0.04), Vector4(0,0.73,-0.26,0.003)], FLESH, IVORY, 0.77, 9, 1, turn)
	var section := _tissue.finish()
	for i in Worm.LENGTH:
		var segment := _joint(self)
		segment.hide()
		_segments.append(segment)
		_tissue.attach(segment, section)

func coil(spine: PackedVector3Array, barbs: float, time: float) -> void:
	_tissue.material.set_shader_parameter("heat", barbs)
	var previous := head.position
	for i in _segments.size():
		var piece := _segments[i]
		var point := spine[i]
		var direction := previous - point
		piece.visible = direction.length_squared() > 0.00001
		if not piece.visible:
			continue
		var size := Worm.girth(i)
		var bend := sin(time * 5.4 - i * 0.74)
		var pulse := 1.0 + 0.072 * sin(time * 8.5 - i * 1.15)
		var axis := direction.normalized()
		var up := Vector3.RIGHT if absf(axis.y) > 0.96 else Vector3.UP
		var turn := Basis.looking_at(axis, up, true)
		piece.position = point + turn.x * (bend * size * 0.105)
		piece.basis = turn * Basis(Vector3.BACK, bend * 0.23) * Basis.from_scale(Vector3(pulse, pulse, 1.15) * size)
		previous = point

func _plague(m: M) -> void:
	_tissue.grow([Vector4(0,0,-0.76,0.02), Vector4(0,0,-0.43,0.59), Vector4(0,0,-0.21,0.76), Vector4(0,0,0.24,0.64), Vector4(0,0,0.57,0.46), Vector4(0,0,0.71,0.31), Vector4(0,0,0.6,0.004)], INK, Color("cf604a"), 1.15, 24, 0.72)
	_tissue.attach(head)
	for i in 13:
		var turn := Basis(Vector3.BACK, i * TAU / 13)
		var petal := _joint(head, turn.y * 0.42)
		petal.basis = turn
		var leaf := _joint(petal)
		_limbs.append(leaf)
		var k := 0.18 * cos(i * 2.71)
		_tissue.grow([Vector4(0,-0.18,-0.21,0.11), Vector4(0,0.05,0.02,0.19), Vector4(0,0.36,0.14,0.24), Vector4(k,0.61,0.24,0.17), Vector4(k,0.85 + k,0.16,0.015)], INK, FLESH, 0.52, 14)
		for j in range(-2,3):
			var x := j * 0.077
			_tissue.grow([Vector4(0,-0.16,0.36,0.058), Vector4(x,0.14,0.26,0.052), Vector4(x,0.39,0.29,0.04), Vector4(k + x * 0.6,0.58,0.34,0.035), Vector4(k,0.83 + k,0.19,0.004)], FLESH, Color("ef997b"), 0.9, 7, 0.68)
		_tissue.attach(leaf)
	for i in 15:
		var turn := Basis(Vector3.BACK, TAU * i / 15)
		_tissue.grow([Vector4(0,0,0.11,0.18), Vector4(0,0.32,0.08,0.146), Vector4(0.082,0.49,0.09,0.086), Vector4(0,0.65,0,0.05), Vector4(0.14,0.88 + 0.15 * sin(i),0,0.004)], FLESH, INK, 0.73, 9, 0, turn)
		_tissue.grow([Vector4(0,0,0.31,0.051), Vector4(0,0.2,0.24,0.076), Vector4(0.07,0.46,0.17,0.041), Vector4(0,0.62,0.06,0.004)], Color("ff9076"), FLESH, 0.83, 8, 0.65, turn)
	var colony := _tissue.finish()
	for n in COLONIES + 1:
		var cloud := _joint(self)
		clouds.append(cloud)
		cloud.hide()
		m.at(cloud)
		for i in 52:
			var y := (i - 25.5) / 27.0
			var p := Vector3(sqrt(1.0 - y*y), y, 0).rotated(Vector3.UP, i * 2.4)
			m.put(p, Vector3.ONE * (0.032 + 0.045 * absf(sin(i))), SPORE if i % 3 else 0xffd5af, M.GLOW, M.BALL)
		if n == 0:
			continue
		var growth := _joint(self)
		growths.append(growth)
		growth.hide()
		_tissue.attach(growth, colony)

func pose(delta: float, time: float, moving: bool, charge: float) -> void:
	if _flash > 0:
		_flash -= delta
		if _flash <= 0:
			for piece in _skin:
				piece.material_overlay = null
	_light.light_energy = 0.75 + sin(time * 4.5) * 0.18 + charge * 3.5
	if _figure:
		_figure.pose(delta * (1.6 if moving else 1.0), _figure.global_position + head.basis.z, moving)
		_figure.visual.rotation.x = -charge * 0.14
		var breath := sin(time * 4.2)
		_limbs[0].scale = Vector3(1.0 + breath * 0.07, 1.0 - breath * 0.04, 1.0) * (1.0 + charge * 0.29)
		_limbs[0].rotation.z = 0.11 * sin(time * 3.1)
		_limbs[1].scale = Vector3(1.0, 1.0, 1.0 + 0.71 * charge)
		for i in range(2, _limbs.size()):
			_limbs[i].rotation.x = 0.26 * sin(time * 3.5 + i) - charge * 0.46
			_limbs[i].rotation.z = 0.13 * cos(time * 5.5 - 1.4 * i)
	elif not _segments.is_empty():
		for i in _limbs.size():
			_limbs[i].rotation.x = 0.09 * sin(time * 5.1 + i) + 0.16 - 1.05 * charge
	else:
		head.rotation.z = sin(time * 1.14) * 0.19
		for i in _limbs.size():
			_limbs[i].rotation.x = 0.48 * sin(time * 2.4 + i * 1.45) - charge * 0.91
			_limbs[i].rotation.z = 0.11 * cos(time * 3.1 - i)
