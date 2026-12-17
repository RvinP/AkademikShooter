extends Node3D

const POSITIONS := [
	Vector3(-56, 0, -64), Vector3(7, 0, -74), Vector3(70, 0, 20),
	Vector3(-65, 0, -880), Vector3(65, 0, -1690), Vector3(9, 0, -2190)
]
const SCALE := 2.45
const SCULPTURE := preload("res://forest_elders.glb")
const Regalia = preload("res://elder_regalia.gd")
enum { BELL_RINGER = 3, MOTH, PILGRIM }

class Elder:
	var base: Node3D
	var chest: Node3D
	var skull: Node3D
	var jaw: Node3D
	var left: Node3D
	var right: Node3D
	var phase: float
	var rate: float

	var encounter: int
	var ornaments: Array[MeshInstance3D] = []

	func _init(root: Node3D, index: int, hide: ShaderMaterial) -> void:
		encounter = index
		base = root
		base.position = POSITIONS[index]
		var prefix := String(root.name)
		chest = root.get_node(prefix + "Chest")
		skull = chest.get_node(prefix + "Skull")
		jaw = skull.get_node(prefix + "Jaw")
		left = chest.get_node(prefix + "Left")
		right = chest.get_node(prefix + "Right")
		phase = index * 2.26
		rate = 0.76 + index * 0.19
		if index < BELL_RINGER:
			base.scale = Vector3.ONE * SCALE
			base.rotation.y = atan2(-base.position.x, 5.0 - base.position.z)
		else:
			base.visible = false
			base.rotation.y = -PI/2 if index == MOTH else PI/2
			rate *= 0.56
			hide = hide.duplicate()
			_dress(hide)
		for part: MeshInstance3D in [base, chest, skull, jaw, left, right]:
			part.material_override = hide

	func _attach(parent: Node3D, mesh: Mesh, point: Vector3, hide: ShaderMaterial) -> void:
		var piece := MeshInstance3D.new()
		piece.mesh = mesh
		piece.material_override = hide
		piece.position = point
		parent.add_child(piece)
		ornaments.append(piece)

	func _dress(hide: ShaderMaterial) -> void:
		match encounter:
			BELL_RINGER:
				base.scale = Vector3.ONE * 2.85
				hide.set_shader_parameter("bark", Vector3(1.35, 1.13, 0.74))
				hide.set_shader_parameter("light_color", Color(1.72, 0.47, 0.045))
				var bell := Regalia.bell()
				for side: float in [-1.0, 1.0]:
					_attach(skull, bell, Vector3(side * 2.3, 3.29, -0.84), hide)
					_attach(skull, bell, Vector3(side * 3.67, 3.63, -0.64), hide)
					_attach(skull, bell, Vector3(side * 5.05, 4.65 + 0.28 * side, -0.48), hide)
			MOTH:
				base.scale = Vector3.ONE * 3.45
				hide.set_shader_parameter("bark", Vector3(0.52, 1.32, 2.03))
				hide.set_shader_parameter("light_color", Color(0.09, 1.42, 1.04))
				var wing := Regalia.wing()
				for side: float in [-1.0, 1.0]:
					_attach(chest, wing, Vector3(side * 2.3, 1.45, -1.7), hide)
			PILGRIM:
				base.scale = Vector3.ONE * 3.2
				hide.set_shader_parameter("bark", Vector3(1.4, 0.74, 0.87))
				hide.set_shader_parameter("light_color", Color(1.9, 0.14, 0.055))
				_attach(right, Regalia.orrery(), Vector3(-0.24, -8.24, 3.7), hide)
				_attach(chest, Regalia.corona(), Vector3(0, 6.65, -1.65), hide)

	func targets(shot, hit: Callable) -> void:
		var size := base.scale.y
		var brood := encounter == 2 or encounter == MOTH
		var hart := encounter == 0 or encounter == BELL_RINGER
		if brood:
			shot.offer(base.to_global(Vector3(0,6.9,0)),3.9*size,hit)
			shot.offer(chest.to_global(Vector3(0,2,-0.5)),3.7*size,hit)
			shot.offer(skull.to_global(Vector3(0,0,0.8)),2.9*size,hit)
			shot.offer(jaw.to_global(Vector3(0,-2,0.9)),2.1*size,hit)
		else:
			if not hart:
				shot.offer(base.to_global(Vector3(0,0.6,0)),3.3*size,hit)
				shot.offer(base.to_global(Vector3(0,3.8,0)),2.1*size,hit)
			shot.offer(base.to_global(Vector3(0,5.9,0)),1.9*size,hit)
			shot.offer(chest.to_global(Vector3(0,1.9,0)),2.1*size,hit)
			shot.offer(chest.to_global(Vector3(0,4.4,0)),2.4*size,hit)
			shot.offer(skull.to_global(Vector3(0,0,0.6)),(1.7 if hart else 2.45)*size,hit)
			shot.offer(jaw.to_global(Vector3(0,-1.3,1)),1.3*size,hit)
		for s: float in [-1.0,1.0]:
			var arm := left if s > 0 else right
			if brood:
				for z: float in [-1.35,1.0]:
					shot.offer(base.to_global(Vector3(2.4*s,0.9,z)),1.8*size,hit)
					shot.offer(base.to_global(Vector3(2.8*s,3.7,z)),1.7*size,hit)
				shot.offer(arm.to_global(Vector3(2.7*s,1.2,0.2)),2.25*size,hit)
				shot.offer(arm.to_global(Vector3(3.1*s,3.8,0)),1.5*size,hit)
			else:
				if hart:
					shot.offer(base.to_global(Vector3(1.6*s,0.35,0.4)),1.42*size,hit)
					shot.offer(base.to_global(Vector3(1.6*s,2.1,0)),size,hit)
					shot.offer(base.to_global(Vector3(1.4*s,3.9,0.7)),1.15*size,hit)
				for j in 4:
					var z := 1.65 if hart and j == 3 else 0.0
					shot.offer(arm.to_global(Vector3(1.1*s,-0.6-2*j,z)),1.2*size,hit)

	func observe(time: float, viewer: Vector3, distance_squared: float, cry: float) -> void:
		var cycle := time * rate + phase
		var breath := sin(cycle + 0.26 * sin(1.7 * cycle))
		var sway := sin(cycle * 0.53 + phase)
		var local := base.to_local(viewer)
		var turn := atan2(local.x, maxf(2.0, local.z))
		chest.scale = Vector3(1.0 + 0.017 * breath, 1.0 + 0.024 * breath, 1.0 + 0.042 * breath)
		var approach := 0.0
		var twist := 0.29
		if encounter >= BELL_RINGER:
			approach = 1.0 - smoothstep(42.0, 96.0, sqrt(distance_squared))
			twist = 0.62
		var bow := 0.56 * approach if encounter == BELL_RINGER else 0.0
		chest.rotation = Vector3(0.041 * breath + bow, twist * turn + 0.089 * sway, 0.045 * sway)
		left.rotation = Vector3(0.084 * sway, 0.09 * breath, 0.095 * sin(cycle - 0.37))
		right.rotation = Vector3(-0.094 * breath, -0.07 * sway, -0.11 * sin(cycle + 0.52))
		jaw.rotation.x = 0.079 + 0.074 * sin(cycle - 0.82)
		var target := chest.to_local(viewer) - skull.position
		var yaw := atan2(target.x, maxf(2.0, target.z))
		var pitch := -atan2(target.y, Vector2(target.x, target.z).length())
		var glance := smoothstep(0.4, 0.96, cos(0.49 * cycle)) * sin(cycle * 0.27 + 1.32) * (1.0 - approach)
		skull.rotation = Vector3(
			clampf(pitch, -0.36, 0.94 + 0.36 * approach) + 0.052 * sin(cycle * 1.3),
			clampf(yaw, -1.02, 1.02) + 0.37 * glance,
			0.117 * sin(cycle * 0.71) - 0.13 * glance
		)
		match encounter:
			BELL_RINGER:
				left.rotation += Vector3(-bow, 0, 0.68 * approach)
				right.rotation += Vector3(-bow, 0, -0.68 * approach)
				for bell in ornaments:
					var x := bell.position.x
					var swing := sin(1.8 * cycle + x * 0.5) * (0.11 + 0.24 * approach)
					var size := base.scale.y * (0.56 + 0.14 * absf(x))
					bell.global_basis = Basis.from_euler(Vector3(swing, 0, 0.09 * sway)).scaled(Vector3.ONE * size)
			MOTH:
				var spread := approach * approach * (3.0 - 2.0 * approach)
				left.rotation.z += 0.54 * spread
				right.rotation.z -= 0.54 * spread
				skull.rotation.z += 0.28 * approach
				jaw.rotation.x += 0.21 * spread
				for wing in ornaments:
					var side := signf(wing.position.x)
					var fold := 1.19 - 1.04 * spread + 0.12 * sin(cycle + 0.24 * side)
					wing.basis = Basis(Vector3.UP, side * fold) * Basis.from_scale(Vector3(side, 1, 1))
			PILGRIM:
				right.rotation += Vector3(-0.21, 0.17, -1.65) * approach
				left.rotation.z += 0.38 * approach
				ornaments[0].rotation = Vector3(0.54 * breath, cycle, -0.62 * cycle)
				ornaments[1].rotation.z = -0.11 * cycle - 0.83 * approach
		jaw.rotation.x += 0.65*cry
		chest.rotation.x += 0.26*cry
		left.rotation.z += 0.77*cry
		right.rotation.z -= 0.77*cry

var _elders: Array[Elder] = []

func _init() -> void:
	var sculpture := SCULPTURE.instantiate()
	add_child(sculpture)
	var hide := ShaderMaterial.new()
	hide.shader = preload("res://forest_elders.gdshader")
	hide.set_shader_parameter("grain", preload("res://siege_patina.png"))
	for i in sculpture.get_child_count():
		_elders.append(Elder.new(sculpture.get_child(i), i, hide))
	var trail := SCULPTURE.instantiate()
	add_child(trail)
	_elders.append(Elder.new(trail.get_node("Hart"), BELL_RINGER, hide))
	_elders.append(Elder.new(trail.get_node("Brood"), MOTH, hide))
	_elders.append(Elder.new(trail.get_node("Pilgrim"), PILGRIM, hide))

func offer(index: int, shot, hit: Callable) -> void:
	var elder := _elders[index]
	if elder.base.visible:
		elder.targets(shot,hit)

func pose(time: float, viewer: Vector3, called: int, reaction: float, slain: int, attacker: int, wind: float) -> void:
	for elder in _elders:
		var distance_squared := elder.base.position.distance_squared_to(viewer)
		var nearby := not (slain & (1 << elder.encounter)) and distance_squared < 280.0 * 280.0
		if elder.base.visible != nearby:
			elder.base.visible = nearby
		if nearby:
			elder.observe(time, viewer, distance_squared, reaction if called == elder.encounter else 0.0)
			if attacker == elder.encounter:
				elder.chest.rotation.x -= wind*0.24
				elder.skull.rotation.x -= wind*0.36
				elder.jaw.rotation.x += wind*0.75
				elder.right.rotation.x -= wind*1.35
				elder.left.rotation.x -= wind*1.35
