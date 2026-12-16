extends Node3D

const INK = Color("15202a")
const RUBBER = Color("303844")
const STEEL = Color("8e9fa8")
const SILVER = Color("ccd5d5")
const TEAL = Color("215864")
const BRASS = Color("d68636")
const LCD = Color("10343c")
const MINT = Color("86f8cf")
const PAPER = Color("fff1bc")
const RED = Color("76252b")
const SKIN = Color("9b614d")
const NAIL = Color("b5806b")
const CUFF = Color("712e3d")
const SLEEVE = Color("512333")
const LAYER = 1 << 18

var _rig = Node3D.new()
var _camera = Node3D.new()
var _projector = Node3D.new()
var _nova := Node3D.new()
var _orbit := Node3D.new()
var _flash = Node3D.new()
var _slide = Node3D.new()
var _fill = OmniLight3D.new()
var _materials: Dictionary[Color, StandardMaterial3D] = {}
var _cube = BoxMesh.new()
var _ball = SphereMesh.new()
var _disc = CylinderMesh.new()
var _slot = 0
var _switch = 0.0

func _ready() -> void:
	_ball.radial_segments = 20
	_ball.rings = 10
	_disc.height = 1
	_disc.radial_segments = 32
	add_child(_rig)
	_rig.scale = Vector3.ONE * 0.00048
	_rig.add_child(_camera)
	_rig.add_child(_projector)
	_rig.add_child(_nova)
	_nova.add_child(_orbit)
	_camera.add_child(_flash)
	_projector.add_child(_slide)
	_devices()
	_hands()
	add_child(_fill)
	_fill.position = Vector3(-0.02, 0.025, -0.07)
	_fill.light_color = Color("c4e7ff")
	_fill.light_cull_mask = LAYER
	_fill.omni_range = 0.32
	pose(0, 0, 0, 0)

func _devices() -> void:
	_compact()
	_pocket_projector()
	_supernova()

func pose(slot: int, walk_phase: float, recoil: float, reload_fraction: float) -> void:
	if _slot != slot:
		_slot = slot
		_switch = 1.0
	_camera.visible = slot == 0
	_projector.visible = slot == 1
	_nova.visible = slot == 2
	if _nova.visible:
		_orbit.rotate_z(get_process_delta_time() * (1.1 + 6.0 * recoil))
		_orbit.scale = Vector3.ONE * (1.0 + recoil * 0.63)
	var change = _switch * _switch
	_switch = move_toward(_switch, 0.0, get_process_delta_time() * 3.6)
	var loading = sin(PI * reload_fraction)
	var sway = sin(walk_phase)
	var bob = sin(walk_phase * 2.0)
	_rig.position = Vector3(151 + sway * 3 - loading * 4, -108 + bob * 2 + recoil * 8 - loading * 40 - change * 93, -292 + recoil * 9) * 0.00048
	_rig.rotation = Vector3(0.025 + recoil * 0.12 + loading * 0.24, 0.04 - loading * 0.23, -0.052 + sway * 0.016 + recoil * 0.04 - loading * 0.18 + change * 0.14)
	_flash.position.y = -loading * 13 + recoil * 2
	_slide.position.y = loading * loading * 36 + recoil * 3
	_fill.light_energy = 0.046 + recoil * (0.35 if slot == 0 else 0.21)

func _part(parent: Node3D, mesh: Mesh, pos: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	if not _materials.has(tint):
		var paint = StandardMaterial3D.new()
		paint.albedo_color = tint
		if tint in [PAPER, LCD, MINT]:
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		else:
			paint.roughness = 0.36 if tint in [STEEL, SILVER, TEAL] else 0.79
			paint.emission_enabled = true
			paint.emission = tint
			paint.emission_energy_multiplier = 0.09
		_materials[tint] = paint
	var item = MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = _materials[tint]
	item.position = pos
	item.scale = size
	item.layers = LAYER
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	return item

func _box(parent: Node3D, pos: Vector3, size: Vector3, tint: Color, radius: float = 0) -> MeshInstance3D:
	if radius == 0:
		return _part(parent, _cube, pos, size, tint)
	var box = BoxMesh.new()
	box.size = size
	box.subdivide_width = 2
	box.subdivide_height = 2
	box.subdivide_depth = 2
	var arrays = box.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var inner = size * 0.5 - Vector3.ONE * radius
	for i in points.size():
		var corner = points[i].sign() * inner
		var normal = Vector3.ZERO
		for axis in 3:
			if absf(points[i][axis]) > size[axis] * 0.4:
				normal[axis] = signf(points[i][axis])
		normals[i] = normal.normalized()
		points[i] = corner + normals[i] * radius
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var rounded = ArrayMesh.new()
	rounded.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _part(parent, rounded, pos, Vector3.ONE, tint)

func _round(parent: Node3D, pos: Vector3, diameter: float, depth: float, tint: Color, upright: bool = false) -> MeshInstance3D:
	var item = _part(parent, _disc, pos, Vector3(diameter, depth, diameter), tint)
	if not upright:
		item.rotation.x = PI / 2
	return item

func _text(parent: Node3D, pos: Vector3, words: String, height: float, tint: Color) -> void:
	var label = Label3D.new()
	label.text = words
	label.font_size = 56
	label.pixel_size = height / 41.0
	label.outline_size = 0
	label.modulate = tint
	label.position = pos
	label.layers = LAYER
	parent.add_child(label)

func _compact() -> void:
	var c = _camera
	_box(c, Vector3(0, 0, -17), Vector3(146, 76, 35), STEEL, 6)
	_box(c, Vector3(0, -5, -16), Vector3(147, 63, 34), TEAL, 5)
	_box(c, Vector3(0, 30, -16), Vector3(146, 13, 35), SILVER, 4)
	_box(c, Vector3(0, 23, 1), Vector3(137, 1.2, 1), RUBBER)
	_box(c, Vector3(66, -5, -16), Vector3(17, 61, 43), RUBBER, 5)
	_round(c, Vector3(-19, -4, -40), 58, 15, INK)
	_round(c, Vector3(-19, -4, -49), 52, 5, STEEL)
	_round(c, Vector3(-19, -4, -55), 44, 9, RUBBER)
	_round(c, Vector3(-19, -4, -60), 38, 2, LCD)
	_round(c, Vector3(48, 38, -18), 21, 4, RUBBER, true)
	_round(c, Vector3(48, 41, -18), 17, 4, SILVER, true)
	_round(c, Vector3(25, 38, -16), 10, 3, INK, true)
	_box(_flash, Vector3(-29, 42, -17), Vector3(35, 14, 9), RUBBER, 2)
	_box(_flash, Vector3(-29, 49, -17), Vector3(47, 13, 17), STEEL, 3)
	_box(_flash, Vector3(-29, 49, -8), Vector3(40, 8, 2), INK)
	_box(_flash, Vector3(-29, 49, -6.8), Vector3(37, 5.5, 1), PAPER)
	_box(_flash, Vector3(-29, 49, -26), Vector3(39, 8, 2), PAPER)
	for i in 9:
		_box(_flash, Vector3(-45 + i * 4, 49, -6), Vector3(0.6, 6, 0.6), SILVER)
	_text(c, Vector3(-38, 30, 2.2), "SESJA   3.2 MP", 5.3, INK)
	_box(c, Vector3(-18, -5, 3), Vector3(88, 57, 6), INK, 2.8)
	_box(c, Vector3(-18, -5, 6.2), Vector3(80, 48, 1), LCD)
	for x in [-1, 1]:
		for y in [-1, 1]:
			_box(c, Vector3(-18 + x * 12, -5 + y * 10, 7), Vector3(6, 1, 0.4), MINT)
			_box(c, Vector3(-18 + x * 15, -5 + y * 7.5, 7), Vector3(1, 6, 0.4), MINT)
	_text(c, Vector3(-45, 12, 7.2), "NOC", 4.8, MINT)
	_text(c, Vector3(1, -22, 7.2), "ISO 800", 4.5, MINT)
	_text(c, Vector3(-18, -5, 7.2), "+", 6, MINT)
	for i in 3:
		_box(c, Vector3(8 + i * 4, 12, 7), Vector3(3, 5, 0.5), MINT)
	_round(c, Vector3(40, -8, 3), 24, 5, INK)
	_round(c, Vector3(40, -8, 6), 20, 2, STEEL)
	_round(c, Vector3(40, -8, 8), 11, 3, RUBBER)
	_text(c, Vector3(40, -8, 10), "OK", 3.6, SILVER)
	for x in [34, 47]:
		_round(c, Vector3(x, -26, 3), 8, 3, INK)
	_round(c, Vector3(33, 11, 3), 5, 2, MINT)
	var sticker = Node3D.new()
	c.add_child(sticker)
	sticker.position = Vector3(23, 26, 4)
	sticker.rotation.z = -0.105
	_box(sticker, Vector3.ZERO, Vector3(41, 15, 0.7), Color("ffb439"))
	_text(sticker, Vector3(0, 0, 0.6), "24,99 zł", 6.4, INK)

func _pocket_projector() -> void:
	var p = _projector
	_box(p, Vector3(0, -9, -35), Vector3(145, 57, 70), RUBBER, 8)
	_box(p, Vector3(0, -6, -34), Vector3(147, 43, 71), BRASS, 6)
	_box(p, Vector3(0, 16, -35), Vector3(142, 11, 66), INK, 4)
	_box(p, Vector3(-43, 13, -54), Vector3(60, 33, 35), TEAL, 5)
	_round(p, Vector3(-43, 17, -77), 59, 39, INK)
	_round(p, Vector3(-43, 17, -83), 61, 13, STEEL)
	_round(p, Vector3(-43, 17, -97), 63, 12, RUBBER)
	_round(p, Vector3(-43, 17, -104), 58, 4, BRASS)
	_round(p, Vector3(-43, 17, -107), 49, 3, LCD)
	_round(p, Vector3(-43, 17, -109), 40, 2, MINT)
	for i in 8:
		_box(p, Vector3(-73.6, -6, -11 - i * 6), Vector3(1.2, 25, 3), INK)
	_round(p, Vector3(49, 25, -23), 25, 12, RUBBER, true)
	_round(p, Vector3(49, 31, -23), 19, 2, STEEL, true)
	_box(p, Vector3(49, 32, -17), Vector3(2, 1, 9), INK)
	_box(p, Vector3(-9, -1, 2), Vector3(109, 43, 5), INK, 2)
	_box(p, Vector3(-9, -20, 6), Vector3(111, 12, 9), TEAL, 3)
	_text(p, Vector3(-9, -20, 11), "RZUTNIK   /   DS-4", 4.5, SILVER)
	_box(_slide, Vector3(-9, 15, 5), Vector3(102, 65, 4), RUBBER, 1.5)
	_box(_slide, Vector3(-9, 15, 7.1), Vector3(94, 46, 1), BRASS)
	_box(_slide, Vector3(-9, 15, 7.8), Vector3(91, 43, 1), PAPER)
	_text(_slide, Vector3(-9, 24, 8.6), "EGZAMIN", 11, INK)
	_text(_slide, Vector3(-9, 7, 8.6), "ODWOŁANY", 10.5, RED)
	for i in 10:
		_box(_slide, Vector3(-49.5 + i * 9, 42, 7.2), Vector3(5, 4, 1), SILVER)
	_round(p, Vector3(51, -19, 3), 8, 5, MINT)

func _supernova() -> void:
	_box(_nova, Vector3(0,-29,-12), Vector3(146,28,45), TEAL, 9)
	for side in [-1,1]:
		_box(_nova, Vector3(side*63,0,-12), Vector3(21,68,42), BRASS, 8)
		_box(_nova, Vector3(side*62,10,9), Vector3(11,26,3), MINT, 1)
	_orbit.position = Vector3(0,20,-28)
	_part(_orbit, _ball, Vector3.ZERO, Vector3(42,42,42), MINT)
	for i in 3:
		var hoop := TorusMesh.new()
		hoop.inner_radius = 26 + i*11
		hoop.outer_radius = hoop.inner_radius + 3
		var ring := _part(_orbit, hoop, Vector3.ZERO, Vector3.ONE, PAPER if i == 1 else BRASS)
		ring.rotation = Vector3(PI*0.5-i*0.29, 0, i*1.6)
	for i in 8:
		var angle := i * TAU / 8
		var axis := Vector3(cos(angle),sin(angle),0)
		_box(_orbit,axis*42,Vector3(10,10,10),MINT,2).rotation.z = angle + PI/4
	_text(_nova, Vector3(0,-28,11), "S U P E R N O W A", 7, PAPER)

func _finger(a: Vector3, b: Vector3, width: float, depth: float, tint: Color = SKIN) -> void:
	_span(_part(_rig, _ball, Vector3.ZERO, Vector3.ONE, tint), a, b, width, depth)

func _span(part: MeshInstance3D, a: Vector3, b: Vector3, width: float, depth: float) -> void:
	var axis := b - a
	part.position = (a + b) * 0.5
	part.scale = Vector3(width, axis.length() + width * 0.7, depth)
	part.quaternion = Quaternion(Vector3.UP, axis.normalized())

func _sleeve(wrist: Vector3, axis: Vector3, arm: Vector3) -> void:
	_finger(wrist - axis * 34, arm, 65, 64, SLEEVE)

func _grip(side: int) -> void:
	for i in 3:
		var y = -26 + i * 14
		_finger(Vector3(side * 82, y, -13), Vector3(side * 77, y + 3, -33), 14, 14)
	if side < 0:
		_finger(Vector3(-81, 3, -17), Vector3(-76, 17, -29), 14, 15)
	else:
		_finger(Vector3(82, 4, -16), Vector3(75, 35, -19), 17, 18)
		_finger(Vector3(75, 35, -19), Vector3(52, 44, -18), 16, 16)
		_finger(Vector3(59, 49, -16), Vector3(53, 50, -16), 9, 4, NAIL)

func _hands() -> void:
	for side in [-1, 1]:
		var wrist = Vector3(68 * side, -54, 18)
		var arm = Vector3(59 * side, -111, 56)
		var axis = (wrist - arm).normalized()
		_finger(wrist, Vector3(78 * side, -17, 3), 37, 36)
		_finger(Vector3(81 * side, -29, -7), Vector3(81 * side, 4, -9), 23, 39)
		_grip(side)
		var thumb = Vector3(76 * side, -22, 12)
		var tip = Vector3(57 * side, 3 if side == 1 else -11, 12)
		_finger(wrist + axis * 8, thumb, 26, 22)
		_finger(thumb, tip, 19, 17)
		_finger(tip + Vector3(side * 5, -5, 7), tip + Vector3(0, 0, 7), 10, 4, NAIL)
		var cuff = _round(_rig, wrist - axis * 11, 49, 27, CUFF, true)
		cuff.quaternion = Quaternion(Vector3.UP, axis)
		for distance in [0, 4, 20]:
			var rib = _round(_rig, wrist - axis * distance, 50, 2, SLEEVE, true)
			rib.quaternion = cuff.quaternion
		_sleeve(wrist, axis, arm)
