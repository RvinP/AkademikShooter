extends "res://masonry.gd"

const SOOT := 0x251e1d
const BRONZE := 0x885027
const GILT := 0xe9a44c
const CONCRETE := 0x514342
const BAYS := 18
const RIM := 24.8

var _rng := RandomNumberGenerator.new()
var _blocks: Array[Transform3D] = []
var _fires: Array[Transform3D] = []

func build(host: Node3D, windows: ShaderMaterial, blaze: ShaderMaterial) -> void:
	_rng.seed = 713
	for i in range(2, 28):
		_tower(host, (i + 0.5) * TAU / 30.0, _rng.randf_range(68, 75), _rng.randi_range(10, 21))
	for i in range(2, 19):
		_tower(host, i * TAU / 20.0, _rng.randf_range(44, 49), _rng.randi_range(5, 12))
	for i in range(1, BAYS):
		var yaw := i * TAU / BAYS
		at(host, Vector3.FORWARD.rotated(Vector3.UP, yaw) * 31.0, yaw)
		_burn(Vector3.DOWN * 0.65, _rng.randf_range(13, 19), _rng.randf_range(23, 35))
		for j in 9:
			var p := Vector3(_rng.randf_range(-5, 5), 0.33, _rng.randf_range(0.5, 4.0))
			put(p, Vector3(_rng.randf_range(1, 4), _rng.randf_range(0.4, 1.8), 1.65), SOOT, STONE, BOX, Basis(Vector3.BACK, _rng.randf_range(-0.74, 0.74)))
			if j % 3 == 0:
				beam(p, p + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(1, 3), 0.5), 0.07, SOOT)
	_colonnade(host)
	_parapet(host)
	finish()
	_scatter(host, BoxMesh.new(), windows, _blocks)
	_scatter(host, QuadMesh.new(), blaze, _fires)

func _scatter(host: Node3D, shape: PrimitiveMesh, material: ShaderMaterial, pieces: Array[Transform3D]) -> void:
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = shape
	field.instance_count = pieces.size()
	for i in pieces.size():
		field.set_instance_transform(i, pieces[i])
	var visual := MultiMeshInstance3D.new()
	visual.multimesh = field
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(visual)

func _burn(base: Vector3, width: float, height: float) -> void:
	_fires.append(_frame * Transform3D(Basis.IDENTITY, base + Vector3.UP * height * 0.5).scaled_local(Vector3(width, height, 1)))

func _tower(host: Node3D, yaw: float, distance: float, floors: int) -> void:
	at(host, Vector3.FORWARD.rotated(Vector3.UP, yaw) * distance, yaw + _rng.randf_range(-0.22, 0.22))
	var lean := _rng.randf_range(-0.12, 0.12) if _rng.randf() < 0.3 else 0.0
	_frame.basis = _frame.basis * Basis(Vector3.BACK, lean)
	var width := 1.62 * _rng.randi_range(6, 10)
	var depth := 1.62 * _rng.randi_range(5, 8)
	var h := floors * 2.6
	var roof := Vector3.UP * h
	_blocks.append(_frame * Transform3D(Basis.IDENTITY, roof * 0.5 - Vector3.UP * 1.3).scaled_local(Vector3(width, h + 2.6, depth)))
	var side := 1 if _rng.randf() < 0.5 else -1
	var core := roof + Vector3(side * width * 0.27, 0, -0.8)
	var rise := _rng.randf_range(1.0, 5.0)
	put(core + Vector3.UP * rise * 0.5, Vector3(width * 0.42, rise, depth * 0.75), SOOT)
	for j in 3:
		var foot := core + Vector3(j * 0.67, rise, -0.8)
		beam(foot, foot + Vector3.UP * _rng.randf_range(1.1, 6.2), 0.11, SOOT)
	put(roof, Vector3(width + 0.4, 0.35, depth + 0.37), CONCRETE)
	if distance > 60.0:
		return
	for j in 5:
		var foot := roof + Vector3(-side * j * width * 0.12, 0, depth * 0.46)
		var end := foot + Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(1, 5), 0)
		beam(foot, end, 0.32, CONCRETE, STONE)
		beam(end, end + Vector3(0.23, 0.95, 0), 0.07, SOOT)
	put(roof + Vector3(-side * width * 0.21, 2.5, 1.2), Vector3(width * 0.57, 0.28, depth * 0.85), CONCRETE, STONE, BOX, Basis(Vector3.BACK, _rng.randf_range(-0.37, 0.37)))
	for j in range(2, floors, 3):
		put(Vector3(0, j * 2.6, 0), Vector3(width + 0.2, 0.21, depth + 0.47), SOOT)
	_burn(roof + Vector3(-side * width * 0.25, -0.48, 0), width * 1.4, _rng.randf_range(25, 45))
	_burn(Vector3(side * width * 0.23, h * 0.33, depth * 0.5 + 0.38), width * 0.87, h)

func _parapet(host: Node3D) -> void:
	var count := BAYS * 4
	for i in count:
		var yaw := i * TAU / count
		at(host, Vector3.FORWARD.rotated(Vector3.UP, yaw) * 23.3, yaw)
		put(Vector3(0, -0.46, 0), Vector3(2.1, 1.1, 0.52), SOOT)
		put(Vector3(0, 0.09, 0), Vector3(2.04, 0.045, 0.54), BRONZE, COPPER)
		for j in 3:
			var stone := Vector3(j * 0.69 - 0.69, 0.12, -0.04)
			put(stone, Vector3(0.66, _rng.randf_range(0.08, 0.26), 0.42), CONCRETE, STONE, BOX, Basis(Vector3.BACK, _rng.randf_range(-0.15, 0.15)))
		if i % 2 == 1:
			_burn(Vector3(0, -0.08, -1.6), _rng.randf_range(1.8, 3.6), _rng.randf_range(3.2, 6.4))

func _colonnade(host: Node3D) -> void:
	var step := TAU / BAYS
	var span := RIM * sin(step * 0.5)
	for i in range(2, BAYS - 1):
		var yaw := i * step
		at(host, Vector3.FORWARD.rotated(Vector3.UP, yaw) * RIM, yaw)
		_pillar(8.7)
		if i == BAYS - 2:
			break
		yaw += step * 0.5
		at(host, Vector3.FORWARD.rotated(Vector3.UP, yaw) * RIM * cos(step * 0.5), yaw)
		put(Vector3(0, 0.16, 0), Vector3(2 * span, 0.32, 1.1), SOOT)
		put(Vector3(0, 0.34, 0), Vector3(2 * span, 0.06, 1.15), BRONZE, COPPER)
		var gap := _rng.randi_range(5, 10)
		for j in 16:
			if i % 3 != 0 and j >= gap - 3 and j <= gap + 2:
				continue
			var turn := Basis(Vector3.BACK, PI * ((j + 0.5) / 16.0 - 0.5))
			var center := Vector3.UP * 8.7 + turn.y * span
			put(center, Vector3(0.88, 1.05, 1.1), SOOT, STONE, BOX, turn)
			for edge: float in [-0.39, 0.39]:
				put(center + turn.y * edge + Vector3.BACK * 0.57, Vector3(0.88, 0.13, 0.12), GILT, COPPER, BOX, turn)
			put(center + Vector3.BACK * 0.57, Vector3(0.35, 0.35, 0.14), BRONZE, COPPER, BOX, turn.rotated(Vector3.BACK, PI * 0.25))
	for side: int in [-1, 1]:
		for j in 2:
			at(host, Vector3((13 - 2 * j) * side, 0, -30 - 7 * j))
			_pillar(6.7 - 1.5 * j)

func _pillar(height: float) -> void:
	var stem := Vector3.UP * height * 0.5
	put(stem, Vector3(1.53, height, 1.53), BRONZE, COPPER, DRUM)
	for j in 12:
		var turn := Basis(Vector3.UP, j * TAU / 12.0)
		put(stem + turn.z * 0.74, Vector3(0.22, height - 1.4, 0.22), GILT, COPPER, DRUM)
		var leaf := Vector3.UP * (height - 1.36) + turn.z * 0.82
		put(leaf, Vector3(0.4, 0.97, 0.17), GILT, COPPER, SPIRE, turn.rotated(turn.x, 0.44))
	for end: int in [-1, 1]:
		var cap := stem + Vector3.UP * end * (height * 0.5 - 0.29)
		put(cap, Vector3(2.42, 0.58, 2.42), SOOT)
		put(cap, Vector3(2.49, 0.13, 2.49), GILT, COPPER)
		for j in 3:
			var width := 2.32 - j * 0.23
			put(cap - Vector3.UP * end * (0.36 + j * 0.18), Vector3(width, 0.18, width), BRONZE if j == 1 else GILT, COPPER, DRUM)
	for y in [1.56, height - 1.87]:
		put(Vector3.UP * y, Vector3(1.84, 0.42, 1.84), SOOT, STONE, DRUM)
		for edge: float in [-0.19, 0.19]:
			put(Vector3.UP * (y + edge), Vector3(1.93, 0.08, 1.93), GILT, COPPER, DRUM)
		for j in 12:
			var turn := Basis(Vector3.UP, j * TAU / 12.0)
			put(Vector3.UP * y + turn.z * 0.92, Vector3.ONE * 0.18, GILT, COPPER, BOX, turn.rotated(turn.z, PI * 0.25))
