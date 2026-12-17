extends Node3D

const M = preload("res://masonry.gd")
const MINT := 0x78ffda
enum { CLAWS, SWORD, HARPOON, PISTOLS, BELLOWS, FLAIL, COIL, STAKE, NOVA, KIT, AMMO, SHARD }
const REACH := [1.9, 2.4, 30.0, 55.0, 10.0, 4.5, 40.0, 90.0, 5.5]
const MAX_LEVEL := 7

const GROWTH := [0.15, 0.6, 0.0, 0.0, 0.0, 0.4, 0.0, 0.0, 0.0]
const EVOLUTION := ["Dłuższe szpony i więcej leczenia", "Dłuższe ostrze", "Szerszy chwyt kotwy", "Dalszy rykoszet", "Szerszy wachlarz ognia", "Większy krąg uderzenia", "Dłuższy łańcuch wyładowań", "Szersza salwa trzech gwoździ"]

static func reach(kind: int, level := 0) -> float:
	return REACH[kind] + GROWTH[kind] * level

static func flame_edge(level: int) -> float:
	return 0.8 - level * 0.055

static func spread(level: int) -> float:
	return 0.035 * level

class Pickup extends Node3D:
	var kind: int
	var floor_y: float

var drops: Array[Pickup] = []
var exit_light := Node3D.new()
var pulse := MeshInstance3D.new()
var flash := OmniLight3D.new()

func setup(gear: Node3D, gate: Vector3, layout: Dictionary) -> void:
	var m := M.new()
	_gate(m,gate)
	for kind in NOVA:

		for pos in layout.get(kind, []):
			place_weapon(gear,pos,kind)
	for pos in layout[SHARD]:
		m.at(_drop(pos, SHARD))
		var tilt := Basis(Vector3.BACK, PI/4)
		m.put(Vector3.ZERO, Vector3(0.31,0.31,0.14), 0xff2449, M.GLOW, M.BOX, tilt)
		for turn in 4:
			var frame := tilt * Basis(Vector3.BACK, turn*PI/2)
			m.put(frame.y*0.26, Vector3(0.56,0.038,0.06), M.GOLD, M.GLOW, M.BOX, frame)
	for pos in layout[NOVA]:
		m.at(_drop(pos, NOVA))
		m.put(Vector3.ZERO, Vector3.ONE*0.32, MINT, M.GLOW, M.BALL)
		for i in 3:
			var turn := Basis(Vector3.BACK, i*PI/3)
			for angle in [0.0, PI]:
				m.put(Vector3.ZERO, Vector3(0.39,0.12,0.04), M.LAMP, M.GLOW, M.ARCH, turn * Basis(Vector3.BACK, angle))
	for pos in layout[KIT]:
		m.at(_drop(pos, KIT))
		m.put(Vector3.UP*0.25, Vector3(0.28,0.15,0.1), M.IRON, M.COPPER)
		m.put(Vector3.ZERO, Vector3(0.64,0.46,0.24), 0xb41d2a)
		m.put(Vector3.ZERO, Vector3(0.32,0.1,0.26), M.CREAM, M.GLOW)
		m.put(Vector3.ZERO, Vector3(0.1,0.32,0.27), M.CREAM, M.GLOW)
	for pos in layout.get(AMMO, []):
		m.at(_drop(pos, AMMO))
		m.put(Vector3.ZERO, Vector3(0.59,0.31,0.32), 0x525837, M.COPPER)
		m.put(Vector3.UP*0.16, Vector3(0.62,0.06,0.35), 0x343b29, M.COPPER)
		for side in [-1,1]:
			m.put(Vector3.RIGHT*side*0.22, Vector3(0.05,0.36,0.34), M.IRON, M.COPPER)
		for i in range(-1,2):
			var base := Vector3(i*0.08,-0.025,0.163)
			m.put(base, Vector3(0.045,0.12,0.012), M.LAMP, M.GLOW)
			m.put(base + Vector3.UP*0.09, Vector3(0.036,0.056,0.012), M.LAMP, M.GLOW, M.SPIRE)
	m.finish()
	m.free()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.94
	ring.outer_radius = 1.0
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("9af3da")
	ring.material = glow
	pulse.mesh = ring
	pulse.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pulse.visible = false
	add_child(pulse)
	flash.light_color = glow.albedo_color
	flash.omni_range = 9.0
	flash.light_energy = 0
	pulse.add_child(flash)

func place_weapon(gear: Node3D, pos: Vector3, kind: int) -> Pickup:
	var item := _drop(pos,kind)
	item.add_child(gear.pickup(kind))
	return item

func _drop(pos: Vector3, kind: int) -> Pickup:
	var item := Pickup.new()
	item.position = pos
	item.floor_y = pos.y
	item.kind = kind
	add_child(item)
	drops.append(item)
	return item

func _gate(m: M, gate: Vector3) -> void:
	m.at(self, gate)
	m.put(Vector3.UP*2.9, Vector3(2.4,1.4,0.36), M.GOLD, M.COPPER, M.ARCH)
	for side in [-1,1]:
		m.column(Vector3(side*2.22,0,0), 2.9, 0.36)
		m.put(Vector3(side*2.22,3.2,0), Vector3.ONE*0.4, M.LAMP, M.GLOW, M.BALL)
	add_child(exit_light)
	exit_light.visible = false
	m.at(exit_light, gate)
	m.put(Vector3.UP*0.016, Vector3(3.9,0.03,0.19), MINT, M.GLOW)
	for side in [-1,1]:
		m.put(Vector3(side*1.81,1.47,0), Vector3(0.08,2.94,0.08), MINT, M.GLOW)
		for i in 2:
			var point := Vector3(0,2.4+i*0.56,0)
			m.beam(point, point+Vector3(side*0.5,0.41,0), 0.11, MINT, M.GLOW)

func pose(time: float, viewer: Vector3, nova: float) -> void:
	for item in drops:
		if item.visible:
			item.position.y = item.floor_y + 0.92 + sin(3*time + item.position.z)*0.07
			item.rotation.y = atan2(viewer.x-item.position.x, viewer.z-item.position.z)
	pulse.visible = nova > 0
	if pulse.visible:
		var radius := 0.7 + 5.3*(1.0-nova*nova)
		pulse.scale = Vector3(radius,1,radius)
		flash.light_energy = nova*nova*8
