extends Node3D

const Figure = preload("res://figure.gd")
const Shell = preload("res://boss_shell.gd")
const CHITIN := 0x68434a
const FORMS := {
	4: {actor = Figure.REGULAR, size = Vector3(2.72, 1.49, 2.06), glow = 0xff4928, skin = Color("d0a899")},
	5: {actor = Figure.PORTER, size = Vector3(1.86, 1.5, 1.63), glow = 0xffbf39, skin = Color("b8c5b3")},
	6: {actor = Figure.CLEANER, size = Vector3(1.55, 1.64, 1.46), glow = 0xff408e, skin = Color("c4a4b0")}
}

var eye := MeshInstance3D.new()
var tint: Color
var _wave: int
var _actor: Figure
var _rig: Skeleton3D
var _spine: int
var _head: int
var _leg: int
var _arms: Array[int] = []
var _elbows: Array[int] = []
var _torso := Node3D.new()
var _bell: Node3D
var _clapper: Node3D
var _hooks: Array[Node3D] = []
var _iris: ShaderMaterial
var _light := OmniLight3D.new()
var _time := 0.0
var _hit := 0.0

func setup(wave: int) -> void:
	_wave = wave
	var form: Dictionary = FORMS[wave]
	tint = Color.hex((form.glow << 8) | 255)
	_actor = Figure.new(form.actor, true)
	_actor.name = Figure.CAST[form.actor].label
	add_child(_actor)
	_actor.visual.scale = form.size
	_actor.shadow.scale = form.size
	_rig = Shell.dress(_actor, form.skin)
	_spine = _rig.find_bone("Spine")
	_head = _rig.find_bone("Head")
	_leg = _rig.find_bone("RightUpperLeg" if Figure.hero else "LegR")
	for side in ["Right", "Left"]:
		_arms.append(_rig.find_bone(side + "UpperArm" if Figure.hero else "Arm" + side[0]))
		_elbows.append(_rig.find_bone(side + "LowerArm" if Figure.hero else "Elbow" + side[0]))
	add_child(_torso)
	Shell.new().jaws(_rig, wave == 6)
	match wave:
		4: _armor()
		5: _belfry()
		6: _growth()
	_light.omni_range = 3.8
	_light.position.z = 0.42
	eye.add_child(_light)
	pose(0.0, false, 0.0, 0.0, false)

func _heart(host: Node3D, at: Vector3, metal: int) -> void:
	var rim := Shell.new()
	rim.profile(at, Vector3.BACK, PackedVector2Array([
		Vector2(-0.31, 0.0), Vector2(-0.19, 0.41), Vector2(-0.065, 0.445), Vector2(-0.045, 0.397),
		Vector2(0.01, 0.389), Vector2(0.052, 0.362), Vector2(0.071, 0.316), Vector2(0.04, 0.28), Vector2(0, 0)
	]), metal, 0.12 if _wave == 6 else 1.0)
	rim.fit(host)
	host.add_child(eye)
	eye.position = at + Vector3.BACK * 0.055
	eye.scale = Vector3(0.61, 0.54, 0.345)
	_iris = rim.iris(eye, tint)

func _armor() -> void:
	var vest := Shell.new()
	for s: int in [-1, 1]:
		var i := 0 if s < 0 else 1
		var plate := Shell.new()
		var base := Vector3(s * 0.025, 0, 0)
		plate.profile(base, Vector3.DOWN, PackedVector2Array([
			Vector2(-0.174, 0), Vector2(-0.146, 0.115), Vector2(-0.082, 0.163), Vector2(0.006, 0.183),
			Vector2(0.024, 0.192), Vector2(0.043, 0.17), Vector2(0.108, 0.163), Vector2(0.132, 0.127), Vector2(0.14, 0)
		]), Shell.IRON)
		for j in 3:
			var root := Vector3(s * (0.057 + j * 0.044), 0.086 - 0.032 * j, -0.084 + 0.077 * j)
			plate.curve(root, root + Vector3(s * 0.18, 0.16 - 0.058 * j, 0.065), root + Vector3(s * 0.245, 0.17 - j * 0.108, 0.299), 0.081 - j * 0.011, Shell.BONE)
			var strap := Vector3(s * 0.61, 0.38 - 0.28 * j, -0.014)
			vest.curve(strap, Vector3(s * 0.63, strap.y - 0.062, 0.416), Vector3(s * 0.19, 0.18 - j * 0.21, 0.613), 0.105, Shell.IRON, 0.073, 1.0)
		plate.fit(Shell.attach(_rig, _arms[i]))
		var claw := Shell.new()
		for j in 3:
			var root := Vector3(s * (0.015 + 0.042 * j), -0.167, 0.048)
			claw.curve(root, root + Vector3(s * 0.026, -0.154, 0.105), root + Vector3(-s * 0.012, -0.271, 0.117), 0.041, Shell.BONE)
		claw.fit(Shell.attach(_rig, _elbows[i]))
	vest.fit(_torso)
	_heart(_torso, Vector3(0, 0, 0.73), Shell.IRON)

func _belfry() -> void:
	var yoke := Shell.new()
	for s: int in [-1, 1]:
		var hinge := Vector3(s * 0.67, 0.55, 0.43)
		yoke.curve(Vector3(s * 0.31, -0.5, -0.19), Vector3(s * 0.69, 0.12, -0.17), hinge, 0.092, Shell.IRON, 0.078, 1.0)
		yoke.curve(hinge, hinge + Vector3(-s * 0.29, 0.1, 0), Vector3(0, 0.63, 0.45), 0.069, Shell.BRONZE, 0.065, 1.0)
	yoke.fit(_torso)
	_bell = Node3D.new()
	_torso.add_child(_bell)
	_bell.position = Vector3(0, 0.63, 0.45)
	var bronze := Shell.new()
	bronze.profile(Vector3.ZERO, Vector3.DOWN, PackedVector2Array([
		Vector2(-0.051, 0), Vector2(-0.04, 0.112), Vector2(0.131, 0.152), Vector2(0.177, 0.325),
		Vector2(0.23, 0.417), Vector2(0.266, 0.43), Vector2(0.317, 0.427), Vector2(0.341, 0.447),
		Vector2(0.371, 0.431), Vector2(0.655, 0.453), Vector2(0.854, 0.502), Vector2(1.018, 0.585),
		Vector2(1.044, 0.624), Vector2(1.08, 0.631), Vector2(1.16, 0.747), Vector2(1.217, 0.753),
		Vector2(1.245, 0.661), Vector2(1.11, 0.541), Vector2(0.923, 0.448), Vector2(0.407, 0.358), Vector2(0.271, 0)
	]), Shell.BRONZE, 1.0, 56)
	bronze.fit(_bell)
	_clapper = Node3D.new()
	_bell.add_child(_clapper)
	_clapper.position.y = -0.3
	var iron := Shell.new()
	iron.profile(Vector3.ZERO, Vector3.DOWN, PackedVector2Array([
		Vector2(0, 0.064), Vector2(0.827, 0.043), Vector2(0.93, 0.147), Vector2(1.044, 0.154), Vector2(1.149, 0)
	]), Shell.IRON)
	iron.fit(_clapper)
	_heart(_bell, Vector3(0, -0.64, 0.57), Shell.BRONZE)

func _growth() -> void:
	var ribs := Shell.new()
	for i in 4:
		for s: int in [-1, 1]:
			var limb := Node3D.new()
			_torso.add_child(limb)
			limb.position = Vector3(s * 0.26, 0.39 - i * 0.22, -0.14)
			var knee := Vector3(s * (0.69 + 0.24 * i), 1.09 - 0.32 * i, -0.29 + 0.16 * i)
			var hook := Node3D.new()
			limb.add_child(hook)
			_hooks.append(hook)
			hook.position = knee
			ribs.curve(limb.position, Vector3(s * 0.481, limb.position.y, 0.154), Vector3(s * 0.21, 0.17 - i * 0.118, 0.346), 0.081, CHITIN, 0.043)
			var shank := Shell.new()
			shank.curve(Vector3.ZERO, knee * 0.49 + Vector3(0, -0.115, -0.12), knee, 0.108, CHITIN, 0.061)
			shank.curve(knee * 0.77, knee, knee * 1.17, 0.087, Shell.SCALE)
			shank.fit(limb)
			var claw := Shell.new()
			var tip := Vector3(s * (0.53 - i * 0.28), -0.86 - i * 0.21, 0.65)
			claw.curve(Vector3.ZERO, tip * 0.5 + Vector3(s * 0.14, 0.052, -0.06), tip, 0.097, Shell.BONE)
			claw.fit(hook)
	ribs.fit(_torso)
	_heart(_torso, Vector3(0, 0, 0.42), CHITIN)

func flash() -> void:
	_hit = 0.13
	_iris.set_shader_parameter("flare", 1.0)
	_light.light_color = Color.WHITE
	_light.light_energy = 7.0

func pose(delta: float, moving: bool, wind: float, release: float, stagger: bool) -> void:
	_time += delta
	_hit = maxf(0.0, _hit - delta)
	_actor.stun = 1.0 if stagger else 0.0
	_actor.pose(delta * (2.24 if moving else 1.0), _actor.global_position + Vector3.BACK, moving)
	var pulse := sin(_time * 4.7)
	_torso.position.y = 1.62 + pulse * 0.043 + 0.13 * wind
	var flare := maxf(_hit / 0.13, 0.58 * wind + 0.76 * release)
	_iris.set_shader_parameter("flare", flare)
	_light.light_color = tint.lerp(Color.WHITE, flare)
	_light.light_energy = 0.93 + 0.18 * pulse + wind * 2.6 + release * 3.8 + _hit * 35.0
	var transfer := smoothstep(0.72, 1.0, release)
	var brace := smoothstep(0.0, 0.88, wind) + transfer
	var drive := smoothstep(0.0, 0.72, release) * (1.0 - transfer)
	var stride := _rig.get_bone_pose_rotation(_leg).x if moving else 0.0
	var lean := 0.09 + 0.024 * pulse - _hit * 0.95
	match _wave:
		4:
			_torso.rotation.x = 0.58 if stagger else 0.28 * wind + 0.36 * release
			_torso.rotation.z = 0.18 * pulse if stagger else 0.0
			lean += 0.38 if stagger else 0.29 * brace + 0.37 * drive
		5:
			_bell.rotation.z = 0.12 * pulse + 0.48 * wind - 0.59 * release
			_clapper.rotation.z = -0.14 * sin(_time * 4.7 - 0.7) - 0.37 * brace + 0.54 * drive
			lean += -0.16 * brace + 0.27 * drive
		6:
			lean += -0.15 * brace + 0.31 * drive
			for i in _hooks.size():
				var side := 2 * (i % 2) - 1
				var phase := _time * 3.6 - i * 0.72
				var limb := _hooks[i].get_parent_node_3d()
				limb.rotation.z = side * (0.092 * sin(phase) + 0.24 * brace - 0.37 * drive)
				limb.rotation.x = 0.12 * cos(phase) - 0.32 * brace + 0.43 * drive
				_hooks[i].rotation.x = 0.17 * cos(phase - 0.82) + 0.38 * brace - 0.67 * drive
	_bend(_spine, Vector3.RIGHT, lean)
	_bend(_head, Vector3.RIGHT, -lean * 0.67 + 0.12 - 0.2 * _hit)
	for i in 2:
		var side := i * 2 - 1
		var lift := 0.83 * brace + 1.16 * drive if _wave == 4 else 0.28 * brace + 0.5 * drive
		_bend(_arms[i], Vector3.BACK, side * (0.24 + 0.16 * brace))
		_bend(_arms[i], Vector3.RIGHT, side * stride * 1.6 - lift + lean * 0.26)
		_bend(_elbows[i], Vector3.RIGHT, -0.34 - 0.58 * brace + 0.15 * drive)

func _bend(id: int, axis: Vector3, angle: float) -> void:
	_rig.set_bone_pose_rotation(id, Quaternion(axis, angle) * _rig.get_bone_pose_rotation(id))
