extends Node3D

enum { BLOCK, DRUM, OVAL, HOOP, BELL }
const INK = 0x18202b
const COPPER = 0x277875
const BRASS = 0xc58237
const GOLD = 0xffc867
const WINE = 0x861e38
const IVORY = 0xffe6af
const MINT = 0x5effea
const AMBER = 0xff9027
const GLASS = 0x0b3546
const FACE = Basis(Vector3.RIGHT, PI / 2)
const HOURS = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
const FINISH = """
shader_type spatial;
uniform float power;
uniform float life;
varying vec2 dial;
void vertex() {
    dial = VERTEX.xy;
}
void fragment() {
    vec3 c = COLOR.rgb;
    float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
    float metal = UV2.x;
    ALBEDO = c;
    METALLIC = 0.48 * metal;
    ROUGHNESS = 0.47 - 0.19 * metal;
    EMISSION = c * (0.19 + rim * rim * 0.48);
    if (UV2.y != 0.0) {
        ALBEDO = vec3(0.018, 0.028, 0.035);
        EMISSION = vec3(0.0);
        if (life > 0.0 && life + 0.5 > UV2.y) {
            if (UV2.y < -1.5) {
                float r = length(dial) / 0.62;
                float aura = pow(max(0.0, 1.0 - r), 2.0) + 0.32 * pow(r, 8.0);
                EMISSION = c * 0.64 + mix(vec3(0.0, 0.64, 0.61), vec3(1.0, 0.38, 0.04), power) * aura * (1.0 + power * 3.0);
            } else {
                EMISSION = mix(c, vec3(1.0, 0.87, 0.53), power) * (1.35 + power * 2.0);
            }
        }
    }
}
"""

var _paint = ShaderMaterial.new()
var _light = OmniLight3D.new()
var _shapes: Array[Array] = []
var _stream = SurfaceTool.new()
var _body: Node3D
var _head: Node3D
var _tassel: Node3D
var _hour: Node3D
var _minute: Node3D
var _wheels: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _rings: Array[Node3D] = []

func _ready() -> void:
	var shader = Shader.new()
	shader.code = FINISH
	_paint.shader = shader
	var drum = CylinderMesh.new()
	drum.height = 1
	drum.radial_segments = 32
	var bell = drum.duplicate()
	bell.top_radius = 0.32
	var oval = SphereMesh.new()
	oval.radial_segments = 16
	oval.rings = 8
	var hoop = TorusMesh.new()
	hoop.outer_radius = 0.5
	hoop.inner_radius = 0.435
	hoop.rings = 36
	hoop.ring_segments = 8
	for shape in [BoxMesh.new(), drum, oval, hoop, bell]:
		_shapes.append(shape.get_mesh_arrays())
	_stream.begin(Mesh.PRIMITIVE_TRIANGLES)
	_mantle()
	_clock()
	_body = _mount(self, Vector3.ZERO, _bake())
	_hour = _hand(0.32, WINE, 0.73)
	_minute = _hand(0.44, INK, 0.765)
	_mask()
	_head = _mount(_body, Vector3(0, 1.37, 0.15), _bake())
	_piece(Vector3(0, -0.15, 0), Vector3(0.026, 0.3, 0.026), GOLD, DRUM)
	_piece(Vector3(0, -0.4, 0), Vector3(0.12, 0.23, 0.12), AMBER, BELL)
	_piece(Vector3(0, -0.29, 0), Vector3.ONE * 0.115, BRASS, OVAL)
	_tassel = _mount(_head, Vector3(0.86, 0.56, 0), _bake())
	_clockwork()
	_light.position = Vector3(0, 0.12, 1.18)
	_light.omni_range = 2.9
	_body.add_child(_light)
	_shapes.clear()
	pose(0, 0, 6)

func pose(time: float, charge: float, life: int) -> void:
	var off = life == 0
	var fold = 1.0 - smoothstep(0.24, 0.9, time)
	var wind = 0.0 if off else smoothstep(0.0, 0.88, charge)
	var flare = 0.0 if off else smoothstep(0.82, 1.0, charge)
	var power = wind * 0.52 + flare * 0.48
	var sway = 0.0 if off else sin(time * 2.6)
	_body.position.y = 1.9 + sway * 0.08 + wind * 0.12 - 4.12 * (1.0 - smoothstep(0.0, 0.76, time))
	_body.rotation.x = 0.18 if off else 0.04 * sway - wind * 0.1 + flare * 0.18
	_head.rotation = Vector3(0.72, 0, -0.17) if off else Vector3(0.11 + 0.57 * fold + 0.17 * wind - 0.31 * flare, 0.13 * sin(1.8 * time), sway * 0.06)
	_tassel.rotation.z = -0.17 if off else 0.22 * sin(4.0 * time) + wind * 0.36
	_paint.set_shader_parameter("power", power)
	_paint.set_shader_parameter("life", float(life))
	_light.light_color = Color("67f9ff").lerp(Color("ffac4f"), power)
	_light.light_energy = 0.0 if off else 0.12 + power * 0.31 + flare * 1.65
	if not off:
		_hour.rotation.z = 1.03 - time * 0.045 - wind * PI
		_minute.rotation.z = -1.02 - time * 0.54 - power * TAU * 2.0
	for i in 2:
		var side = 1 - 2 * i
		var beat = sin(time * 2.1 + i * 2.6)
		_wheels[i].position.y = 1.09 - 0.55 * fold
		if not off:
			_wheels[i].rotation.z = side * (0.64 * time + power * PI)
			_rings[i].rotation = Vector3(0.15 * sway, side * (time * 1.4 + power * TAU), side * (0.17 + fold))
		_arms[i].rotation.z = 0.09 if off else 0.38 + 0.1 * beat + 0.33 * wind - 0.88 * fold
		_elbows[i].rotation = Vector3(-0.15, 0, -0.08) if off else Vector3(-0.8 + 0.14 * beat - 1.9 * wind + flare, 0, -0.36 + 0.7 * wind - 0.58 * fold)

func _piece(pos: Vector3, size: Vector3, tint: int, shape: int = BLOCK, turn: Basis = Basis.IDENTITY, bulb: int = 0) -> void:
	var geometry = _shapes[shape]
	var points: PackedVector3Array = geometry[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = geometry[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = geometry[Mesh.ARRAY_INDEX]
	var metal = tint == BRASS or tint == GOLD or tint == COPPER
	if tint == GLASS:
		bulb = -2
	elif tint == MINT:
		bulb = -1
	_stream.set_color(Color.hex((tint << 8) | 255))
	_stream.set_uv2(Vector2(float(metal), bulb))
	for i in indices:
		_stream.set_normal(turn * (normals[i] / size).normalized())
		_stream.add_vertex(pos + turn * (points[i] * size))

func _bake() -> ArrayMesh:
	var mesh = _stream.commit()
	_stream.begin(Mesh.PRIMITIVE_TRIANGLES)
	return mesh

func _mount(parent: Node3D, pos: Vector3, mesh: Mesh) -> MeshInstance3D:
	var part = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _paint
	part.position = pos
	parent.add_child(part)
	return part

func _disc(pos: Vector3, diameter: float, depth: float, tint: int) -> void:
	_piece(pos, Vector3(diameter, depth, diameter), tint, DRUM, FACE)

func _band(y: float, diameter: float, height: float, tint: int, shape: int = DRUM) -> void:
	_piece(Vector3(0, y, 0), Vector3(diameter, height, diameter), tint, shape)

func _mantle() -> void:
	_piece(Vector3(0, 0.14, 0), Vector3(1.94, 1.81, 1.21), WINE, OVAL)
	_piece(Vector3(0, -0.48, -0.08), Vector3(1.72, 0.89, 1.15), WINE, BELL)
	_piece(Vector3(0, -0.89, -0.08), Vector3(1.74, 0.075, 1.18), BRASS, DRUM)
	_band(-1.04, 1.06, 0.24, COPPER)
	_band(-1.18, 0.76, 0.13, BRASS)
	_band(-1.32, 0.43, 0.24, INK)
	_band(-1.48, 0.32, 0.32, MINT, OVAL)
	for s in [-1, 1]:
		var lapel = Basis(Vector3.BACK, s * 0.45)
		_piece(Vector3(s * 0.56, 0.85, 0.1), Vector3(1.17, 0.45, 0.91), WINE, OVAL, lapel)
		_piece(Vector3(s * 0.53, 0.94, 0.34), Vector3(1.08, 0.23, 0.47), IVORY, OVAL, lapel)
		for i in 8:
			var x = 0.12 * (i + 1)
			var pos = Vector3(s * x, 0.8 + 0.32 * x * x, 0.69 - x * 0.19)
			_piece(pos, Vector3(0.19, 0.135, 0.16), GOLD, HOOP, lapel * FACE if i % 2 == 0 else lapel)
	_disc(Vector3(0, 0.83, 0.72), 0.25, 0.11, BRASS)
	_piece(Vector3(0, 0.83, 0.8), Vector3(0.13, 0.13, 0.08), MINT, BLOCK, Basis(Vector3.BACK, PI / 4))

func _clock() -> void:
	_disc(Vector3(0, 0, 0.4), 1.62, 0.34, BRASS)
	_disc(Vector3(0, 0, 0.575), 1.54, 0.08, INK)
	_piece(Vector3(0, 0, 0.59), Vector3(1.36, 1.05, 1.36), GOLD, HOOP, FACE)
	_disc(Vector3(0, 0, 0.61), 1.245, 0.075, GLASS)
	for i in 12:
		var turn = Basis(Vector3.BACK, -i * PI / 6)
		var word: String = HOURS[i]
		for j in word.length():
			var letter = word[j]
			var x = (j - (word.length() - 1) * 0.5) * 0.067
			if letter == "I":
				_piece(turn * Vector3(x, 0.49, 0.66), Vector3(0.021, 0.116, 0.014), IVORY, BLOCK, turn, -1)
			else:
				for s in [-1, 1]:
					var offset = s * 0.016 if letter == "V" else 0.0
					_piece(turn * Vector3(x + offset, 0.49, 0.66), Vector3(0.016, 0.12, 0.014), IVORY, BLOCK, turn * Basis(Vector3.BACK, -s * 0.24), -1)
		for j in 5:
			var tick = turn * Basis(Vector3.BACK, -j * PI / 30)
			_piece(tick * Vector3(0, 0.59, 0.66), Vector3(0.014, 0.052 if j == 0 else 0.024, 0.01), GOLD, BLOCK, tick)
		var stud = Basis(Vector3.BACK, (i - 2.5) * PI / 6) * Vector3(0, -0.714, 0.63)
		_disc(stud, 0.164, 0.06, BRASS)
		_piece(stud + Vector3.BACK * 0.035, Vector3(0.127, 0.127, 0.087), AMBER if i < 6 else GOLD, OVAL, Basis.IDENTITY, i + 1 if i < 6 else 0)
	_disc(Vector3(0, 0, 0.753), 0.16, 0.124, BRASS)
	_disc(Vector3(0, 0, 0.823), 0.095, 0.028, MINT)

func _hand(length: float, tint: int, z: float) -> Node3D:
	_piece(Vector3(0, length * 0.5 - 0.06, 0), Vector3(0.044, length + 0.12, 0.022), GOLD)
	_piece(Vector3(0, length - 0.04, 0), Vector3(0.094, 0.094, 0.024), GOLD, BLOCK, Basis(Vector3.BACK, PI / 4))
	_piece(Vector3(0, length - 0.04, 0.014), Vector3(0.057, 0.057, 0.009), tint, BLOCK, Basis(Vector3.BACK, PI / 4))
	return _mount(_body, Vector3(0, 0, z), _bake())

func _mask() -> void:
	_piece(Vector3.ZERO, Vector3(0.98, 0.91, 0.85), COPPER, OVAL)
	_piece(Vector3(0, -0.26, 0.2), Vector3(0.57, 0.39, 0.48), BRASS, OVAL)
	for i in range(-2, 3):
		_piece(Vector3(0.065 * i, -0.295, 0.412), Vector3(0.035, 0.14, 0.055), INK)
	for s in [-1, 1]:
		var eye = Vector3(0.215 * s, 0.05, 0.385)
		_disc(eye, 0.398, 0.165, BRASS)
		_disc(eye + Vector3.BACK * 0.088, 0.326, 0.035, INK)
		_piece(eye + Vector3.BACK * 0.108, Vector3(0.254, 0.236, 0.128), MINT, OVAL)
		_disc(eye + Vector3(-s * 0.033, -0.022, 0.168), 0.104, 0.028, INK)
		_disc(eye + Vector3(-s * 0.033 - 0.026, 0.014, 0.185), 0.043, 0.012, IVORY)
		var brow = Basis(Vector3.BACK, s * 0.33)
		_piece(eye + Vector3(0, 0.124, 0.164), Vector3(0.465, 0.109, 0.12), INK, BLOCK, brow)
		_piece(eye + Vector3(0, 0.178, 0.166), Vector3(0.47, 0.034, 0.125), GOLD, BLOCK, brow)
		_piece(Vector3(s * 0.21, -0.194, 0.48), Vector3(0.5, 0.161, 0.177), IVORY, OVAL, Basis(Vector3.BACK, -s * 0.24))
		_piece(Vector3(s * 0.414, -0.184, 0.469), Vector3(0.211, 0.093, 0.102), IVORY, OVAL, Basis(Vector3.BACK, s * 0.7))
	_piece(Vector3(0, -0.092, 0.532), Vector3(0.18, 0.237, 0.223), GOLD, OVAL)
	_band(0.388, 1.02, 0.26, INK)
	_band(0.295, 1.03, 0.061, WINE)
	_band(0.261, 1.04, 0.021, GOLD)
	var board = Basis(Vector3.UP, PI / 4)
	_piece(Vector3(0, 0.53, 0), Vector3(1.27, 0.083, 1.27), INK, BLOCK, board)
	_piece(Vector3(0, 0.578, 0), Vector3(1.28, 0.026, 1.28), BRASS, BLOCK, board)
	_piece(Vector3(0, 0.611, 0), Vector3(1.26, 0.042, 1.26), WINE, BLOCK, board)
	_band(0.645, 0.149, 0.074, GOLD, OVAL)

func _clockwork() -> void:
	_piece(Vector3.ZERO, Vector3(1, 2, 1), BRASS, HOOP, FACE)
	_disc(Vector3.ZERO, 0.28, 0.16, COPPER)
	for i in 16:
		var turn = Basis(Vector3.BACK, i * PI / 8)
		_piece(turn * Vector3(0, 0.5, 0), Vector3(0.108, 0.128, 0.119), GOLD, BLOCK, turn)
		if i % 2 == 0:
			_piece(turn * Vector3(0, 0.28, 0), Vector3(0.069, 0.41, 0.075), BRASS, BLOCK, turn)
	var wheel = _bake()
	_band(0, 1.48, 1.65, GOLD, HOOP)
	for i in 12:
		var turn = Basis(Vector3.UP, i * PI / 6)
		_piece(turn * Vector3(0, 0, 0.7), Vector3(0.115, 0.111, 0.205), MINT if i % 3 == 0 else COPPER, BLOCK, turn)
	var ring = _bake()
	_band(0, 0.73, 0.73, WINE, OVAL)
	_band(-0.07, 0.743, 0.105, BRASS)
	_disc(Vector3(0, 0.025, 0.335), 0.323, 0.103, GOLD)
	_disc(Vector3(0, 0.025, 0.394), 0.245, 0.048, COPPER)
	_disc(Vector3(0, 0.025, 0.425), 0.109, 0.037, MINT)
	_band(-0.44, 0.366, 0.5, INK)
	for i in 3:
		_band(-0.34 - i * 0.119, 0.44 - i * 0.027, 0.084, COPPER)
	var upper = _bake()
	_gauntlet()
	var lower = _bake()
	for i in 2:
		var side = Node3D.new()
		_body.add_child(side)
		side.scale.x = 1 - i * 2
		_wheels.append(_mount(side, Vector3(0.88, 1.09, -0.37), wheel))
		_arms.append(_mount(side, Vector3(1.05, 0.58, 0), upper))
		_elbows.append(_mount(_arms[i], Vector3(0, -0.755, 0), lower))
		var orbit = _mount(_body, Vector3(0, -1.22 - i * 0.236, 0), ring)
		orbit.scale = Vector3.ONE * (1.0 - 0.36 * i)
		_rings.append(orbit)

func _gauntlet() -> void:
	_band(0, 0.461, 0.461, BRASS, OVAL)
	_band(-0.39, 0.505, 0.52, WINE, BELL)
	_band(-0.235, 0.41, 0.072, COPPER)
	_band(-0.556, 0.515, 0.053, GOLD)
	_band(-0.65, 0.537, 0.126, BRASS)
	_band(-0.719, 0.391, 0.072, INK)
	_piece(Vector3(0, -0.84, 0), Vector3(0.459, 0.351, 0.292), COPPER, OVAL)
	_disc(Vector3(0, -0.836, 0.132), 0.19, 0.058, BRASS)
	_disc(Vector3(0, -0.836, 0.172), 0.123, 0.036, MINT)
	for i in range(-1, 2):
		var knuckle = Vector3(0.139 * i, -1.0 + absf(i) * 0.038, 0)
		_piece(knuckle, Vector3(0.128, 0.199, 0.131), BRASS, OVAL)
		_piece(knuckle + Vector3(0, -0.108, 0.055), Vector3(0.118, 0.186, 0.114), GOLD, OVAL, Basis(Vector3.RIGHT, -0.79))
	_piece(Vector3(-0.186, -0.887, 0.113), Vector3(0.144, 0.245, 0.142), GOLD, OVAL, Basis(Vector3.RIGHT, -0.45))
