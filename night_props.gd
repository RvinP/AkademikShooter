extends Node3D

const M = preload("res://masonry.gd")
const Gear = preload("res://night_gear.gd")
const GATE := Vector3(0,0,25)
const SEALS := [Vector3(-4,0,-4), Vector3(4,0,-4), Vector3(0,0,-11)]
const MINT := 0x78ffda
enum { BAR, SWORD, STARS, RIFLE, PRISM, BELL, COMET, HEAVY, MARKSMAN, NOVA, KIT, SEAL, AMMO }
const SPRINT := {
	BAR: [Vector3(0,0,23), Vector3(-3,0,10), Vector3(-3,0,1)],
	SWORD: [Vector3(0,0,14)],
	STARS: [Vector3(0,0,3)],
	RIFLE: [Vector3(0,0,-8)],
	NOVA: [Vector3(0,0,20), Vector3(0,0,6.5), Vector3(0,0,-4)],
	KIT: [Vector3(0,0,10), Vector3(3,0,1), Vector3(-3,0,-8)],
	SEAL: SEALS
}

class Pickup extends Node3D:
	var kind: int

var drops: Array[Pickup] = []
var exit_light := Node3D.new()
var pulse := MeshInstance3D.new()
var flash := OmniLight3D.new()

func setup(gear: Gear, gate := GATE, layout := SPRINT, carried: Array[bool] = []) -> void:
	var m := M.new()
	_gate(m,gate)
	for kind in NOVA:
		if kind != BAR and not carried.is_empty() and carried[kind]:
			continue
		for pos in layout.get(kind, []):
			_drop(pos, kind).add_child(gear.pickup(kind))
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
	for pos in layout.get(SEAL, []):
		m.at(_drop(pos, SEAL))
		m.disc(Vector3.ZERO, 0.83, 0.11, M.LAMP, M.GLOW)
		m.disc(Vector3.ZERO, 0.72, 0.12, M.IRON)
		for i in 8:
			var turn := Basis(Vector3.BACK, i*PI/4)
			m.put(turn.y*0.19, Vector3(0.09,0.14,0.14), M.LAMP, M.GLOW, M.GABLE, turn)
		m.disc(Vector3.ZERO, 0.23, 0.17, M.CREAM, M.GLOW)
		for side in [-1,1]:
			m.beam(Vector3.UP*1.3, Vector3(side*0.29,1.56,0), 0.08, M.LAMP, M.GLOW)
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

func _drop(pos: Vector3, kind: int) -> Pickup:
	var item := Pickup.new()
	item.position = pos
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
			item.position.y = 0.92 + sin(3*time + item.position.z)*0.07
			item.rotation.y = atan2(viewer.x-item.position.x, viewer.z-item.position.z)
	pulse.visible = nova > 0
	if pulse.visible:
		var radius := 0.7 + 5.3*(1.0-nova*nova)
		pulse.scale = Vector3(radius,1,radius)
		flash.light_energy = nova*nova*8
