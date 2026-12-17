extends Node3D

const Masonry = preload("res://masonry.gd")
const STEEL := 0x647780
const RUST := 0x994832
const DARK := 0x222e35

var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 217
	var body := StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	_collider(body, Vector3(0, -0.25, 0), Vector3(36, 0.5, 36))
	var m := Masonry.new()
	m.at(self)
	m.put(Vector3(0, -9.56, 0), Vector3(35.94, 19.08, 35.94), 0x656963)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.048
	var texture := NoiseTexture2D.new()
	texture.noise = noise
	texture.seamless = true
	var tar := ShaderMaterial.new()
	tar.shader = preload("res://ward_roof_tar.gdshader")
	tar.set_shader_parameter("grain", texture)
	var deck := PlaneMesh.new()
	deck.size = Vector2(36, 36)
	deck.material = tar
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = deck
	add_child(floor_mesh)
	var smoke := ShaderMaterial.new()
	smoke.shader = preload("res://ward_roof_smoke.gdshader")
	smoke.set_shader_parameter("grain", texture)
	for side in 4:
		var yaw := side * PI / 2
		var turn := Basis(Vector3.UP, yaw)
		var edge := turn * Vector3(0, 0, -17.65)
		_collider(body, edge + Vector3.UP * 5, Vector3(36, 10, 0.9) if side % 2 == 0 else Vector3(0.9, 10, 36))
		m.at(self, edge, yaw)
		_parapet(m)
		_ventilation(m, -5 if side % 2 else 4)
		if side % 2:
			_tank(m)
		else:
			_aerial(m)
		_beacon(m, Transform3D(turn, edge), Vector3(15, 2.45, 0))
		_skyline(m, turn, yaw, smoke, side)
	m.finish()
	m.free()

func _collider(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.position = center
	shape.shape = box
	body.add_child(shape)

func _parapet(m: Masonry) -> void:
	for level in 5:
		var y := -2.2 - level * 3.6
		m.put(Vector3(0, y - 1.28, -0.35), Vector3(36, 0.26, 0.42), DARK)
		for bay in 9:
			var x := bay * 4 - 16
			m.put(Vector3(x, y, -0.37), Vector3(2.6, 2, 0.12), 0xbe6931 if _rng.randf() < 0.14 else 0x111d29, m.GLOW)
			m.put(Vector3(x, y, -0.48), Vector3(0.14, 2, 0.18), STEEL)
	for i in 12:
		var x := i * 3 - 16.5
		var broken := i == 2 or i == 9
		var height := 0.31 if broken else 0.84
		m.put(Vector3(x, height / 2 - 0.02, 0), Vector3(2.99, height + 0.04, 0.64), 0x91948a)
		if broken:
			for j in 10:
				var base := Vector3(x + j * 0.29 - 1.33, 0.26, _rng.randf_range(-0.2, 0.2))
				var bend := base + Vector3.UP * _rng.randf_range(0.18, 0.59)
				m.beam(base, bend, 0.042, RUST)
				m.beam(bend, bend + Vector3(_rng.randf_range(-0.34, 0.34), 0.22, -0.12), 0.042, RUST)
		else:
			m.put(Vector3(x, 0.87, 0), Vector3(2.995, 0.08, 0.77), DARK, m.COPPER)
			for j in 5:
				m.put(Vector3(x - 1.2 + j * 0.6, 0.59, 0.323), Vector3(0.28, 0.36, 0.012), 0xe7a344, m.STONE, m.BOX, Basis(Vector3.BACK, 0.57))
			m.put(Vector3(x, 0.18, 0.35), Vector3(1.05, 0.046, 0.07), 0x96d5e7, m.GLOW)

func _ventilation(m: Masonry, x: float) -> void:
	m.put(Vector3(x, 0.44, -1), Vector3(9, 1.16, 1.33), STEEL, m.COPPER)
	for i in 7:
		var joint := x - 4.5 + 1.5 * i
		m.put(Vector3(joint, 0.44, -1), Vector3(0.07, 1.25, 1.42), DARK, m.COPPER)
		if i % 3 == 0:
			m.put(Vector3(joint, -1.02, -0.9), Vector3(0.24, 2.1, 1.2), DARK)
			m.beam(Vector3(joint, -2.6, -0.28), Vector3(joint, -0.14, -1.61), 0.12, RUST)
	for offset in [-3.75, 2.25]:
		var center := Vector3(x + offset, 1.54, -1)
		m.put(center, Vector3(1.4, 1.18, 1.32), STEEL, m.COPPER)
		m.put(center + Vector3.BACK * 0.67, Vector3(1.23, 0.84, 0.04), DARK)
		for j in 8:
			m.put(center + Vector3(0, 0.37 - 0.105 * j, 0.71), Vector3(1.21, 0.044, 0.16), STEEL, m.COPPER, m.BOX, Basis(Vector3.RIGHT, 0.4))

func _tank(m: Masonry) -> void:
	var base := Vector3(8, 0, -3)
	m.put(base + Vector3.DOWN * 9.2, Vector3(5, 19.6, 5.7), 0x485258)
	for side in [-1, 1]:
		for z in [-1.4, 1.4]:
			var leg := base + Vector3(side * 1.4, 0.6, z)
			m.beam(leg, leg + Vector3.UP * 2.3, 0.22, DARK)
			m.beam(leg, leg + Vector3(-side * 2.8, 2.3, 0), 0.099, RUST)
	m.put(base + Vector3.UP * 5, Vector3(4.3, 4.4, 4.3), 0x986047, m.COPPER, m.DRUM)
	for y in [2.84, 3.36, 4.15, 5.6, 6.96]:
		m.put(base + Vector3.UP * y, Vector3(4.4, 0.14, 4.4), DARK, m.COPPER, m.DRUM)
	m.put(base + Vector3.UP * 7.76, Vector3(5, 1.18, 5), STEEL, m.COPPER, m.SPIRE)
	for side in [-1, 1]:
		m.put(base + Vector3(side * 0.32, 4.1, 2.32), Vector3(0.058, 7, 0.058), STEEL)
	for i in 21:
		m.put(base + Vector3(0, 0.84 + i * 0.32, 2.32), Vector3(0.64, 0.046, 0.046), STEEL)

func _aerial(m: Masonry) -> void:
	var foot := Vector3(-8, 0, 0)
	for side in [-1, 1]:
		m.beam(foot + Vector3.RIGHT * side * 0.56, foot + Vector3.UP * 9, 0.093, STEEL)
		m.beam(foot + Vector3.RIGHT * side * 5, foot + Vector3.UP * 6.4, 0.027, DARK)
	for i in 11:
		var span := (11 - i) * 0.05 * (-1 if i % 2 else 1)
		m.beam(foot + Vector3(span, i * 0.8, 0), foot + Vector3(-span, i * 0.8 + 0.8, 0), 0.066, RUST)
	m.beam(foot + Vector3.UP * 8, foot + Vector3.UP * 12, 0.076, STEEL)
	for i in 5:
		m.put(foot + Vector3.UP * (9 + i * 0.51), Vector3(3 - i * 0.38, 0.056, 0.055), STEEL)
	m.put(foot + Vector3.UP * 12, Vector3.ONE * 0.29, 0xff2411, m.GLOW, m.BALL)

func _beacon(m: Masonry, frame: Transform3D, pos: Vector3) -> void:
	m.put(pos * Vector3(1, 0.5, 1), Vector3(0.18, pos.y, 0.18), DARK, m.COPPER, m.DRUM)
	for y in [-0.23, 0.23]:
		m.put(pos + Vector3.UP * y, Vector3(0.49, 0.08, 0.49), STEEL, m.COPPER, m.DRUM)
	m.put(pos, Vector3(0.38, 0.44, 0.38), 0xff1104, m.GLOW, m.DRUM)
	var light := OmniLight3D.new()
	light.position = frame * pos
	light.light_color = Color("ff1e0a")
	light.omni_range = 10
	light.light_energy = 1.7
	add_child(light)
	var pulse := create_tween().set_loops()
	pulse.tween_property(light, "light_energy", 15.0, 0.12)
	pulse.tween_property(light, "light_energy", 1.7, 0.65)
	pulse.tween_interval(1.1)

func _skyline(m: Masonry, turn: Basis, yaw: float, smoke: ShaderMaterial, side: int) -> void:
	for i in range(-3, 4):
		var distance := 96 if side == 0 else 68
		var origin := turn * Vector3(i * 16, -24, -distance - _rng.randf_range(0, 12))
		m.at(self, origin, yaw + _rng.randf_range(-0.22, 0.22))
		var h := _rng.randi_range(4, 11) * 3.2
		var tint := 0x353942 if i % 2 else 0x494848
		m.put(Vector3(0, h / 2, 0), Vector3(13.5, h, 11), tint)
		for level in 4:
			for bay in 5:
				var pos := Vector3(bay * 2.6 - 5.2, h - 1.65 - level * 3.2, 5.54)
				m.put(pos, Vector3(1.62, 1.98, 0.12), 0xd8541f if _rng.randf() < 0.09 else 0x11191f, m.GLOW)
		for row in 3:
			var width := 13.5 - row * 3.9
			var center := Vector3((13.5 - width) / 2, h + row * 3.2, 0)
			m.put(center, Vector3(width, 0.32, 11.4), tint)
			for z in [-5, 5]:
				for col in 4 - row:
					var length := 3.2 if col and row < 2 else _rng.randf_range(0.46, 2.97)
					m.put(Vector3(6.25 - col * 4, center.y + length / 2, z), Vector3(0.59, length, 0.51), tint)
		if i == (1 if side % 2 else -1):
			var plume := MeshInstance3D.new()
			var card := QuadMesh.new()
			card.size = Vector2(35, 38)
			card.material = smoke
			plume.mesh = card
			plume.position = origin + turn * Vector3(5, h + 18, 0)
			plume.rotation.y = yaw
			plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(plume)
			m.put(Vector3(0, h + 0.4, 0), Vector3(8, 1.2, 8), 0xff4b10, m.GLOW)
