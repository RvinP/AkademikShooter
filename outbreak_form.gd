extends Node3D

const M = preload("res://masonry.gd")
const Butcher = preload("res://butcher.gd")
const Worm = preload("res://worm.gd")
const Tissue = preload("res://worm_tissue.gd")
const ACID := 0xcaff39
const INK := Color("27171a")
const FLESH := Color("9d5346")
const IVORY := Color("f5dab0")
const GRISTLE := Color("b89578")
const COLONIES := 16

var head := Node3D.new()
var spit: Node3D
var pools: Array[Node3D] = []
var growths: Array[Node3D] = []
var lashes: Array[Node3D] = []
var butcher: Butcher
var _light := OmniLight3D.new()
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
	_light.light_color = [Color("ffd4aa"), Color("ff9454"), Color("fd8b84")][wave - 1]
	match wave:
		1:
			_light.position = Vector3(-0.49, 0.96, 1.51)
			butcher = Butcher.new(head, _tissue.material.get_shader_parameter("grain"))
			_acid()
		2: _worm()
		3: _plague()
	_flare.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flare.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flare.albedo_color = Color(1.0, 0.82, 0.61, 0.72)
	_skin.assign(head.find_children("*", "GeometryInstance3D", true, false))

func flash() -> void:
	_flash = 0.09
	for piece in _skin:
		piece.material_overlay = _flare

func _acid() -> void:
	var m := M.new()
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
	m.finish()
	m.free()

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

func _colony() -> ArrayMesh:
	_tissue.grow([Vector4(0,0,-0.28,0.83), Vector4(0,0,0.01,0.9), Vector4(0,-0.06,0.16,0.73), Vector4(0,-0.15,0.34,0.48), Vector4(0,-0.19,0.46,0.05)], INK, Color("a02925"), 1.22, 38)
	for i in 12:
		var turn := Basis(Vector3.BACK, i * TAU / 12)
		var k := 0.13 * sin(i * 3.6)
		var length := 1.15 + k
		_tissue.grow([Vector4(k,length,-0.09,0.035), Vector4(0,0.77,0.02,0.14), Vector4(k,0.52,0.15,0.23 + 0.33 * k), Vector4(0,0.33,0.29,0.17), Vector4(0.09,0.26,0.49,0.11), Vector4(0.03,0.16,0.51,0.02)], Color("49111d"), Color("ed6656"), 0.91, 16, 0.38, turn)
		for j in range(-2,3):
			var x := j * 0.044
			_tissue.grow([Vector4(k,0.95,0.055,0.004), Vector4(x * 0.65,0.71,0.166,0.018), Vector4(k + x,0.51,0.35 + k * 0.33,0.031), Vector4(x,0.32,0.46,0.026), Vector4(0.09 + x * 0.62,0.24,0.58,0.016), Vector4(0.03,0.16,0.51,0.003)], Color("751220"), Color("ffac8c"), 0.77, 7, 0.38, turn)
		_tissue.grow([Vector4(0.11,0.17,0.56,0.031), Vector4(-0.07,0.32,0.48,0.038), Vector4(k + 0.04,0.56,0.36,0.027), Vector4(-0.12,0.76,0.15,0.018), Vector4(0.16,length,0,0.009)], Color("471326"), Color("ae3333"), 1, 8, 0, turn)
		_tissue.grow([Vector4(0,0.63,0.27,0.025), Vector4(0.16,0.79,0.11,0.021), Vector4(0.12,0.91,0.05,0.022), Vector4(0.35,1.05,0,0.002)], Color("882426"), INK, 1, 8, 0, turn)
		if i % 2:
			_tissue.grow([Vector4(-0.08,0.34,0.39,0.069), Vector4(-0.04,0.27,0.56,0.057), Vector4(0,0.21,0.69,0.028), Vector4(0.02,0.11,0.71,0.002)], FLESH, IVORY, 0.85, 10, 0.4, turn)
	return _tissue.finish()

func _lashes() -> void:
	_tissue.grow([Vector4(0,0,0,0.19), Vector4(0,0,0.24,0.16), Vector4(0.08,0,0.47,0.14), Vector4(-0.06,0,0.78,0.073), Vector4(0,0,1.0,0.052)], INK, Color("b33d38"), 1.0, 14)
	for i in 6:
		var turn := Basis(Vector3.BACK, i * TAU / 6)
		_tissue.grow([Vector4(0,0.12,0.02,0.046), Vector4(0.1,0.1,0.24,0.05), Vector4(0.08,0.09,0.44,0.039), Vector4(-0.05,0.065,0.71,0.025), Vector4(0,0.054,0.99,0.017)], FLESH, Color("ffab86"), 0.82, 9, 0.62, turn)
	var cord := _tissue.finish()
	for i in 3:
		var turn := Basis(Vector3.BACK, i * TAU / 3)
		_tissue.grow([Vector4(0,0,-0.32,0.056), Vector4(0,0.09,-0.24,0.086), Vector4(0,0.14,-0.17,0.078), Vector4(0.05,0.17,-0.09,0.048), Vector4(0.07,0.09,-0.03,0.03), Vector4(0.01,0,0,0.003)], Color("a42e1e"), IVORY, 0.83, 11, 0.86, turn)
	var barb := _tissue.finish()
	for i in COLONIES + 1:
		var lash := _joint(self)
		lashes.append(lash)
		lash.hide()
		_tissue.attach(lash, cord)
		_tissue.attach(lash, barb)

func lash(index: int, source: Vector3, axis: Vector3, length: float, coil_angle: float) -> Vector3:
	var node := lashes[index]
	var barb := node.get_child(1) as Node3D
	var previous := barb.global_position if node.visible else source
	node.show()
	node.position = source
	node.basis = Basis.looking_at(axis, Vector3.RIGHT if absf(axis.y) > 0.98 else Vector3.UP, true) * Basis(Vector3.BACK, coil_angle)
	node.get_child(0).scale.z = length - 0.19
	barb.position.z = length
	return previous

func _plague() -> void:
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
	_lashes()
	var colony := _colony()
	for n in COLONIES:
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
	if butcher:
		butcher.pose(delta, time, moving, head.position, charge)
		_light.light_color = Color("ffd4aa").lerp(Color("caff39"), charge)
		_light.light_energy += 0.43 + butcher.lift * 1.52
	elif not _segments.is_empty():
		for i in _limbs.size():
			_limbs[i].rotation.x = 0.09 * sin(time * 5.1 + i) + 0.16 - 1.05 * charge
	else:
		head.rotation.z = sin(time * 1.14) * 0.19
		for i in _limbs.size():
			_limbs[i].rotation.x = 0.48 * sin(time * 2.4 + i * 1.45) - charge * 0.91
			_limbs[i].rotation.z = 0.11 * cos(time * 3.1 - i)
