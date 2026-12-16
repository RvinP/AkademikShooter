extends "res://campus.gd"

func _forecourt(facade: Frontage) -> void:
	_solid(Vector3(0, -0.1, 11.5), Vector3(48, 0.2, 55))
	facade.build(m, true)
	for side: int in [-1, 1]:
		var end := Vector3(side * 24, 5.3, 6.5)
		var size := Vector3(1.6, 10.6, 1)
		_solid(end, size)
		m.at(self)
		m.put(end, size, M.RED, M.BRICK)
		_solid(Vector3(side * 21.1, 5.3, 7.26), Vector3(4.2, 10.6, 0.52))
		_wall(Vector3(side * 24.4, 0, 23), -side * PI / 2, 32)
	_wall(Vector3(0, 0, 39.4), PI, 49.6)
	_monument(Vector3(-16.8, 0, 17), 3.2, 0x53ffed, true)
	_monument(Vector3(16.4, 0, 23), 5.6, 0xffb444, false)

func _wall(foot: Vector3, yaw: float, length: float) -> void:
	_solid(foot + Vector3.UP * 0.9, Vector3(length, 1.8, 0.8), yaw)
	m.at(self, foot, yaw)
	m.put(Vector3(0, 0.9, 0), Vector3(length, 1.8, 0.68), M.RED, M.BRICK)
	for y in [0.12, 1.68]:
		m.put(Vector3(0, y, 0), Vector3(length, 0.24, 0.8), M.SAND)
	var bays := roundi(length / 8)
	for i in bays:
		var post := Vector3(i * 8 + 4 - bays * 4, 0, 0)
		m.put(post + Vector3.UP, Vector3(0.76, 2, 0.76), M.CREAM)
		m.put(post + Vector3.UP * 2, Vector3(0.94, 0.15, 0.8), M.PATINA, M.COPPER)
		m.put(post + Vector3.UP * 2.38, Vector3.ONE * 0.64, M.LAMP, M.GLOW, M.BALL)
		m.put(post + Vector3.UP * 2.71, Vector3(0.84, 0.32, 0.84), M.IRON, M.COPPER, M.SPIRE)

func _monument(foot: Vector3, depth: float, glow: int, planet: bool) -> void:
	var plinth := _solid(foot + Vector3.UP * 1.4, Vector3(3.2, 2.8, depth))
	m.at(self, foot)
	m.put(Vector3.UP * 1.4, Vector3(3.1, 2.8, depth - 0.1), M.RED, M.BRICK)
	for y in [0.17, 2.63]:
		m.put(Vector3.UP * y, Vector3(3.2, 0.34, depth), M.SAND)
		m.put(Vector3.UP * y, Vector3(3.22, 0.054, depth + 0.02), glow, M.GLOW)
	m.put(Vector3.UP * 3, Vector3(2.6, 0.4, 2.6), M.PATINA, M.COPPER, M.DRUM)
	var hub := Vector3.UP * 4.65
	if planet:
		m.put(hub, Vector3.ONE * 1.48, glow, M.GLOW, M.BALL)
		for i in 3:
			var orbit := Basis(Vector3.UP, i * PI / 3) * Basis(Vector3.RIGHT, 0.6)
			for half in 2:
				m.put(hub, Vector3(1.7, 1.7, 0.1), M.GOLD, M.COPPER, M.ARCH, orbit * Basis(Vector3.BACK, half * PI))
	else:
		for side: int in [-1, 1]:
			m.put(Vector3(0, 4.5, side * 1.67), Vector3(1.78, 3.4, 1.78), M.PATINA, M.COPPER, M.SPIRE)
		m.put(hub, Vector3(1.38, 2.9, 1.38), glow, M.GLOW, M.DRUM)
		m.put(Vector3.UP * 6.1, Vector3(1.8, 0.32, 1.8), M.GOLD, M.COPPER, M.DRUM)
		m.put(Vector3.UP * 7.35, Vector3(1.8, 2.2, 1.8), M.PATINA, M.COPPER, M.SPIRE)
	var light := OmniLight3D.new()
	light.position.y = hub.y - plinth.position.y
	light.light_color = Color.hex((glow << 8) | 255)
	light.light_energy = 4.2
	light.omni_range = 10.5
	plinth.add_child(light)
