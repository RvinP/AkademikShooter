extends Node3D

const Figure = preload("res://figure.gd")
const M = preload("res://masonry.gd")
const IRON := 0x251e2b
const BONE := 0xe7b590
const RUST := 0x86382b
const BRONZE := 0xaa642b
const CHITIN := 0x52253d
const FORMS := {
	4: {actor = Figure.REGULAR, size = Vector3(2.72, 1.49, 2.06), glow = 0xff4928, skin = Color("9c675b")},
	5: {actor = Figure.PORTER, size = Vector3(1.86, 1.5, 1.63), glow = 0xffbf39, skin = Color("7a9389")},
	6: {actor = Figure.CLEANER, size = Vector3(1.55, 1.64, 1.46), glow = 0xff408e, skin = Color("996581")}
}

var eye := MeshInstance3D.new()
var tint: Color
var _wave: int
var _actor: Figure
var _torso := Node3D.new()
var _joints: Array[Node3D] = []
var _glow: int
var _iris := StandardMaterial3D.new()
var _light := OmniLight3D.new()
var _time := 0.0
var _hit := 0.0

func setup(wave: int) -> void:
	_wave = wave
	var form: Dictionary = FORMS[wave]
	_glow = form.glow
	tint = Color.hex((_glow << 8) | 255)
	_actor = Figure.new(form.actor, true)
	_actor.name = Figure.CAST[form.actor].label
	add_child(_actor)
	_actor.visual.scale = form.size
	_actor.shadow.scale = form.size
	for mesh: MeshInstance3D in _actor.visual.find_children("*", "MeshInstance3D"):
		var skin: BaseMaterial3D = mesh.get_active_material(0).duplicate()
		skin.albedo_color = form.skin
		mesh.material_override = skin
	add_child(_torso)
	var m := M.new()
	_mask(m)
	match wave:
		4: _armor(m)
		5: _belfry(m)
		6: _growth(m)
	m.finish()
	m.free()
	_iris.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye.mesh = SphereMesh.new()
	eye.material_override = _iris
	eye.scale = Vector3(0.54, 0.39, 0.21)
	_light.omni_range = 3.8
	_light.position.z = 0.42
	eye.add_child(_light)
	pose(0.0, false, 0.0, 0.0, false)

func _mask(m: M) -> void:
	var rig: Skeleton3D = _actor.visual.find_children("*", "Skeleton3D")[0]
	var mask := BoneAttachment3D.new()
	rig.add_child(mask)
	mask.bone_idx = rig.find_bone("Head")
	m.at(mask, Vector3(0, 0.096, 0.1))
	m.put(Vector3.ZERO, Vector3(0.33, 0.29, 0.23), IRON, M.COPPER, M.BALL)
	for s: int in [-1, 1]:
		m.put(Vector3(s * 0.067, 0.018, 0.106), Vector3(0.115, 0.034, 0.042), _glow, M.GLOW, M.BALL, Basis(Vector3.BACK, s * 0.38))
		for i in 3:
			var root := Vector3(s * (0.022 + 0.035 * i), -0.084, 0.093 - i * 0.009)
			m.put(root, Vector3(0.035, 0.11 + 0.037 * i, 0.036), BONE if _wave != 5 else BRONZE, M.COPPER, M.SPIRE, Basis(Vector3.BACK, PI + s * 0.11))
		if _wave == 6:
			for i in 3:
				var turn := Basis(Vector3.BACK, -s * (0.18 + i * 0.39))
				m.put(turn.y * 0.22, Vector3(0.079, 0.34 - i * 0.05, 0.085), CHITIN, M.COPPER, M.SPIRE, turn)
				m.put(turn.y * 0.134 + Vector3.BACK * 0.034, Vector3.ONE * 0.048, _glow, M.GLOW, M.BALL)

func _heart(m: M, host: Node3D, at: Vector3, metal: int) -> void:
	m.at(host, at)
	m.disc(Vector3.FORWARD * 0.09, 0.86, 0.24, metal)
	m.disc(Vector3.ZERO, 0.73, 0.07, IRON)
	for i in 12:
		var turn := Basis(Vector3.BACK, i * PI / 6)
		m.put(turn.y * 0.374 + Vector3.BACK * 0.04, Vector3(0.053, 0.083, 0.04), _glow, M.GLOW, M.BALL, turn)
	m.put(Vector3.BACK * 0.158, Vector3(0.071, 0.342, 0.045), IRON, M.COPPER, M.BALL)
	host.add_child(eye)
	eye.position = at + Vector3.BACK * 0.055

func _joint(at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	_torso.add_child(pivot)
	pivot.position = at
	_joints.append(pivot)
	return pivot

func _armor(m: M) -> void:
	m.at(_torso)
	m.put(Vector3(0, 0.04, 0.12), Vector3(1.61, 1.21, 1.19), IRON, M.COPPER, M.BALL)
	for s: int in [-1, 1]:
		var plate := _joint(Vector3(s * 0.72, 0.31, 0))
		m.at(plate)
		for i in 3:
			var center := Vector3(0.12 * s * i, 0.14 - i * 0.2, 0.035 * i)
			var turn := Basis(Vector3.BACK, -s * 0.3)
			m.put(center, Vector3(0.95, 0.53, 1.03), RUST if i == 0 else IRON, M.COPPER, M.BALL, turn)
			m.put(center + Vector3.DOWN * 0.071, Vector3(1.01, 0.14, 1.075), BRONZE, M.COPPER, M.DRUM, turn)
			var horn := Vector3(s * (0.27 + 0.107 * i), 0.16 - 0.061 * i, 0.11 + 0.12 * i)
			m.put(horn, Vector3(0.22, 0.95 - 0.08 * i, 0.24), BONE, M.STONE, M.SPIRE, Basis(Vector3.BACK, -s * (0.65 + 0.31 * i)))
			m.put(Vector3(s * 0.04, -0.29 + 0.144 * i, 0.546), Vector3(0.48, 0.045, 0.041), _glow, M.GLOW, M.BOX, turn)
		m.put(Vector3(s * 0.18, -0.59, 0.16), Vector3(0.59, 0.86, 0.65), RUST, M.COPPER, M.BALL)
		m.put(Vector3(s * 0.18, -0.84, 0.32), Vector3(0.74, 0.72, 0.82), IRON, M.COPPER, M.BALL)
		for i in 4:
			m.put(Vector3(s * (0.14 * i - 0.03), -1.02, 0.58), Vector3(0.127, 0.53, 0.14), BONE, M.STONE, M.SPIRE, Basis(Vector3.RIGHT, PI - 0.5))
	_heart(m, _torso, Vector3(0, 0, 0.73), RUST)

func _belfry(m: M) -> void:
	m.at(_torso)
	m.put(Vector3(0, 0.67, 0.39), Vector3(2.09, 0.18, 0.27), IRON, M.COPPER)
	for s: int in [-1, 1]:
		m.beam(Vector3(s * 0.46, -0.69, -0.12), Vector3(s * 0.91, 0.66, 0.39), 0.16, BRONZE)
		m.put(Vector3(s * 0.89, 0.97, 0.4), Vector3(0.24, 0.56, 0.23), M.GOLD, M.COPPER, M.SPIRE)
	var bell := _joint(Vector3(0, 0.63, 0.45))
	m.at(bell)
	m.put(Vector3(0, -0.47, 0), Vector3(1.08, 0.97, 1.08), BRONZE, M.COPPER, M.BALL)
	for i in 10:
		var diameter := 1.06 + 0.44 * pow(i / 9.0, 3.0)
		m.put(Vector3(0, -0.49 - 0.074 * i, 0), Vector3(diameter, 0.082, diameter), M.GOLD if i in [0, 7, 9] else BRONZE, M.COPPER, M.DRUM)
	m.put(Vector3(0, -1.19, 0), Vector3(1.31, 0.041, 1.31), _glow, M.GLOW, M.DRUM)
	m.put(Vector3(0, -1.31, 0), Vector3.ONE * 0.37, IRON, M.COPPER, M.BALL)
	_heart(m, bell, Vector3(0, -0.64, 0.57), M.GOLD)
	for s: int in [-1, 1]:
		m.at(_joint(Vector3(s * 0.88, 0.48, 0.51)))
		m.disc(Vector3.ZERO, 0.72, 0.16, IRON)
		m.disc(Vector3.BACK * 0.09, 0.52, 0.05, BRONZE)
		m.disc(Vector3.BACK * 0.13, 0.18, 0.07, _glow, M.GLOW)
		for i in 12:
			var turn := Basis(Vector3.BACK, TAU * i / 12)
			m.put(turn.y * 0.36, Vector3(0.116, 0.15, 0.135), BRONZE, M.COPPER, M.BOX, turn)
			m.put(turn.y * 0.19 + Vector3.BACK * 0.12, Vector3.ONE * 0.054, IRON, M.COPPER, M.BALL)

func _growth(m: M) -> void:
	m.at(_torso)
	m.put(Vector3(0, -0.4, -0.45), Vector3(1.28, 1.3, 1.74), CHITIN, M.COPPER, M.BALL)
	for i in 4:
		for s: int in [-1, 1]:
			var pivot := _joint(Vector3(s * 0.28, 0.39 - i * 0.22, -0.14))
			var knee := Vector3(s * (0.72 + 0.26 * i), 1.13 - 0.3 * i, -0.29 + 0.16 * i)
			var claw := knee + Vector3(s * (0.6 - i * 0.28), -0.89 - i * 0.24, 0.55)
			m.at(pivot)
			m.beam(Vector3.ZERO, knee, 0.114, CHITIN)
			m.beam(Vector3.ZERO, knee * 0.73 + Vector3.BACK * 0.07, 0.028, _glow, M.GLOW)
			m.put(knee, Vector3.ONE * 0.255, IRON, M.COPPER, M.BALL)
			m.put(knee + Vector3.BACK * 0.088, Vector3.ONE * 0.108, _glow, M.GLOW, M.BALL)
			var blade := Basis(Quaternion(Vector3.UP, knee.direction_to(claw)))
			m.put((knee + claw) * 0.5, Vector3(0.19, knee.distance_to(claw), 0.15), BONE, M.COPPER, M.SPIRE, blade)
			m.put(knee - blade.y * 0.16, Vector3(0.14, 0.42, 0.14), CHITIN, M.COPPER, M.SPIRE, blade * Basis(Vector3.RIGHT, PI))
	_heart(m, _torso, Vector3(0, 0, 0.42), CHITIN)

func flash() -> void:
	_hit = 0.13
	_iris.albedo_color = Color.WHITE
	_light.light_color = Color.WHITE
	_light.light_energy = 7.0

func pose(delta: float, moving: bool, wind: float, release: float, stagger: bool) -> void:
	_time += delta
	_hit = maxf(0.0, _hit - delta)
	_actor.stun = 1.0 if stagger else 0.0
	_actor.pose(delta * (1.72 if moving else 1.0), _actor.global_position + Vector3.BACK, moving)
	var pulse := sin(_time * 4.7)
	_torso.position.y = 1.62 + pulse * 0.043 + 0.13 * wind
	_iris.albedo_color = tint.lerp(Color.WHITE, maxf(_hit / 0.13, 0.58 * wind + 0.76 * release))
	_light.light_color = _iris.albedo_color
	_light.light_energy = 0.93 + 0.18 * pulse + wind * 2.6 + release * 3.8 + _hit * 35.0
	match _wave:
		4:
			_torso.rotation.x = 0.58 if stagger else 0.28 * wind + 0.36 * release
			_torso.rotation.z = 0.18 * pulse if stagger else 0.0
			for i in 2:
				_joints[i].rotation.x = -wind - release * 1.4 + (i * 2 - 1) * 0.28 * sin(_time * 8.0)
		5:
			_joints[0].rotation.z = 0.12 * pulse + 0.48 * wind - 0.59 * release
			for i in 2:
				_joints[i + 1].rotation.z = (i * 2 - 1) * (_time * 1.9 + wind * PI)
		6:
			for i in _joints.size():
				var side := 2 * (i % 2) - 1
				_joints[i].rotation.z = side * (0.14 * sin(5.3 * _time + i * 1.5) + 0.3 * wind - 0.46 * release)
				_joints[i].rotation.x = 0.28 * cos(4.0 * _time + i) + release * 0.45
