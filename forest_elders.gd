extends Node3D

const POSITIONS := [Vector3(-56, 0, -64), Vector3(7, 0, -74), Vector3(70, 0, 20)]
const SCALE := 2.45
const SCULPTURE := preload("res://forest_elders.glb")

class Elder:
	var base: Node3D
	var chest: Node3D
	var skull: Node3D
	var jaw: Node3D
	var left: Node3D
	var right: Node3D
	var phase: float
	var rate: float

	func _init(root: Node3D, index: int) -> void:
		base = root
		base.position = POSITIONS[index]
		base.scale = Vector3.ONE*SCALE
		base.rotation.y = atan2(-base.position.x, 5.0 - base.position.z)
		var prefix := String(root.name)
		chest = root.get_node(prefix + "Chest")
		skull = chest.get_node(prefix + "Skull")
		jaw = skull.get_node(prefix + "Jaw")
		left = chest.get_node(prefix + "Left")
		right = chest.get_node(prefix + "Right")
		phase = index * 2.26
		rate = 0.76 + index * 0.19

	func observe(time: float, viewer: Vector3) -> void:
		var cycle := time * rate + phase
		var breath := sin(cycle + 0.26 * sin(1.7 * cycle))
		var sway := sin(cycle * 0.53 + phase)
		var local := base.to_local(viewer)
		var turn := atan2(local.x, maxf(2.0, local.z))
		chest.scale = Vector3(1.0 + 0.017 * breath, 1.0 + 0.024 * breath, 1.0 + 0.042 * breath)
		chest.rotation = Vector3(0.041 * breath, 0.29 * turn + 0.089 * sway, 0.045 * sway)
		left.rotation = Vector3(0.084 * sway, 0.09 * breath, 0.095 * sin(cycle - 0.37))
		right.rotation = Vector3(-0.094 * breath, -0.07 * sway, -0.11 * sin(cycle + 0.52))
		jaw.rotation.x = 0.079 + 0.074 * sin(cycle - 0.82)
		var target := chest.to_local(viewer) - skull.position
		var yaw := atan2(target.x, maxf(2.0, target.z))
		var pitch := -atan2(target.y, Vector2(target.x, target.z).length())
		var glance := smoothstep(0.4, 0.96, cos(0.49 * cycle)) * sin(cycle * 0.27 + 1.32)
		skull.rotation = Vector3(
			clampf(pitch, -0.36, 0.94) + 0.052 * sin(cycle * 1.3),
			clampf(yaw, -1.02, 1.02) + 0.37 * glance,
			0.117 * sin(cycle * 0.71) - 0.13 * glance
		)

var _elders: Array[Elder] = []

func _init() -> void:
	var sculpture := SCULPTURE.instantiate()
	add_child(sculpture)
	var hide := ShaderMaterial.new()
	hide.shader = preload("res://forest_elders.gdshader")
	hide.set_shader_parameter("grain", preload("res://siege_patina.png"))
	for mesh: MeshInstance3D in sculpture.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = hide
	for i in POSITIONS.size():
		_elders.append(Elder.new(sculpture.get_child(i), i))

func pose(time: float, viewer: Vector3) -> void:
	for elder in _elders:
		elder.observe(time, viewer)
