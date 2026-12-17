extends Node3D

const M = preload("res://masonry.gd")
const Figure = preload("res://figure.gd")
const ACID := 0xcaff39
const SPORE := 0xff66b0
const INK := 0x210f23
const FLESH := 0x83243c
const IVORY := 0xffdea6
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
var _trail := PackedVector3Array()
var _last := 0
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
	_light.light_color = [Color("caff39"), Color("ff4127"), Color("ff66b0")][wave - 1]
	var m := M.new()
	match wave:
		1: _porter(m)
		2: _worm(m)
		3: _plague(m)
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
	m.at(sac)
	m.put(Vector3.ZERO, Vector3(0.94, 1.23, 0.98), 0x39402a, M.COPPER, M.BALL)
	for i in 23:
		var y := (i - 11) / 12.0
		var p := Vector3(sqrt(1.0 - y*y), y, 0).rotated(Vector3.UP, i * 2.4) * Vector3(0.44, 0.55, 0.47)
		var size := 0.17 + 0.13 * absf(sin(i * 3.7))
		m.put(p, Vector3.ONE * size, 0x707f20, M.COPPER, M.BALL)
		m.put(p * 1.14, Vector3.ONE * size * 0.65, ACID, M.GLOW, M.BALL)
	m.at(head)
	m.put(Vector3(0, 0.36, 0.28), Vector3(0.38, 0.36, 0.36), INK, M.COPPER, M.BALL)
	m.put(Vector3(0, 0.35, 0.42), Vector3(0.22, 0.23, 0.13), ACID, M.GLOW, M.BALL)
	for side in [-1, 1]:
		for i in 3:
			var root := _joint(head, Vector3(side * 0.26, 0.18 - i * 0.22, -0.19))
			_limbs.append(root)
			m.at(root)
			var a := Vector3.ZERO
			for j in range(1, 8):
				var b := Vector3(side * (0.18 * j - 0.014 * j * j), (0.28 - 0.095 * i) * j - 0.041 * j * j, 0.019 * j * j)
				m.beam(a, b, 0.155 - j * 0.015, FLESH)
				m.put(b, Vector3.ONE * (0.19 - j * 0.014), ACID if j == 7 else INK, M.GLOW if j == 7 else M.COPPER, M.BALL)
				a = b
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

func _worm(m: M) -> void:
	m.at(head)
	m.put(Vector3.ZERO, Vector3(1.51, 1.54, 1.39), FLESH, M.COPPER, M.BALL)
	m.put(Vector3.BACK * 0.44, Vector3(1.39, 1.39, 0.55), INK, M.COPPER, M.BALL)
	for i in 10:
		var turn := Basis(Vector3.BACK, TAU * i / 10)
		var jaw := _joint(head, turn * Vector3(0, 0.54, 0.44))
		jaw.basis = turn
		var hinge := _joint(jaw)
		_limbs.append(hinge)
		m.at(hinge)
		m.put(Vector3(0, 0, 0.13), Vector3(0.39, 0.38, 0.61), 0x642231, M.COPPER, M.BALL)
		m.put(Vector3(0, -0.19, 0.4), Vector3(0.28, 0.71, 0.29), IVORY, M.STONE, M.SPIRE, Basis(Vector3.RIGHT, 2.72))
		m.put(Vector3(0, 0.14, 0.28), Vector3(0.11, 0.12, 0.19), 0xff431d, M.GLOW, M.BALL)
	m.at(head)
	m.put(Vector3.BACK * 0.68, Vector3(0.56, 0.56, 0.24), 0xff491b, M.GLOW, M.BALL)
	m.put(Vector3.BACK * 0.78, Vector3(0.09, 0.39, 0.1), INK, M.STONE, M.BALL)
	_trail.resize(64)
	_trail.fill(head.position)
	for i in 15:
		var segment := _joint(self)
		segment.hide()
		_segments.append(segment)
		m.at(segment)
		m.put(Vector3.ZERO, Vector3(1.15, 1.15, 0.83), 0x562031, M.COPPER, M.BALL)
		m.put(Vector3.BACK * 0.08, Vector3(1.21, 1.21, 0.43), 0x9a3a3f if i in [3, 4, 5] else INK, M.COPPER, M.BALL)
		for side in [-1, 1]:
			m.put(Vector3(side * 0.53, 0.16, 0.01), Vector3(0.14, 0.13, 0.27), 0xff5620, M.GLOW, M.BALL)
			m.put(Vector3(side * 0.48, 0.39, -0.14), Vector3(0.16, 0.49, 0.16), IVORY, M.STONE, M.SPIRE, Basis(Vector3.BACK, -side * 0.83) * Basis(Vector3.RIGHT, -0.61))

func _trail_body(time: float) -> void:
	var p := head.position
	if p.distance_squared_to(_trail[_last]) >= 0.0144:
		_last = (_last + 1) % _trail.size()
		_trail[_last] = p
	var previous := p
	var j := 0
	for i in _segments.size():
		var piece := _segments[i]
		var size := 1.0 - 0.72 * pow(i / 14.0, 2)
		var gap := 0.43 * size
		while j < _trail.size():
			var next := _trail[_last - j]
			var length := p.distance_to(next)
			if length > gap:
				p = p.move_toward(next, gap)
				break
			gap -= length
			p = next
			j += 1
		if j == _trail.size():
			break
		piece.show()
		piece.position = p - Vector3.UP * minf(i * 0.085, 0.41 + 0.2 * (1.0 - size))
		piece.position.y += 0.06 * sin(time * 7.0 - i)
		if Vector2(previous.x - p.x, previous.z - p.z).length_squared() > 0.00001:
			piece.look_at(previous, Vector3.UP, true)
		piece.scale = Vector3.ONE * size
		previous = piece.position

func _plague(m: M) -> void:
	m.at(head)
	m.put(Vector3.ZERO, Vector3(1.51, 1.62, 1.39), INK, M.COPPER, M.BALL)
	m.put(Vector3.BACK * 0.46, Vector3(1.21, 1.16, 0.71), SPORE, M.GLOW, M.BALL)
	m.put(Vector3.BACK * 0.71, Vector3(0.41, 0.91, 0.35), INK, M.COPPER, M.BALL)
	for i in 12:
		var turn := Basis(Vector3.BACK, i * TAU / 12)
		var petal := _joint(head, turn.y * 0.46)
		petal.basis = turn
		var leaf := _joint(petal)
		_limbs.append(leaf)
		m.at(leaf)
		m.put(Vector3(0, 0.35, 0), Vector3(0.42, 0.99, 0.34), 0x541339, M.COPPER, M.BALL)
		m.put(Vector3(0, 0.64, 0.09), Vector3(0.31, 0.77, 0.23), 0xa82d62, M.COPPER, M.SPIRE)
		m.put(Vector3(0, 0.69, 0.18), Vector3(0.14, 0.21, 0.13), SPORE, M.GLOW, M.BALL)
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
		m.at(growth)
		m.put(Vector3.ZERO, Vector3(1.26, 1.52, 0.16), INK, M.COPPER, M.BALL)
		for i in 11:
			var turn := Basis(Vector3.BACK, TAU * i / 11)
			var end := turn * Vector3(0, 0.75 + 0.23 * sin(7 * i), 0.012)
			m.beam(Vector3.ZERO, end, 0.055, 0x691735)
			m.put(end * 0.6, Vector3(0.23, 0.49, 0.27), FLESH, M.COPPER, M.BALL, turn)
			m.put(end * 0.6 + Vector3.BACK * 0.11, Vector3.ONE * 0.12, SPORE, M.GLOW, M.BALL)
		m.put(Vector3.BACK * 0.13, Vector3(0.53, 0.62, 0.31), SPORE, M.GLOW, M.BALL)

func pose(delta: float, time: float, moving: bool, charge: float) -> void:
	if _flash > 0:
		_flash -= delta
		if _flash <= 0:
			for piece in _skin:
				piece.material_overlay = null
	_light.light_energy = 1.35 + sin(time * 4.5) * 0.36 + charge * 4.1
	if _figure:
		_figure.pose(delta * (1.6 if moving else 1.0), _figure.global_position + head.basis.z, moving)
		_limbs[0].scale = Vector3.ONE * (1.0 + 0.06 * sin(time * 6.0) + charge * 0.33)
		for i in range(1, _limbs.size()):
			_limbs[i].rotation.x = 0.23 * sin(time * 4.1 + i) - charge * 0.44
	elif not _segments.is_empty():
		_trail_body(time)
		for i in _limbs.size():
			_limbs[i].rotation.x = 0.14 * sin(time * 7.0 + i) - 0.97 * charge
	else:
		head.rotation.z = time * 0.42
		for i in _limbs.size():
			_limbs[i].rotation.x = 0.48 * sin(time * 3.0 + i * 1.55) - charge * 0.87
