extends RefCounted

const Figure = preload("res://figure.gd")
const Shell = preload("res://boss_shell.gd")
const SCULPTURE = preload("res://foundry_dead.glb")
const CRESTS := [&"Rack", &"Comb", &"Ram", &"Keel"]

static var _parts: Dictionary[StringName, Mesh] = {}
var rig: Skeleton3D
var spine: int
var _head: int
var _arm: int
var _elbow: int
var _other_arm: int
var _thigh: int
var _shin: int
var _side: int
var _skin := ShaderMaterial.new()
var _jaws: Array[Node3D] = []
var _spurs: Array[Node3D] = []
var _hooks: Node3D
var _shroud: Node3D
var _veil: Node3D
var _landing := 0.0

func _init(figure: Figure, index: int, side: int, tint: Color, glow: Color, boss := false) -> void:
	if _parts.is_empty():
		var kit := SCULPTURE.instantiate()
		for piece: MeshInstance3D in kit.find_children("*", "MeshInstance3D", true, false):
			_parts[piece.name] = piece.mesh
		kit.free()
	_skin.shader = preload("res://foundry_dead.gdshader")
	_skin.set_shader_parameter("patina", preload("res://siege_patina.png"))
	_skin.set_shader_parameter("pallor", Vector3(tint.r, tint.g, tint.b))
	_skin.set_shader_parameter("embers", Vector3(glow.r, glow.g, glow.b))
	for mesh: MeshInstance3D in figure.visual.find_children("*", "MeshInstance3D"):
		mesh.hide()
	rig = figure.visual.find_children("*", "Skeleton3D")[0]
	_side = side
	spine = rig.find_bone("Spine")
	_head = rig.find_bone("Head")
	var back := Shell.attach(rig, spine)
	var ribs := _piece(back, &"Ribcage")
	ribs.scale.y = (rig.get_bone_global_rest(_head).origin.y - rig.get_bone_global_rest(spine).origin.y) / 0.47
	_shroud = _piece(Shell.attach(rig, rig.find_bone("Hips")), &"Shroud")
	_shroud.scale.y = 0.81 + 0.19 * cos(index * 2.63)
	var widow := boss and index == 1
	var skull := _face(Shell.attach(rig, _head))
	skull.scale = Vector3(0.94 + 0.1 * sin(index * 4.1), 1.0, 1.0) * (1.14 if boss else 1.0)
	var crest: StringName = (&"Widow" if widow else &"Crown") if boss else CRESTS[index % CRESTS.size()]
	var horns := _piece(skull, crest)
	horns.scale.y = 1.0 + 0.14 * sin(index * 2.41)
	horns.rotation.z = 0.11 * side
	if widow:
		_veil = _piece(skull, &"Veil")
	for s: int in [-1, 1]:
		_limbs(s, boss)
		if boss:
			var pivot := Node3D.new()
			back.add_child(pivot)
			pivot.position = Vector3(s * 0.094, 0.29, -0.098)
			_spurs.append(pivot)
			_piece(pivot, &"Spinner" if widow else &"Gallows").scale.x = s
			if not widow:
				var captive := _face(pivot)
				captive.position = Vector3(s * 0.134, 0.108, 0.092)
				captive.rotation = Vector3(0.32, s * 0.63, -s * 0.42)
				captive.scale = Vector3.ONE * 0.71

func _piece(host: Node3D, part: StringName) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = part
	mesh.mesh = _parts[part]
	mesh.material_override = _skin
	mesh.lod_bias = 0.55
	host.add_child(mesh)
	return mesh

func _face(host: Node3D) -> Node3D:
	var skull := _piece(host, &"Cranium")
	var jaw := _piece(skull, &"Mandible")
	jaw.position = Vector3(0, 0.053, 0.048)
	_jaws.append(jaw)
	return skull

func socket(host: Node3D) -> void:
	_piece(host, &"Socket")

func _segment(bone: int, next: int, part: StringName, length: float, side: int) -> Node3D:
	var joint := Shell.attach(rig, bone)
	var axis := rig.get_bone_rest(next).origin
	var mesh := _piece(joint, part)
	mesh.basis = Basis(Quaternion(Vector3.DOWN, axis.normalized())) * Basis.from_scale(Vector3(side, axis.length() / length, 1))
	return joint

func _limbs(s: int, boss: bool) -> void:
	var prefix := "Left" if s > 0 else "Right"
	var suffix := "L" if s > 0 else "R"
	var arm := rig.find_bone(prefix + "UpperArm" if Figure.hero else "Arm" + suffix)
	var elbow := rig.find_bone(prefix + "LowerArm" if Figure.hero else "Elbow" + suffix)
	var hand := rig.find_bone(prefix + "Hand" if Figure.hero else "Hand" + suffix)
	var thigh := rig.find_bone(prefix + "UpperLeg" if Figure.hero else "Leg" + suffix)
	var shin := rig.find_bone(prefix + "LowerLeg" if Figure.hero else "Knee" + suffix)
	var foot := rig.find_bone(prefix + "Foot" if Figure.hero else "Foot" + suffix)
	var shoulder := _segment(arm, elbow, &"Arm", 0.244, s)
	_segment(elbow, hand, &"Forearm", 0.244, s)
	_piece(Shell.attach(rig, hand), &"Hand").scale.x = s
	_segment(thigh, shin, &"Thigh", 0.35, s)
	_segment(shin, foot, &"Calf", 0.35, s)
	_piece(Shell.attach(rig, foot), &"Foot").scale = Vector3(s, rig.get_bone_global_rest(foot).origin.y / 0.136, 1)
	if s < 0:
		_thigh = thigh
		_shin = shin
	if s == _side:
		_arm = arm
		_elbow = elbow
		rig.set_bone_pose_scale(arm, Vector3(1.26, 1.19, 1.28) if boss else Vector3(1.46, 1.22, 1.39))
		_piece(shoulder, &"Ossuary").scale.x = s
	else:
		_other_arm = arm
		_hooks = _piece(shoulder, &"Hooks")
		_hooks.position = Vector3(s * 0.096, 0, -0.03)
		_hooks.rotation.y = -s * 0.85

func pose(delta: float, time: float, walking: bool, charge: float, kick: bool, recoil: float, collapse: float) -> void:
	var step := rig.get_bone_pose_rotation(_thigh).x if walking else 0.0
	var breath := sin(time * 2.0 + _side)
	var lift := 0.0
	var draw := 0.0
	var release := 0.0
	if kick:
		lift = smoothstep(0.0, 0.66, charge) * (1.0 - smoothstep(0.75, 1.0, charge))
		_landing = smoothstep(0.85, 1.0, charge)
	else:
		_landing = move_toward(_landing, 0.0, delta * 2.5)
		draw = smoothstep(0.0, 0.27, charge) * (1.0 - smoothstep(0.28, 0.45, charge))
		release = smoothstep(0.27, 0.45, charge) * (1.0 - smoothstep(0.53, 1.0, charge))
	var lean := 0.13 + breath * 0.041 - 0.24 * draw + 0.27 * release - recoil + 0.19 * _landing + 0.76 * collapse
	_bend(spine, Vector3.RIGHT, lean)
	_bend(spine, Vector3.UP, _side * (-0.31 * draw + 0.17 * release))
	_bend(spine, Vector3.BACK, -0.13 * lift)
	_bend(_head, Vector3.RIGHT, 0.19 - 0.52 * lean - recoil + 0.42 * collapse + 0.08 * sin(time * 1.7))
	_bend(_head, Vector3.BACK, _side * (0.09 + 0.074 * sin(time * 1.13) - recoil))
	_bend(_arm, Vector3.RIGHT, -0.21 - 2.36 * draw - 1.08 * release - _side * step)
	_bend(_elbow, Vector3.RIGHT, -0.34 - 0.91 * draw + 0.29 * release - 0.21 * lift)
	_bend(_arm, Vector3.BACK, _side * (0.19 + 0.24 * lift - 0.39 * release))
	_bend(_other_arm, Vector3.RIGHT, _side * step - 0.77 * draw + 0.37 * release - 0.43 * lift)
	_bend(_thigh, Vector3.RIGHT, -1.09 * lift - 0.67 * collapse)
	_bend(_shin, Vector3.RIGHT, 1.18 * lift + 1.37 * collapse)
	var bellow := 0.5 * draw + 0.37 * lift + 0.29 * release + recoil - 0.21 * collapse
	for i in _jaws.size():
		var pant := sin(time * 2.9 + i * 2.31)
		_jaws[i].rotation = Vector3(0.17 + 0.12 * pant + bellow, 0.03 * pant, 0.04 * sin(time * 4.2 + i))
	_hooks.rotation.x = 0.17 * sin(time * 2.57) + _side * step + 0.54 * draw - 0.42 * release
	_shroud.rotation.x = 0.09 * breath + 0.37 * lift - 0.24 * _landing
	_shroud.rotation.z = 0.11 * sin(time * 1.61) - 0.42 * step
	if _veil:
		_veil.rotation.x = -0.16 * breath - 0.42 * release
	for i in _spurs.size():
		_spurs[i].rotation.z = (i * 2 - 1) * (0.06 * breath + 0.24 * draw - 0.21 * release - 0.14 * _landing - 0.44 * collapse)

func _bend(id: int, axis: Vector3, angle: float) -> void:
	rig.set_bone_pose_rotation(id, Quaternion(axis, angle) * rig.get_bone_pose_rotation(id))
