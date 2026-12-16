extends Node3D

const M = preload("res://masonry.gd")
const Frontage = preload("res://frontage.gd")

var galleries: Array[Node3D] = []
var panels: Array[StaticBody3D] = []
var scenery: Array[StaticBody3D] = []
var m: M

func _ready() -> void:
	m = M.new()
	_daylight()
	_shell()
	var facade := Frontage.new()
	facade.position.z = 7
	add_child(facade)
	_forecourt(facade)
	_glasshouse()
	_gallery(Vector3(-8, 4, -5), PI / 2, 0x139e98, 0x53ffed)
	_gallery(Vector3(8, 4, -5), -PI / 2, 0xdd771d, 0xffc246)
	_gallery(Vector3(0, 4, -14), 0, 0xbc3068, 0xff68ba)
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			_bench(Vector3(side * 9.17, 0.54, -5 + end * 7.72), -side * PI / 2)
			_urn(Vector3(side * 5.94, 1.01, -5 + end * 9.85))
	m.finish()
	m.free()

func _daylight() -> void:
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("4383be")
	sky.sky_horizon_color = Color("ffdcab")
	sky.sky_curve = 0.23
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c4dcff")
	env.ambient_light_energy = 0.56
	env.fog_enabled = true
	env.fog_density = 0.005
	env.fog_light_color = Color("ffd3ae")
	env.fog_light_energy = 0.67
	env.fog_sky_affect = 0.12
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54, -28, 0)
	sun.light_color = Color("ffddac")
	sun.light_energy = 0.94
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55
	sun.shadow_normal_bias = 0.7
	add_child(sun)
	for side: int in [-1, 1]:
		_light(Vector3(side * 3.35, 3.1, 8.52), "ffb257", 1.65, 5.1)
		_light(Vector3(side * 5.7, 5.9, -5), "ffcf83", 1.44, 8.8)
	_light(Vector3(0, 7, -9), "ffe3bf", 1.95, 10.6)
	_light(Vector3(0, 4.3, 2.8), "b0e8ff", 1.22, 7.3)

func _light(pos: Vector3, color: String, energy: float, radius: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = Color(color)
	light.light_energy = energy
	light.omni_range = radius
	add_child(light)

func _solid(pos: Vector3, size: Vector3, yaw := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = yaw
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	return body

func _forecourt(facade: Frontage) -> void:
	_solid(Vector3(0, -0.1, 6), Vector3(30, 0.2, 44))
	_solid(Vector3(0, 5.3, 28.3), Vector3(30, 10.6, 1))
	for side: int in [-1, 1]:
		_solid(Vector3(side * 15.4, 5.3, 17.4), Vector3(1, 10.6, 20.8))
	facade.build(m)

func _shell() -> void:
	m.at(self)
	m.put(Vector3(0, -0.1, -4.5), Vector3(20, 0.2, 23), M.CREAM, M.INLAY)
	m.put(Vector3(0, -0.1, 23), Vector3(48, 0.2, 32), 0xb9a490, M.PAVING)
	_solid(Vector3(0, 6.95, 6.5), Vector3(4, 7.3, 1))
	m.put(Vector3(0, 6.95, 6.5), Vector3(4, 7.3, 1), M.RED, M.BRICK)
	for side: int in [-1, 1]:
		var wing := Vector3(side * 12.6, 5.3, 6.5)
		var size := Vector3(21.2, 10.6, 1)
		_solid(wing, size)
		m.put(wing, size, M.RED, M.BRICK)
		_solid(Vector3(side * 8.8, 0.62, 18), Vector3(6.5, 1.24, 14))
		_solid(Vector3(side * 10.5, 5.3, 7.37), Vector3(17, 10.6, 0.74))
		m.put(Vector3(side * 10.5, 5.3, -5), Vector3(1, 10.6, 22), 0xae6249, M.BRICK)
		_solid(Vector3(side * 10.5, 5.3, -5), Vector3(1.34, 10.6, 22))
	m.put(Vector3(0, 5.3, -16.5), Vector3(22, 10.6, 1), 0xae6249, M.BRICK)
	_solid(Vector3(0, 5.3, -16.5), Vector3(22, 10.6, 1.34))
	for side: int in [-1, 1]:
		_bays(Vector3(side * 10, 0, -5), -side * PI / 2, 22)
	_bays(Vector3(0, 0, -16), 0, 20)
	_bays(Vector3(0, 0, 6), PI, 20, true)

func _bays(origin: Vector3, yaw: float, width: float, entrance := false) -> void:
	m.at(self, origin, yaw)
	for y in [4.08, 6.15, 10.39]:
		m.put(Vector3(0, y, 0), Vector3(width, 0.26, 0.33), M.SAND)
		m.put(Vector3(0, y + 0.13, 0), Vector3(width, 0.085, 0.42), M.CREAM)
	var pitch := width / 5
	for i in range(-2, 3):
		var x := i * pitch
		m.window(Vector3(x, 6.62, 0.02), 1.33, 1.94, 0x66a1b7 if i % 2 else 0xffc787)
		if entrance and i == 0:
			for side: int in [-1, 1]:
				m.column(Vector3(side * 2.31, 0, 0.16), 3.4, 0.39)
			m.put(Vector3(0, 3.53, 0.08), Vector3(5.18, 0.46, 0.52), M.CREAM)
		else:
			var offset := Vector3(x, 1.99, 0.17)
			var facing := Basis(Vector3.UP, yaw)
			var wall := _solid(origin + facing * offset, Vector3(pitch, 3.98, 0.34), yaw)
			scenery.append(wall)
			m.at(wall, -offset)
			m.put(Vector3(x, 1.99, 0.007), Vector3(pitch, 3.98, 0.07), 0xb68967)
			m.window(Vector3(x, 0.45, 0.08), 1.16, 1.82, 0x345368)
			m.put(Vector3(x, 0.17, 0.06), Vector3(pitch, 0.34, 0.23), M.IRON)
			m.at(self, origin, yaw)
		m.disc(Vector3(x, 5.12, 0.04), 1.25, 0.13, M.SAND, M.STONE)
		m.disc(Vector3(x, 5.12, 0.11), 0.96, 0.08, M.PATINA)
		m.put(Vector3(x, 5.12, 0.15), Vector3(0.44, 0.44, 0.09), M.GOLD, M.COPPER, M.BOX, Basis(Vector3.BACK, PI / 4))
	for i in range(-2, 2):
		var x := (i + 0.5) * pitch
		m.column(Vector3(x, 6.31, 0.12), 3.99, 0.46)

func _glasshouse() -> void:
	m.at(self)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.47, 0.85, 0.98, 0.17)
	glass.roughness = 0.18
	var pane := BoxMesh.new()
	pane.size = Vector3(10.54, 0.04, 22.12)
	pane.material = glass
	for side: int in [-1, 1]:
		var roof := MeshInstance3D.new()
		roof.mesh = pane
		roof.position = Vector3(side * 5.01, 12.27, -5)
		roof.rotation.z = -side * atan(0.32)
		roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(roof)
		for i in range(1, 6):
			m.put(Vector3(side * 2 * i, 13.85 - i * 0.64, -5), Vector3(0.09, 0.1, 22), M.PATINA, M.COPPER)
		m.put(Vector3(0, 10.58, -5 + side * 11.04), Vector3(10, 3.2, 0.21), M.RED, M.BRICK, M.GABLE)
	m.put(Vector3(0, 13.85, -5), Vector3(0.27, 0.25, 22.4), M.GOLD, M.COPPER)
	for i in 7:
		var z := -16 + i * 22.0 / 6
		m.put(Vector3(0, 10.57, z), Vector3(20, 0.17, 0.16), M.IRON, M.COPPER)
		for side: int in [-1, 1]:
			m.beam(Vector3(0, 13.79, z), Vector3(side * 10, 10.59, z), 0.18, M.PATINA)
			for j in 4:
				var head := Vector3(side * 2.5 * j, 13.79 - j * 0.8, z)
				var foot := Vector3(head.x, 10.57, z)
				if side > 0 or j > 0:
					m.beam(foot, head, 0.09, M.GOLD)
					m.disc(foot, 0.35, 0.19, M.GOLD)
				if j < 3:
					m.beam(foot + Vector3.RIGHT * side * 2.5, head, 0.094, M.PATINA)
			if i % 2:
				var drop := Vector3(side * 5.0, 10.57, z)
				m.beam(drop, drop - Vector3.UP * 1.28, 0.05, M.IRON)
				m.put(drop - Vector3.UP * 1.56, Vector3.ONE * 0.66, M.LAMP, M.GLOW, M.BALL)
				m.put(drop - Vector3.UP * 1.22, Vector3(1.13, 0.44, 1.13), M.PATINA, M.COPPER, M.SPIRE)

func _gallery(pos: Vector3, yaw: float, tint: int, glow: int) -> void:
	var gallery := Node3D.new()
	gallery.position = pos
	gallery.rotation.y = yaw
	add_child(gallery)
	galleries.append(gallery)
	m.at(gallery)
	m.put(Vector3(0, -0.19, 0), Vector3(10, 0.38, 3.5), M.CREAM)
	m.put(Vector3(0, -0.2, 1.751), Vector3(10, 0.22, 0.055), tint)
	for y in [-0.31, -0.09]:
		m.put(Vector3(0, y, 1.762), Vector3(10, 0.038, 0.07), M.GOLD, M.COPPER)
	for i in 4:
		var x := (i - 1.5) * 3.16
		m.column(Vector3(x, 0, -1.37), 2.07, 0.32)
		m.put(Vector3(x, 0.31, 1.58), Vector3(0.26, 0.62, 0.26), M.CREAM)
		m.put(Vector3(x, 0.7, 1.58), Vector3.ONE * 0.23, M.GOLD, M.COPPER, M.BALL)
	for i in range(-1, 2):
		var spring := Vector3(i * 3.16, 2.07, -1.37)
		m.put(spring, Vector3(1.58, 1.58, 0.36), M.CREAM, M.STONE, M.ARCH)
		m.put(spring + Vector3.UP * 1.51, Vector3(0.32, 0.42, 0.47), M.GOLD, M.COPPER)
		_banner(spring + Vector3(0, 0.03, 0.28), tint, glow)
	for i in 30:
		var foot := Vector3((i - 14.5) * 0.316, 0, 1.58)
		m.put(foot + Vector3.UP * 0.23, Vector3(0.047, 0.46, 0.047), M.IRON, M.COPPER)
		m.put(foot + Vector3.UP * 0.2, Vector3(0.11, 0.11, 0.1), M.GOLD, M.COPPER, M.BOX, Basis(Vector3.BACK, PI / 4))
	m.put(Vector3(0, 0.47, 1.58), Vector3(9.63, 0.08, 0.12), M.GOLD, M.COPPER)
	for side: int in [-1, 1]:
		m.put(Vector3(side * 4.74, 0.47, 0.08), Vector3(0.12, 0.08, 2.98), M.GOLD, M.COPPER)
	for x in [-3.3, 0.0, 3.3]:
		var panel := _solid(gallery.transform * Vector3(x, -2.19, 1), Vector3(3.3, 3.62, 0.68), yaw)
		panels.append(panel)
		m.at(panel)
		_panel(tint, glow)

func _banner(center: Vector3, tint: int, glow: int) -> void:
	m.put(center, Vector3(1.24, 2.14, 0.07), tint)
	m.put(center - Vector3.UP * 1.07, Vector3(0.62, 0.53, 0.07), tint, M.STONE, M.GABLE, Basis(Vector3.BACK, PI))
	m.put(center + Vector3.UP * 1.09, Vector3(1.59, 0.1, 0.12), M.GOLD, M.COPPER)
	for side: int in [-1, 1]:
		m.put(center + Vector3(side * 0.54, 0, 0.04), Vector3(0.04, 2.09, 0.025), M.GOLD, M.COPPER)
	_seal(center + Vector3.BACK * 0.09, 0.42, glow)

func _seal(hub: Vector3, radius: float, glow: int) -> void:
	m.disc(hub, radius * 2, 0.09, M.GOLD)
	m.disc(hub + Vector3.BACK * 0.053, radius * 1.84, 0.034, M.IRON)
	var n := galleries.size() + 2
	for i in n:
		var angle := TAU * i / n
		var start := hub + Vector3.BACK * 0.096
		var a := Vector3.UP.rotated(Vector3.BACK, angle) * radius * 0.81
		var b := a.rotated(Vector3.BACK, TAU / n)
		m.beam(start + a, start + b, radius * 0.092, glow, M.GLOW)
		m.put(start + a, Vector3.ONE * radius * 0.19, M.CREAM, M.GLOW, M.BALL)
	m.put(hub + Vector3.BACK * 0.13, Vector3(radius * 0.39, radius * 0.39, 0.075), glow, M.GLOW, M.BOX, Basis(Vector3.BACK, PI / 4))

func _panel(tint: int, glow: int) -> void:
	m.put(Vector3(0, 0, -0.09), Vector3(3.3, 3.62, 0.49), 0x544052, M.BRICK)
	var spring := Vector3(0, 0.23, 0.18)
	m.put(spring, Vector3(1.43, 1.43, 0.26), M.SAND, M.STONE, M.ARCH)
	m.put(spring, Vector3(1.24, 1.24, 0.08), tint, M.COPPER, M.FAN)
	m.put(Vector3(0, -0.74, 0.18), Vector3(2.48, 1.94, 0.08), tint, M.COPPER)
	m.put(Vector3(0, -1.67, 0), Vector3(3.3, 0.28, 0.66), M.SAND)
	for side: int in [-1, 1]:
		m.column(Vector3(side * 1.41, -1.81, 0.16), 2.04, 0.3)
		m.put(Vector3(side * 1.41, -0.79, 0.31), Vector3(0.045, 1.43, 0.034), glow, M.GLOW)
		m.disc(Vector3(side * 1.08, 0, 0.265), 0.18, 0.06, M.LAMP, M.GLOW)
		for y in [-1.23, 1.24]:
			m.beam(Vector3(side * 1.09, 0, 0.25), Vector3(0, y, 0.25), 0.046, glow, M.GLOW)
	_seal(Vector3(0, 0, 0.29), 0.74, glow)

func _bench(pos: Vector3, yaw: float) -> void:
	var bench := _solid(pos, Vector3(2.46, 1.08, 0.68), yaw)
	scenery.append(bench)
	m.at(bench)
	for i in 4:
		m.put(Vector3(0, -0.05, -0.228 + 0.153 * i), Vector3(2.46, 0.078, 0.134), 0xa65733)
	for y in [0.21, 0.43]:
		m.put(Vector3(0, y, -0.26), Vector3(2.46, 0.19, 0.085), 0x9b492a)
	for x in [-0.97, 0.97]:
		m.put(Vector3(x, 0, -0.315), Vector3(0.09, 1.08, 0.09), M.IRON, M.COPPER)
		m.put(Vector3(x, -0.29, 0.21), Vector3(0.1, 0.5, 0.1), M.IRON, M.COPPER)
		m.put(Vector3(x, -0.13, 0), Vector3(0.11, 0.09, 0.63), M.GOLD, M.COPPER)

func _urn(pos: Vector3) -> void:
	var urn := _solid(pos, Vector3(1.06, 2.02, 1.06))
	scenery.append(urn)
	m.at(urn)
	m.put(Vector3(0, -0.55, 0), Vector3(0.86, 0.92, 0.86), M.PATINA, M.COPPER, M.DRUM)
	for y in [-0.92, -0.13]:
		m.put(Vector3(0, y, 0), Vector3(1.02, 0.12, 1.02), M.GOLD, M.COPPER, M.DRUM)
	for i in 12:
		var turn := Basis(Vector3.UP, 2.4 * i) * Basis(Vector3.RIGHT, 0.26 + 0.087 * i)
		m.put(Vector3.DOWN * 0.12 + turn.y * 0.49, Vector3(0.29, 1.42 - 0.051 * i, 0.18), 0x579451 if i % 2 else 0x2e704d, M.STONE, M.BALL, turn)
