extends Node3D

const M = preload("res://masonry.gd")
const Club = preload("res://club.gd")
const OBSIDIAN = 0x24182e
const BONE = 0xe7bd99

enum { OPTICS, ROBOTICS, ACOUSTICS }

var school: int
var color: Color
var glow: int
var rig: Skeleton3D
var head: int
var arms: Array[int] = []
var halo := Node3D.new()
var heart := OmniLight3D.new()

func setup(index: int, m: M) -> void:
	school = index
	var section: Dictionary = Club.SECTIONS[index]
	name = section.label
	color = section.color
	glow = color.to_rgba32() >> 8
	position = Vector3(0, 0.44, 1.16)
	var model: Node3D = load("res://hero/%s.glb" % ["cleaner", "porter", "dean"][index]).instantiate()
	add_child(model)
	model.scale = [Vector3(1.47, 2.0, 1.55), Vector3(2.1, 1.58, 1.8), Vector3(1.61, 1.78, 1.63)][index]
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
		var skin: BaseMaterial3D = mesh.get_active_material(0).duplicate()
		skin.albedo_color = Color("87718b")
		mesh.material_override = skin
	rig = model.find_children("*", "Skeleton3D")[0]
	head = rig.find_bone("Head")
	rig.set_bone_pose_rotation(rig.find_bone("Spine"), Quaternion(Vector3.RIGHT, 0.31))
	for side in [-1, 1]:
		var prefix := "Left" if side > 0 else "Right"
		arms.append(rig.find_bone(prefix + "UpperArm"))
		var elbow := rig.find_bone(prefix + "LowerArm")
		rig.set_bone_pose_scale(elbow, Vector3(1.12, 1.65, 1.12))
		rig.set_bone_pose_rotation(elbow, Quaternion(Vector3.RIGHT, -0.85))
		rig.set_bone_pose_rotation(rig.find_bone(prefix + "LowerLeg"), Quaternion(Vector3.RIGHT, 0.45 + side * 0.29))
	var mask := BoneAttachment3D.new()
	rig.add_child(mask)
	mask.bone_idx = head
	_mask(m, mask)
	add_child(halo)
	halo.position = Vector3(0, 2.13, -0.27)
	_aura(m)
	_appendages(m)
	heart.position = Vector3(0, 2.24, 1.06)
	heart.light_color = color
	heart.omni_range = 4.85
	add_child(heart)
	var label := Label3D.new()
	label.text = name.to_upper()
	label.modulate = color
	label.font_size = 72
	label.pixel_size = 0.006
	label.position = Vector3(0, 0.83, 1.83)
	get_parent().add_child(label)

func _mask(m: M, mask: BoneAttachment3D) -> void:
	m.at(mask, Vector3(0, 0.096, 0.075))
	for side: int in [-1, 1]:
		var turn := Basis(Vector3.BACK, -side * 1.15)
		m.put(Vector3(side * 0.15, 0.13, 0), Vector3(0.13, 0.31, 0.12), OBSIDIAN, M.COPPER, M.BALL, turn)
		m.put(Vector3(side * 0.28, 0.28, 0), Vector3(0.13, 0.36, 0.12), BONE, M.STONE, M.SPIRE, Basis(Vector3.BACK, -side * 0.28))
		m.put(Vector3(side * 0.065, 0.01, 0.093), Vector3(0.117, 0.04, 0.046), glow, M.GLOW, M.BALL, Basis(Vector3.BACK, side * 0.38))
		for i in 3:
			m.put(Vector3(side * (0.024 + 0.037 * i), -0.1, 0.092), Vector3(0.04, 0.09 + i * 0.05, 0.045), BONE, M.STONE, M.SPIRE, Basis(Vector3.RIGHT, PI))
	if school == OPTICS:
		_eye(m, Vector3(0, 0.039, 0.117), 0.35)

func _eye(m: M, center: Vector3, size: float) -> void:
	m.put(center, Vector3(1, 0.57, 0.57) * size, glow, M.GLOW, M.BALL)
	m.put(center + Vector3.BACK * size * 0.25, Vector3(0.17, 0.54, 0.13) * size, OBSIDIAN, M.STONE, M.BALL)

func _aura(m: M) -> void:
	m.at(halo)
	for i in 32:
		var turn := Basis(Vector3.BACK, TAU * i / 32)
		var tip := turn.y * 1.3
		m.beam(tip, tip.rotated(Vector3.BACK, TAU / 32), 0.045, glow, M.GLOW)
		if school == ROBOTICS and i % 2 == 0:
			m.put(turn.y * 1.47, Vector3(0.24, 0.42, 0.29), M.GOLD, M.COPPER, M.BOX, turn)
		elif school == OPTICS and i % 4 == 0:
			_eye(m, tip, 0.44)
		elif school == ACOUSTICS:
			m.put(turn.y * 1.55, Vector3(0.08, 0.26 + 0.73 * absf(sin(i * 1.29)), 0.1), glow, M.GLOW, M.SPIRE, turn)

func _appendages(m: M) -> void:
	m.at(self)
	for side: int in [-1, 1]:
		for i in 3:
			var root := Vector3(side * 0.28, 2.08 - i * 0.18, 0)
			var joint := Vector3(side * (1.45 + i * 0.36), 3.49 - i * 0.88, 0.12)
			if school == ROBOTICS:
				m.beam(root, joint, 0.24, M.IRON)
				m.disc(joint, 0.38, 0.33, M.GOLD)
				m.disc(joint + Vector3.BACK * 0.17, 0.21, 0.05, glow, M.GLOW)
				m.put(joint + Vector3(side * 0.19, -0.58, 0), Vector3(0.34, 1.35, 0.28), M.GOLD, M.COPPER, M.SPIRE, Basis(Vector3.BACK, PI + side * 0.34))
			elif school == ACOUSTICS:
				var bell := joint + Vector3.BACK * 0.61
				m.beam(root, joint, 0.16, OBSIDIAN)
				m.put(joint, Vector3(0.79, 1.26, 0.79), M.GOLD, M.COPPER, M.SPIRE, Basis(Vector3.RIGHT, -PI / 2))
				m.disc(bell, 0.83, 0.09, glow, M.GLOW)
				m.disc(bell + Vector3.BACK * 0.06, 0.66, 0.06, OBSIDIAN)
			else:
				m.beam(root, joint, 0.13, OBSIDIAN)
				_eye(m, joint, 0.57)
				m.put(joint + Vector3(side * 0.27, 0.32, 0), Vector3(0.19, 1.1, 0.19), BONE, M.STONE, M.SPIRE, Basis(Vector3.BACK, -side * 0.74))

func pose(time: float, player: Vector3, charge: float) -> void:
	var aim := get_parent_node_3d().to_local(player) - position
	rotation.y = clampf(atan2(aim.x, aim.z), -0.66, 0.66)
	var wave := sin(time * 2.7 + school)
	position.y = 0.46 + wave * 0.14 + charge * 0.35
	halo.rotation.z = time * (0.3 + school * 0.09)
	halo.scale = Vector3.ONE * (1.0 + wave * 0.07 + charge * 0.29)
	heart.light_energy = 1.42 + wave * 0.26 + charge * 3.6
	rig.set_bone_pose_rotation(head, Quaternion(Vector3.BACK, wave * 0.27 + 0.48 - school * 0.42))
	for i in 2:
		var lift := 1.09 + school * 0.25 + 0.24 * sin(time * 2.2 + i) + 0.86 * charge
		rig.set_bone_pose_rotation(arms[i], Quaternion(Vector3.BACK, lift * (2 * i - 1)))
