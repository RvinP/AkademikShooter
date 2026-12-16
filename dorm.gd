extends Node3D

enum { PAINT, PLASTER, TILE, WOOD, FABRIC, STEEL, GLOW, GLASS, PARQUET }
enum { BLOCK, ROUND, SOFT }

const INK = 0x182627
const IVORY = 0xede3c9
const BRASS = 0xbe8644
const TRIM = 0x254545
const OAK = 0xa6643c
const WALL = 0xd5cfb9
const GREEN = 0x397675
const YELLOW = 0xffb91b

const SURFACE = """
shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    vec3 n = abs(NORMAL);
    UV = n.y > 0.7 ? VERTEX.xz : (n.x > n.z ? VERTEX.zy : VERTEX.xy);
}

float noise_at(vec2 p) {
    return texture(grain, p).r - 0.5;
}

float seam(vec2 grid, float width) {
    vec2 d = abs(fract(grid + 0.5) - 0.5);
    vec2 aa = fwidth(grid) * 0.6 + 0.0001;
    vec2 edge = 1.0 - smoothstep(vec2(width) - aa, vec2(width) + aa, d);
    return max(edge.x, edge.y);
}

void fragment() {
    int kind = int(UV2.x + 0.5);
    vec3 c = COLOR.rgb;
    float grain_fine = noise_at(UV * 2.4);
    float fleck = noise_at(UV * 0.47);
    float cloud = noise_at(UV * 0.018) + 0.55 * noise_at(UV * 0.063);
    float rough = 0.64;
    c *= 1.0 + grain_fine * 0.14 + fleck * 0.065;
    if (kind == 1) {
        float foot = 1.0 - smoothstep(0.0, 0.32, world.y + cloud * 0.16);
        float wear = smoothstep(0.42, 0.72, cloud + fleck * 0.5 + foot * 0.42);
        c *= 1.0 + 0.21 * cloud + grain_fine * 0.16 - foot * 0.28;
        c = mix(c, vec3(0.31, 0.26, 0.18), wear * 0.49);
        c *= 1.0 - 0.28 * smoothstep(2.78, 3.02, world.y);
        rough = world.y < 1.25 ? 0.37 : 0.87;
    } else if (kind == 2 || kind == 8) {
        vec2 grid;
        if (kind == 2) {
            grid = world.xz / 0.4 + vec2(0.5, 0.0);
            float edge = abs(world.x);
            if (edge > 1.4) { c = vec3(0.225, 0.315, 0.30); }
            if (abs(edge - 1.33) < 0.018) { c = vec3(0.62, 0.42, 0.23); }
            c *= 1.0 - 0.38 * smoothstep(1.63, 1.85, edge);
            c *= 1.0 + fleck * 0.31 + grain_fine * 0.48;
        } else {
            grid = world.xz / vec2(0.84, 0.14);
            grid.x += floor(grid.y) * 0.37;
            c *= 1.0 + noise_at(UV * vec2(0.03, 0.82)) * 0.37;
        }
        float slab = textureLod(grain, (floor(grid) + 0.5) / 256.0, 0.0).r;
        c *= 0.90 + 0.2 * slab + 0.11 * cloud;
        c *= 1.0 - 0.44 * seam(grid, 0.006);
        rough = 0.31 + 0.07 * cloud + slab * 0.08;
        NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(fleck, 0.0, grain_fine, 0.0)).xyz * 0.042);
    } else if (kind == 3) {
        vec2 p = UV + 0.015 * cloud;
        c *= 1.0 + 0.32 * noise_at(p * vec2(0.025, 0.62)) + 0.18 * cloud;
        rough = 0.47;
    } else if (kind == 4) {
        c *= 1.0 + 0.16 * cloud + 0.35 * grain_fine;
        rough = 0.96;
    } else if (kind == 5) {
        METALLIC = 0.46;
        rough = 0.32 + fleck * 0.13;
    } else if (kind == 6) {
        EMISSION = c * 1.32;
        c = vec3(0.0);
    } else if (kind == 7) {
        vec3 ray = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
        vec2 p = UV + vec2(ray.x - ray.z, ray.y) * 0.53;
        vec3 sky = mix(vec3(0.12, 0.27, 0.42), vec3(0.025, 0.067, 0.16), smoothstep(-0.2, 0.75, p.y));
        for (int i = 0; i < 2; i++) {
            vec2 b = p * (1.45 - float(i) * 0.53) + float(i) * vec2(3.35, 0.32);
            float roof = textureLod(grain, vec2(floor(b.x) + 0.5, 0.5) / 256.0, 0.0).r;
            if (b.y < roof * 0.58 - 0.13 && fract(b.x) < 0.94) {
                vec2 pane = b * vec2(8.0, 6.0);
                float light = textureLod(grain, (floor(pane) + 0.5) / 256.0, 0.0).r;
                sky = vec3(0.037, 0.077, 0.133) * (1.25 - float(i) * 0.53);
                if (light > 0.73 && all(lessThan(abs(fract(pane) - 0.5), vec2(0.23, 0.28)))) {
                    sky = (light > 0.88 ? vec3(0.96, 0.61, 0.28) : vec3(0.44, 0.6, 0.85)) * (light - 0.55) * 1.6;
                }
            }
        }
        EMISSION = sky + 0.024 * cloud + 0.027 * noise_at(UV * vec2(0.81, 0.017));
        c = vec3(0.027, 0.05, 0.074);
        rough = 0.19;
    }
    ALBEDO = c;
    ROUGHNESS = rough;
}
"""

var _streams: Dictionary[Node3D, SurfaceTool] = {}
var _shapes: Array[Array] = []
var _rng = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 217218
	var cylinder = CylinderMesh.new()
	cylinder.radial_segments = 12
	cylinder.rings = 0
	cylinder.height = 1.0
	var sphere = SphereMesh.new()
	sphere.radial_segments = 16
	sphere.rings = 8
	_shapes = [BoxMesh.new().get_mesh_arrays(), cylinder.get_mesh_arrays(), sphere.get_mesh_arrays()]
	_environment()
	_layout()
	_finish_meshes()

func _layout() -> void:
	_shell(Vector3(0, 0, -3), 3.7, 20.0, TILE)
	_wall(Vector3(0, 1.5, 7.1), Vector3(3.7, 3, 0.2))
	_corridor()
	_room(-1, 0.0, 5.5, 3.0, "217")
	_room(1, -9.0, -3.0, -5.0, "218")
	_locker()
	_pallet()
	_station(Vector3(6.36, 1.45, -5), "power", "Zasilanie")
	_hall()

func _finish_meshes() -> void:
	var pixels = PackedByteArray()
	pixels.resize(256 * 256)
	for i in pixels.size():
		pixels[i] = _rng.randi() & 255
	var image = Image.create_from_data(256, 256, false, Image.FORMAT_L8, pixels)
	image.generate_mipmaps()
	var shader = Shader.new()
	shader.code = SURFACE
	var mat = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain", ImageTexture.create_from_image(image))
	for host in _streams:
		var visual = MeshInstance3D.new()
		visual.mesh = _streams[host].commit()
		visual.material_override = mat
		host.add_child(visual)
	_streams.clear()
	_shapes.clear()

func _piece(host: Node3D, pos: Vector3, size: Vector3, tint: int, finish: int = PAINT, turn: Basis = Basis.IDENTITY, profile: int = BLOCK) -> void:
	if not _streams.has(host):
		var stream = SurfaceTool.new()
		stream.begin(Mesh.PRIMITIVE_TRIANGLES)
		_streams[host] = stream
	var st: SurfaceTool = _streams[host]
	var shape: Array = _shapes[profile]
	var points: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = shape[Mesh.ARRAY_NORMAL]
	var triangles: PackedInt32Array = shape[Mesh.ARRAY_INDEX]
	st.set_color(Color.hex((tint << 8) | 255))
	st.set_uv2(Vector2(finish, 0))
	for i in triangles:
		st.set_normal(turn * (normals[i] / size).normalized())
		st.add_vertex(pos + turn * (points[i] * size))

func _rod(host: Node3D, start: Vector3, end: Vector3, radius: float, tint: int, finish: int = STEEL) -> void:
	var axis = end - start
	_piece(host, (start + end) * 0.5, Vector3(radius * 2, axis.length(), radius * 2), tint, finish, Basis(Quaternion(Vector3.UP, axis.normalized())), ROUND)

func _group(host: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var node = Node3D.new()
	node.position = pos
	node.rotation.y = yaw
	host.add_child(node)
	return node

func _solid(pos: Vector3, size: Vector3, kind: String = "", title: String = "") -> StaticBody3D:
	var body = StaticBody3D.new()
	body.position = pos
	if not kind.is_empty():
		body.set_meta("kind", kind)
		body.set_meta("title", title)
	var collision = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	return body

func _label(host: Node3D, pos: Vector3, text: String, height: float, tint: int, yaw: float = 0.0) -> void:
	var label = Label3D.new()
	label.text = text
	label.position = pos
	label.rotation.y = yaw
	label.modulate = Color.hex((tint << 8) | 255)
	label.font_size = 80
	label.pixel_size = height / 80.0
	label.outline_size = 0
	label.double_sided = false
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(label)

func _environment() -> void:
	var world = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("101a2b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a6bfde")
	env.ambient_light_energy = 0.28
	env.fog_enabled = true
	env.fog_density = 0.012
	env.fog_light_color = Color("597790")
	env.fog_light_energy = 0.62
	world.environment = env
	add_child(world)

func _light(pos: Vector3, tint: String, energy: float, radius: float, shadows: bool = false) -> void:
	var light = OmniLight3D.new()
	light.position = pos
	light.light_color = Color(tint)
	light.light_energy = energy * 0.39
	light.omni_range = radius
	light.omni_attenuation = 1.18
	light.shadow_enabled = shadows
	light.shadow_bias = 0.045
	light.shadow_normal_bias = 0.045
	add_child(light)

func _shell(center: Vector3, width: float, length: float, finish: int) -> void:
	var size = Vector3(width, 0.18, length)
	var floor_body = _solid(center - Vector3.UP * 0.09, size)
	_piece(floor_body, Vector3.ZERO, size, 0x989588 if finish == TILE else 0x9d6943, finish)
	var ceiling = _solid(center + Vector3.UP * 3.09, size)
	_piece(ceiling, Vector3.ZERO, size, 0xcacac2, PLASTER)

func _wall(pos: Vector3, size: Vector3) -> void:
	var wall = _solid(pos, size)
	_piece(wall, Vector3.ZERO, size, WALL, PLASTER)
	if size.y < 3.0:
		return
	var outward = Vector3.RIGHT if size.x < size.z else Vector3.BACK
	var span = Vector3(size.x, 0, size.z)
	_piece(wall, Vector3(0, -0.89, 0), span + Vector3.UP * 1.22 + outward * 0.008, GREEN, PLASTER)
	_piece(wall, Vector3(0, -0.26, 0), span + Vector3.UP * 0.045 + outward * 0.017, TRIM)
	_piece(wall, Vector3(0, -0.2, 0), span + Vector3.UP * 0.014 + outward * 0.008, 0xa87747)
	_piece(wall, Vector3(0, -1.435, 0), span + Vector3.UP * 0.13 + outward * 0.052, 0x263e39, WOOD)
	_piece(wall, Vector3(0, 1.44, 0), span + Vector3.UP * 0.12 + outward * 0.058, 0xb9b599, PLASTER)

func _corridor() -> void:
	for z in [3.3, -2.95, -9.2]:
		var unit = _group(self, Vector3(0, 2.92, z))
		_piece(unit, Vector3.ZERO, Vector3(0.46, 0.115, 1.76), 0x616d69, STEEL)
		_piece(unit, Vector3(0, -0.06, 0), Vector3(0.42, 0.04, 1.72), IVORY)
		for x in [-0.11, 0.11]:
			_rod(unit, Vector3(x, -0.117, -0.79), Vector3(x, -0.117, 0.79), 0.035, 0xc8f7ff, GLOW)
		for end in [-0.81, 0.81]:
			_piece(unit, Vector3(0, -0.1, end), Vector3(0.4, 0.08, 0.075), 0x9faaa3)
		_light(Vector3(0, 2.55, z), "c5eafb" if z != -2.95 else "9ac8de", 3.5, 5.85, true)
	for x in [-1.56, -1.4, 1.64]:
		var radius = 0.055 if x == -1.56 else 0.031
		_rod(self, Vector3(x, 2.79, -13), Vector3(x, 2.79, 7), radius, 0x776b5a)
		for z in range(-12, 7, 3):
			_rod(self, Vector3(x, 2.79, z - 0.045), Vector3(x, 2.79, z + 0.045), radius + 0.012, TRIM)
			_piece(self, Vector3(x, 2.9, z), Vector3(0.022, 0.2, 0.04), TRIM, STEEL)
	_window(Vector3(1.85, 1.77, 1.6), -PI / 2)
	_radiator(1.6)
	_radiator(-10.42)
	_board(Vector3(-1.85, 1.69, 0.74), PI / 2)
	_board(Vector3(1.85, 1.69, -1.84), -PI / 2)
	_poster(Vector3(-1.85, 1.73, -6.3), PI / 2, false)
	_poster(Vector3(1.85, 1.73, 5.28), -PI / 2, true)
	var rear = _group(self, Vector3(0, 1.78, 7), PI)
	_piece(rear, Vector3(0, 0, 0.014), Vector3(1.72, 0.41, 0.028), TRIM)
	_label(rear, Vector3(0, 0, 0.031), "II   PIĘTRO", 0.24, IVORY)
	for i in 12:
		var x = _rng.randf_range(0.7, 1.55) * (-1 if i % 2 == 0 else 1)
		var page = _group(self, Vector3(x, 0.002 + i * 0.0004, _rng.randf_range(-10, 4.5)), _rng.randf_range(-1.1, 1.1))
		_piece(page, Vector3.ZERO, Vector3(0.21, 0.001, 0.29), 0xc5c2ae)
		for line in 5:
			_piece(page, Vector3(-0.01, 0.0007, -0.105 + 0.018 * line), Vector3(0.14, 0.0003, 0.005), 0x656960)

func _room(side: int, near_z: float, far_z: float, door_z: float, number: String) -> void:
	var center_z = (near_z + far_z) / 2.0
	_shell(Vector3(side * 4.175, 0, center_z), 4.65, far_z - near_z, PARQUET)
	_wall(Vector3(side * 6.6, 1.5, center_z), Vector3(0.2, 3, far_z - near_z))
	for z in [near_z - 0.1, far_z + 0.1]:
		_wall(Vector3(side * 4.33, 1.5, z), Vector3(4.36, 3, 0.2))
	_wall(Vector3(side * 2.0, 1.5, (-13 + door_z - 0.7) / 2), Vector3(0.3, 3, door_z - 0.7 + 13))
	_wall(Vector3(side * 2.0, 1.5, (7 + door_z + 0.7) / 2), Vector3(0.3, 3, 7 - door_z - 0.7))
	_wall(Vector3(side * 2.0, 2.6, door_z), Vector3(0.3, 0.8, 1.4))
	_door(side, door_z, number)
	_window(Vector3(side * 4.76, 1.77, near_z), 0.0)
	_desk(side * 4.76, near_z + 0.43)
	_chair(side * 4.57, near_z + 1.24)
	_bed(side, far_z - 0.67)
	_poster(Vector3(side * 4.92, 1.59, far_z), PI, side == 1)
	_shelf(Vector3(side * 3.15, 1.67, far_z), PI)
	var rug = _group(self, Vector3(side * 4.35, 0.007, center_z))
	_piece(rug, Vector3.ZERO, Vector3(2.34, 0.012, 1.27), 0x7d3634 if side == -1 else 0x254964, FABRIC)
	for edge in [-1, 1]:
		for line in [0.0, 0.07]:
			_piece(rug, Vector3(0, 0.007, edge * (0.564 - line)), Vector3(2.24, 0.002, 0.018), 0xcbac7b, FABRIC)
			_piece(rug, Vector3(edge * (1.12 - line), 0.007, 0), Vector3(0.018, 0.002, 1.1), 0xcbac7b, FABRIC)
	var lamp = _group(self, Vector3(side * 4.18, 2.72, center_z))
	_rod(lamp, Vector3(0, 0.28, 0), Vector3(0, 0.06, 0), 0.014, INK)
	_rod(lamp, Vector3(0, 0.1, 0), Vector3(0, -0.06, 0), 0.26, 0xbc7544 if side < 0 else TRIM, PAINT)
	_rod(lamp, Vector3(0, -0.061, 0), Vector3(0, -0.08, 0), 0.24, 0xffd183, GLOW)
	_light(Vector3(side * 4.18, 2.42, center_z), "ffb369" if side < 0 else "edc39b", 3.6, 4.9, side < 0)

func _door(side: int, z: float, number: String) -> void:
	var door = _solid(Vector3(side * 2.0, 1.1, z), Vector3(0.074, 2.2, 1.4), "door", number)
	_piece(door, Vector3.ZERO, Vector3(0.074, 2.2, 1.4), 0x80472e, WOOD)
	for face in [-1, 1]:
		var panel = _group(door, Vector3(face * 0.037, 0, 0), face * PI / 2)
		_piece(panel, Vector3(0, 0, 0.004), Vector3(1.27, 2.06, 0.008), 0x523121, WOOD)
		_piece(panel, Vector3(0, 0, 0.01), Vector3(1.24, 2.03, 0.01), OAK, WOOD)
		_piece(panel, Vector3(0, -0.94, 0.02), Vector3(1.24, 0.15, 0.014), 0x846d4f, STEEL)
		_piece(panel, Vector3(0, 0.54, 0.027), Vector3(0.43, 0.21, 0.023), INK)
		_piece(panel, Vector3(0, 0.54, 0.04), Vector3(0.4, 0.18, 0.006), IVORY)
		_label(panel, Vector3(0, 0.54, 0.045), number, 0.185, INK)
		_piece(panel, Vector3(face * 0.49, -0.12, 0.031), Vector3(0.09, 0.23, 0.028), BRASS, STEEL)
		_rod(panel, Vector3(face * 0.49, -0.07, 0.04), Vector3(face * 0.49, -0.07, 0.084), 0.022, BRASS)
		_rod(panel, Vector3(face * 0.49, -0.07, 0.084), Vector3(face * 0.325, -0.07, 0.084), 0.022, BRASS)
		_rod(panel, Vector3(face * 0.49, -0.17, 0.042), Vector3(face * 0.49, -0.17, 0.05), 0.014, INK)
		var frame = _group(self, Vector3(side * 2.0 + face * 0.15, 0, z), face * PI / 2)
		for x in [-0.754, 0.754]:
			_piece(frame, Vector3(x, 1.32, 0.023), Vector3(0.108, 2.64, 0.077), 0x513827, WOOD)
		for y in [2.245, 2.6]:
			_piece(frame, Vector3(0, y, 0.023), Vector3(1.4, 0.09, 0.077), 0x513827, WOOD)
		_piece(frame, Vector3(0, 2.423, 0.012), Vector3(1.4, 0.266, 0.018), 0xffb965 if side < 0 else 0x72959e, GLOW)
		for x in [-0.35, 0.0, 0.35]:
			_piece(frame, Vector3(x, 2.42, 0.037), Vector3(0.026, 0.28, 0.04), 0x513827)
	var sign = _group(self, Vector3(side * 1.412, 2.29, z + 0.76))
	_piece(sign, Vector3.ZERO, Vector3(0.83, 0.415, 0.105), INK, STEEL)
	for face in [-1, 1]:
		_piece(sign, Vector3(0, 0, 0.054 * face), Vector3(0.74, 0.326, 0.011), 0xffc15c if side < 0 else 0x85acab, GLOW)
		_label(sign, Vector3(0, 0, 0.063 * face), number, 0.323, INK, PI if face == -1 else 0.0)
	if side < 0:
		_light(Vector3(-1.46, 2.23, z), "ffad55", 1.38, 2.9)

func _hall() -> void:
	_shell(Vector3(0, 0, -13.1), 1.65, 0.2, TILE)
	_gate(-13, "hall", "Świetlica")
	_gate(-29, "exit", "Wyjście")
	for side in [-1, 1]:
		_shell(Vector3(side * 3.5, 0, -17.1), 7, 7.8, PARQUET)
		_shell(Vector3(side * 3.5, 0, -25), 7, 8, PARQUET)
		_wall(Vector3(side * 7.1, 1.5, -21.1), Vector3(0.2, 3, 15.8))
		for z in [-15.25, -19.25, -23.25, -27.25]:
			_desk(side * 2.9, z, true)
		for z in [-16, -21, -26]:
			_pendant(side * 2.9, z)
	_window(Vector3(7, 1.77, -17), -PI / 2)
	_window(Vector3(-7, 1.77, -21), PI / 2)
	_window(Vector3(7, 1.77, -25), -PI / 2)
	_board(Vector3(-4, 1.69, -13.2), PI)
	_poster(Vector3(4, 1.73, -13.2), PI, false)
	_blackboard()
	_station(Vector3(-6.7, 1.4, -17), "exam", "I")
	_station(Vector3(6.7, 1.4, -21), "exam", "II")
	_station(Vector3(-6.7, 1.4, -25), "exam", "III")

func _gate(z: float, kind: String, title: String) -> void:
	var hall = kind == "hall"
	var frame = _group(self, Vector3(0, 0, z))
	for side in [-1, 1]:
		_wall(Vector3(side * 3.9125, 1.5, z - 0.1), Vector3(6.175, 3, 0.2))
		_piece(frame, Vector3(side * 0.88, 1.15, -0.1), Vector3(0.11, 2.3, 0.28), TRIM, STEEL)
	_wall(Vector3(0, 2.65, z - 0.1), Vector3(1.65, 0.7, 0.2))
	var door = _solid(Vector3(0, 1.15, z), Vector3(1.65, 2.3, 0.1), kind, title)
	_piece(door, Vector3.ZERO, Vector3(1.65, 2.3, 0.1), 0x824931 if hall else 0x195149)
	_piece(door, Vector3(0, 0.517, 0.063), Vector3(1.36, 0.89, 0.036), INK)
	_piece(door, Vector3(0, 0.517, 0.083), Vector3(1.29, 0.82, 0.009), 0xb57438 if hall else 0x326566, GLOW)
	for x in [-0.43, -0.215, 0.0, 0.215, 0.43]:
		_piece(door, Vector3(x, 0.517, 0.099), Vector3(0.021, 0.84, 0.025), TRIM, STEEL)
	_piece(door, Vector3(0, -0.115, 0.1), Vector3(1.46, 0.16, 0.1), INK)
	_piece(door, Vector3(0, -0.115, 0.169), Vector3(1.27, 0.085, 0.05), 0xb64427)
	_piece(door, Vector3(0, -0.97, 0.055), Vector3(1.55, 0.25, 0.01), 0x838579, STEEL)
	_piece(frame, Vector3(0, 2.34, -0.1), Vector3(1.87, 0.08, 0.28), TRIM)
	_piece(frame, Vector3(0, 2.624, 0.067), Vector3(1.74, 0.43, 0.132), INK)
	_piece(frame, Vector3(0, 2.624, 0.142), Vector3(1.68, 0.367, 0.026), YELLOW if hall else 0x0b915a, GLOW)
	_label(frame, Vector3(0, 2.624, 0.16), title.to_upper() if hall else "WYJŚCIE  ↓", 0.26, INK if hall else 0xe7fff1)
	_light(Vector3(0, 2.42, z + 0.63), "ffc167" if hall else "60fec2", 1.55, 3.25)

func _pendant(x: float, z: float) -> void:
	var lamp = _group(self, Vector3(x, 3, z))
	_rod(lamp, Vector3.ZERO, Vector3(0, -0.37, 0), 0.013, INK)
	_rod(lamp, Vector3(0, -0.31, 0), Vector3(0, -0.44, 0), 0.072, BRASS)
	_piece(lamp, Vector3(0, -0.56, 0), Vector3(0.76, 0.34, 0.76), TRIM, PAINT, Basis.IDENTITY, SOFT)
	_rod(lamp, Vector3(0, -0.54, 0), Vector3(0, -0.59, 0), 0.4, BRASS)
	_piece(lamp, Vector3(0, -0.59, 0), Vector3(0.73, 0.41, 0.73), 0xffd88f, GLOW, Basis.IDENTITY, SOFT)
	_light(Vector3(x, 2.19, z), "ffbf79", 3.8, 5.6)

func _blackboard() -> void:
	var board = _group(self, Vector3(-3.93, 1.8, -29))
	_piece(board, Vector3(0, 0, 0.04), Vector3(4.7, 1.62, 0.08), OAK, WOOD)
	_piece(board, Vector3(0, 0, 0.087), Vector3(4.58, 1.5, 0.02), 0x183a34, PLASTER)
	_label(board, Vector3(0, 0.28, 0.105), "OSTATNI TERMIN", 0.41, IVORY)
	_piece(board, Vector3(0, 0, 0.101), Vector3(3.47, 0.018, 0.004), IVORY, PAINT, Basis(Vector3.BACK, 0.012))
	_label(board, Vector3(0, -0.34, 0.105), "I   +   II   +   III   =   3,0", 0.29, 0xffcf76)
	_piece(board, Vector3(0, -0.78, 0.12), Vector3(4.7, 0.055, 0.19), OAK, WOOD)
	_piece(board, Vector3(1.67, -0.69, 0.145), Vector3(0.25, 0.125, 0.09), 0xb38960, FABRIC)
	_rod(board, Vector3(-0.94, -0.739, 0.16), Vector3(-0.81, -0.739, 0.16), 0.014, IVORY, PAINT)
	var clock = _group(self, Vector3(3.9, 2.05, -29))
	_rod(clock, Vector3.ZERO, Vector3(0, 0, 0.11), 0.57, INK)
	_rod(clock, Vector3(0, 0, 0.105), Vector3(0, 0, 0.12), 0.52, IVORY, PAINT)
	for i in 12:
		var turn = Basis(Vector3.BACK, i * TAU / 12)
		_piece(clock, turn * Vector3(0, 0.44, 0.125), Vector3(0.033, 0.1, 0.009), INK, PAINT, turn)
	_rod(clock, Vector3(0, 0, 0.14), Vector3(-0.021, 0.27, 0.14), 0.027, INK, PAINT)
	_rod(clock, Vector3(0, 0, 0.15), Vector3(-0.216, 0.374, 0.15), 0.014, 0xac2e20, PAINT)

func _station(pos: Vector3, kind: String, title: String) -> void:
	var power = kind == "power"
	var depth = 0.28 if power else 0.6
	var size = Vector3(depth, 1.08, 1.2)
	var body = _solid(pos, size, kind, title)
	_piece(body, Vector3.ZERO, size, INK, STEEL)
	var yaw = PI / 2 if pos.x < 0 else -PI / 2
	var face = _group(body, Vector3.ZERO, yaw)
	var done = _group(body, Vector3.ZERO, yaw)
	done.name = "Done"
	done.visible = false
	var front = depth / 2
	_piece(face, Vector3(0, 0, front), Vector3(1.13, 1, 0.03), YELLOW if power else 0x6c8985, STEEL)
	_piece(face, Vector3(0, 0.31, front + 0.022), Vector3(1.04, 0.26, 0.024), YELLOW, GLOW)
	_label(face, Vector3(0, 0.31, front + 0.04), title.to_upper() if power else "EGZAMIN " + title, 0.165, INK)
	_piece(face, Vector3(0, -0.13, front + 0.022), Vector3(1.04, 0.56, 0.024), INK)
	if power:
		for x in [-0.29, 0.29]:
			_rod(face, Vector3(x, 0.54, -0.09), Vector3(x, 1.55, -0.09), 0.031, TRIM)
			_piece(face, Vector3(x, -0.14, front + 0.049), Vector3(0.1, 0.42, 0.04), BRASS, STEEL)
		_piece(face, Vector3(0, -0.23, front + 0.089), Vector3(0.85, 0.145, 0.083), 0xe63413, GLOW)
		_piece(face, Vector3(0, 0.84, -0.076), Vector3(1.49, 0.38, 0.1), YELLOW, GLOW)
		_label(face, Vector3(0, 0.84, -0.02), "ZASILANIE", 0.25, INK)
		_light(Vector3(5.78, 1.92, -5), "ffcd56", 1.5, 2.48)
	else:
		_label(face, Vector3(0, -0.105, front + 0.04), title, 0.45, 0xffdf8a)
		_piece(face, Vector3(0, -0.35, front + 0.04), Vector3(0.68, 0.026, 0.018), YELLOW, GLOW)
		_piece(face, Vector3(0, 1.02, 0.29), Vector3(0.14, 0.52, 1.78), INK)
		for side in [-1, 1]:
			var arrow = "←   " + title if side < 0 else title + "   →"
			_piece(face, Vector3(side * 0.075, 1.02, 0.29), Vector3(0.018, 0.44, 1.7), YELLOW, GLOW)
			_label(face, Vector3(side * 0.09, 1.02, 0.29), arrow, 0.41, INK, side * PI / 2)
			_piece(done, Vector3(side * 0.096, 1.02, 0.29), Vector3(0.018, 0.44, 1.7), 0x29e09a, GLOW)
			_label(done, Vector3(side * 0.111, 1.02, 0.29), title + "   OK", 0.32, INK, side * PI / 2)
		_light(pos + Basis(Vector3.UP, yaw) * Vector3(0, 0.55, 0.91), "ffb94b", 1.15, 2.35)
	_piece(done, Vector3(0, -0.13, front + 0.091), Vector3(1.04, 0.56, 0.1), 0x29e09a, GLOW)
	_label(done, Vector3(0, -0.24, front + 0.148), "WŁĄCZONE" if power else "ZALICZONO", 0.16, INK)
	_rod(done, Vector3(-0.13, -0.01, front + 0.15), Vector3(-0.04, -0.1, front + 0.15), 0.022, INK, PAINT)
	_rod(done, Vector3(-0.04, -0.1, front + 0.15), Vector3(0.15, 0.09, front + 0.15), 0.022, INK, PAINT)

func _key(host: Node3D, x: float, tint: int, finish: int) -> void:
	var center = Vector3(x, -0.005, 0)
	for i in 16:
		var a = TAU * i / 16.0
		var b = TAU * (i + 1) / 16.0
		_rod(host, center + Vector3(0, sin(a), cos(a)) * 0.079, center + Vector3(0, sin(b), cos(b)) * 0.079, 0.016, tint, finish)
	_piece(host, Vector3(x, -0.182, 0), Vector3(0.026, 0.213, 0.032), tint, finish)
	for y in [-0.274, -0.213]:
		_piece(host, Vector3(x, y, -0.033), Vector3(0.026, 0.029, 0.069), tint, finish)

func _locker() -> void:
	var body = _solid(Vector3(-6.36, 1.45, 3), Vector3(0.28, 0.82, 0.85), "locker", "Klucz")
	_piece(body, Vector3(-0.123, 0, 0), Vector3(0.034, 0.82, 0.85), INK)
	for side in [-1, 1]:
		_piece(body, Vector3(-0.013, 0, side * 0.403), Vector3(0.251, 0.82, 0.044), YELLOW)
		_piece(body, Vector3(-0.013, side * 0.39, 0), Vector3(0.251, 0.04, 0.765), YELLOW)
	_rod(body, Vector3(-0.106, 0.056, 0), Vector3(0.024, 0.056, 0), 0.014, IVORY)
	_key(body, 0.004, 0xffbf36, GLOW)
	var front = _group(body, Vector3.ZERO)
	front.name = "Front"
	_piece(front, Vector3(0.115, 0, 0), Vector3(0.011, 0.81, 0.84), INK)
	_piece(front, Vector3(0.13, 0, 0), Vector3(0.02, 0.78, 0.81), YELLOW)
	_piece(front, Vector3(0.143, 0.233, 0), Vector3(0.008, 0.174, 0.6), INK)
	_label(front, Vector3(0.151, 0.233, 0), "KLUCZ", 0.155, 0xffdf7c, PI / 2)
	_key(front, 0.146, INK, PAINT)
	for y in [-0.18, -0.01]:
		_rod(front, Vector3(0.14, y, -0.291), Vector3(0.2, y, -0.291), 0.02, INK)
	_rod(front, Vector3(0.2, -0.191, -0.291), Vector3(0.2, 0.001, -0.291), 0.022, INK)
	for y in [-0.326, 0.326]:
		for z in [-0.35, 0.35]:
			_rod(front, Vector3(0.139, y, z), Vector3(0.15, y, z), 0.011, 0x594226)
	_light(Vector3(-5.71, 1.93, 3.05), "ffdc89", 0.95, 1.96)

func _pallet() -> void:
	var body = _solid(Vector3(-0.8, 0.65, -1), Vector3(2, 1.3, 0.32), "furniture", "Paleta")
	for x in [-0.87, 0.0, 0.87]:
		_piece(body, Vector3(x, 0, -0.019), Vector3(0.119, 1.3, 0.18), 0x765034, WOOD)
	for i in 7:
		var y = -0.565 + 0.188 * i
		_piece(body, Vector3(0, y, 0.09), Vector3(2, 0.157, 0.04), [0xb8824b, 0x996036, 0xc49662][i % 3], WOOD, Basis(Vector3.BACK, _rng.randf_range(-0.006, 0.006)))
		for x in [-0.87, 0.0, 0.87]:
			_rod(body, Vector3(x, y, 0.1), Vector3(x, y, 0.12), 0.015, 0x433927)
	for y in [-0.56, 0.0, 0.56]:
		_piece(body, Vector3(0, y, -0.132), Vector3(2, 0.163, 0.046), 0x9d643e, WOOD)
	_piece(body, Vector3(0, 0, 0.133), Vector3(2.14, 0.123, 0.044), 0xb17a48, WOOD, Basis(Vector3.BACK, 0.525))
	_piece(body, Vector3(-0.58, 0.39, 0.113), Vector3(0.253, 0.108, 0.005), 0xd7c9a1)
	_label(body, Vector3(-0.58, 0.39, 0.117), "DS • 02", 0.055, INK)

func _window(pos: Vector3, yaw: float) -> void:
	var window = _group(self, pos, yaw)
	_piece(window, Vector3(0, 0, 0.042), Vector3(2.49, 1.72, 0.084), 0xbab095, WOOD)
	_piece(window, Vector3(0, 0, 0.088), Vector3(2.33, 1.56, 0.018), INK, GLASS)
	for x in [-1.17, -0.398, 0.398, 1.17]:
		_piece(window, Vector3(x, 0, 0.106), Vector3(0.063, 1.61, 0.055), IVORY, WOOD)
	_piece(window, Vector3(0, 0.41, 0.107), Vector3(2.32, 0.058, 0.058), IVORY, WOOD)
	_piece(window, Vector3(0, -0.85, 0.11), Vector3(2.64, 0.056, 0.22), 0xc7b99e, PLASTER)
	_rod(window, Vector3(-1.39, 0.932, 0.174), Vector3(1.39, 0.932, 0.174), 0.018, BRASS)
	for side in [-1, 1]:
		for i in 5:
			var x = side * (1.35 - i * 0.083)
			var depth = 0.165 + 0.031 * (i % 2)
			_rod(window, Vector3(x, 0.93, depth), Vector3(x, -0.782 - i * 0.012, depth), 0.055, 0x696b62 if i % 2 else 0x92907a, FABRIC)
	_light(pos + Basis(Vector3.UP, yaw) * Vector3(0, 0.15, 0.43), "669efd", 1.29, 2.8)

func _radiator(z: float) -> void:
	var body = _solid(Vector3(1.706, 0.457, z), Vector3(0.288, 0.714, 1.95), "furniture", "Kaloryfer")
	for y in [-0.253, 0.253]:
		_rod(body, Vector3(0.021, y, -0.97), Vector3(0.021, y, 0.97), 0.041, 0xb9ad91, PAINT)
		_rod(body, Vector3(0.021, y, -0.944), Vector3(0.144, y, -0.944), 0.028, 0x8e816b)
	for i in 18:
		var offset = -0.782 + i * 0.092
		_piece(body, Vector3(0, 0, offset), Vector3(0.192, 0.68, 0.057), 0xbfb8a4, PAINT)
		_rod(body, Vector3(-0.089, -0.305, offset), Vector3(-0.089, 0.305, offset), 0.033, 0xd9d3ba, PAINT)
	_rod(body, Vector3(0.02, 0.253, 0.914), Vector3(-0.111, 0.253, 0.914), 0.046, 0x812d22, PAINT)

func _board(pos: Vector3, yaw: float) -> void:
	var board = _group(self, pos, yaw)
	_piece(board, Vector3(0, 0, 0.036), Vector3(1.68, 1.04, 0.072), 0x583a26, WOOD)
	_piece(board, Vector3(0, 0, 0.076), Vector3(1.6, 0.96, 0.015), 0x9f7046, FABRIC)
	_piece(board, Vector3(0, 0.39, 0.09), Vector3(1.56, 0.153, 0.015), TRIM)
	_label(board, Vector3(0, 0.39, 0.101), "OGŁOSZENIA", 0.121, IVORY)
	for i in 9:
		var paper = _group(board, Vector3(-0.615 + (i % 5) * 0.303 + _rng.randf_range(-0.032, 0.032), 0.104 if i < 5 else -0.249, 0.09 + i * 0.003))
		paper.rotation.z = _rng.randf_range(-0.137, 0.137)
		_piece(paper, Vector3.ZERO, Vector3(0.255, 0.342, 0.003), [IVORY, 0xd6d2b2, 0xbcced3, 0xd88358][i % 4])
		_label(paper, Vector3(0, 0.106, 0.003), ["KOREPKI", "DYŻURY", "ZGUBA", "KINO", "SESJA"][i % 5], 0.041, INK)
		for line in 7:
			var width = _rng.randf_range(0.09, 0.199)
			_piece(paper, Vector3(-0.098 + width * 0.5, 0.054 - line * 0.023, 0.002), Vector3(width, 0.005, 0.001), 0x616159)
		_rod(paper, Vector3(0, 0.15, 0), Vector3(0, 0.15, 0.012), 0.012, 0xa3281c, PAINT)

func _poster(pos: Vector3, yaw: float, red: bool) -> void:
	var poster = _group(self, pos, yaw)
	var paint = 0xbf4225 if red else 0x2a646e
	_piece(poster, Vector3(0, 0, 0.013), Vector3(0.74, 1.018, 0.013), IVORY)
	_piece(poster, Vector3(0, 0.018, 0.022), Vector3(0.672, 0.583, 0.005), paint)
	_rod(poster, Vector3(-0.068, 0.052, 0.024), Vector3(-0.068, 0.052, 0.028), 0.205, 0xebaa4a, PAINT)
	for i in 7:
		_piece(poster, Vector3(0.012, -0.186 + 0.042 * i, 0.031), Vector3(0.483, 0.021, 0.003), INK, PAINT, Basis(Vector3.BACK, -0.34))
	_label(poster, Vector3(0, 0.389, 0.023), "JUWENALIA" if red else "JAZZ • NOC", 0.099, INK)
	_label(poster, Vector3(0, -0.385, 0.023), "22 MAJA" if red else "KLUB  /  21:00", 0.077, INK)

func _shelf(pos: Vector3, yaw: float) -> void:
	var shelf = _group(self, pos, yaw)
	_piece(shelf, Vector3(0, 0, 0.139), Vector3(1.15, 0.06, 0.278), OAK, WOOD)
	for side in [-1, 1]:
		_rod(shelf, Vector3(side * 0.43, -0.175, 0), Vector3(side * 0.43, -0.024, 0.23), 0.014, INK)
	for i in 13:
		var h = _rng.randf_range(0.16, 0.303)
		var x = -0.49 + 0.063 * i
		_piece(shelf, Vector3(x, 0.03 + h / 2.0, 0.129), Vector3(0.059, h, 0.186), [0x743121, TRIM, 0x31415d, 0xce995a][i % 4], FABRIC)
		_piece(shelf, Vector3(x, 0.079, 0.224), Vector3(0.04, 0.017, 0.004), IVORY)

func _desk(x: float, z: float, exam := false) -> void:
	var desk = _solid(Vector3(x, 0.39, z), Vector3(1.94, 0.78, 0.793), "furniture", "Biurko")
	_piece(desk, Vector3(0, 0.352, 0), Vector3(1.94, 0.076, 0.793), OAK, WOOD)
	for side in [-1, 1]:
		_piece(desk, Vector3(side * 0.882, -0.038, 0), Vector3(0.068, 0.704, 0.699), 0x70472e, WOOD)
	_piece(desk, Vector3(0, 0.167, -0.312), Vector3(1.76, 0.26, 0.055), 0x70472e, WOOD)
	if exam:
		for seat in [-0.48, 0.48]:
			_chair(x + seat, z + 0.68)
			var turn = Basis(Vector3.UP, _rng.randf_range(-0.21, 0.21))
			var paper = Vector3(seat, 0.394, 0.025)
			_piece(desk, paper, Vector3(0.29, 0.008, 0.38), IVORY, PAINT, turn)
			for i in 6:
				_piece(desk, paper + turn * Vector3(0, 0.005, -0.138 + i * 0.028), Vector3(0.22, 0.002, 0.007), TRIM, PAINT, turn)
			_rod(desk, Vector3(seat + 0.24, 0.4, -0.04), Vector3(seat + 0.21, 0.4, 0.145), 0.01, 0x94251a, PAINT)
		return
	_piece(desk, Vector3(-0.11, 0.407, 0.068), Vector3(0.483, 0.033, 0.33), 0x3a4242, STEEL)
	_piece(desk, Vector3(-0.11, 0.426, 0.03), Vector3(0.418, 0.005, 0.174), INK)
	var screen = _group(desk, Vector3(-0.11, 0.574, -0.126))
	screen.rotation.x = -0.188
	_piece(screen, Vector3.ZERO, Vector3(0.48, 0.31, 0.02), INK)
	_piece(screen, Vector3(0, 0, 0.012), Vector3(0.443, 0.252, 0.005), 0x17384d, GLOW)
	for i in 7:
		var width = _rng.randf_range(0.08, 0.36)
		_piece(screen, Vector3(-0.19 + width / 2, 0.086 - i * 0.025, 0.016), Vector3(width, 0.007, 0.002), 0x699ea5 if i % 3 else 0xc99058, GLOW)
	for i in 3:
		var book = _group(desk, Vector3(0.641, 0.417 + i * 0.055, -0.093), _rng.randf_range(-0.21, 0.21))
		_piece(book, Vector3.ZERO, Vector3(0.268, 0.055, 0.341), [0x973626, TRIM, 0x2c3c6b][i])
		_piece(book, Vector3(0, 0, 0.012), Vector3(0.252, 0.045, 0.32), IVORY)
	_rod(desk, Vector3(0.342, 0.39, 0.163), Vector3(0.342, 0.527, 0.163), 0.052, IVORY, PAINT)
	_rod(desk, Vector3(0.342, 0.527, 0.163), Vector3(0.342, 0.529, 0.163), 0.045, 0x39211b, PAINT)
	for y in [0.427, 0.498]:
		_rod(desk, Vector3(0.383, y, 0.163), Vector3(0.433, y, 0.163), 0.009, IVORY, PAINT)
	_rod(desk, Vector3(0.433, 0.425, 0.163), Vector3(0.433, 0.5, 0.163), 0.009, IVORY, PAINT)
	_rod(desk, Vector3(-0.706, 0.39, -0.16), Vector3(-0.706, 0.434, -0.16), 0.118, TRIM)
	_rod(desk, Vector3(-0.706, 0.43, -0.16), Vector3(-0.82, 0.84, -0.23), 0.013, BRASS)
	_rod(desk, Vector3(-0.82, 0.84, -0.23), Vector3(-0.559, 0.984, 0), 0.013, BRASS)
	_rod(desk, Vector3(-0.559, 0.984, 0), Vector3(-0.559, 0.819, 0), 0.106, TRIM)
	_rod(desk, Vector3(-0.559, 0.818, 0), Vector3(-0.559, 0.804, 0), 0.097, 0xffca6f, GLOW)
	var bulb = OmniLight3D.new()
	bulb.position = Vector3(-0.559, 0.746, 0)
	bulb.light_energy = 0.68
	bulb.light_color = Color("ffb860")
	bulb.omni_range = 1.34
	desk.add_child(bulb)

func _chair(x: float, z: float) -> void:
	var chair = _solid(Vector3(x, 0.454, z), Vector3(0.48, 0.908, 0.491), "furniture", "Krzesło")
	_piece(chair, Vector3.ZERO, Vector3(0.48, 0.053, 0.473), 0xad6d39, WOOD)
	for side in [-1, 1]:
		_rod(chair, Vector3(side * 0.201, -0.454, -0.19), Vector3(side * 0.201, 0, -0.19), 0.02, TRIM)
		_rod(chair, Vector3(side * 0.201, -0.454, 0.201), Vector3(side * 0.201, 0.423, 0.201), 0.02, TRIM)
	_piece(chair, Vector3(0, 0.34, 0.211), Vector3(0.48, 0.227, 0.055), 0x955732, WOOD)

func _bed(side: int, z: float) -> void:
	var bed = _solid(Vector3(side * 5.08, 0.298, z), Vector3(2.24, 0.596, 1.046), "furniture", "Łóżko")
	for x in [-1.03, 1.03]:
		for edge in [-0.446, 0.446]:
			_piece(bed, Vector3(x, -0.146, edge), Vector3(0.082, 0.304, 0.082), 0x563824, WOOD)
	_piece(bed, Vector3(0, 0.002, 0), Vector3(2.24, 0.154, 1.046), OAK, WOOD)
	_piece(bed, Vector3(side * 1.088, 0.234, 0), Vector3(0.064, 0.674, 1.046), 0x815230, WOOD)
	_piece(bed, Vector3(0, 0.164, 0), Vector3(2.1, 0.171, 0.996), 0xc8bfa9, FABRIC)
	_piece(bed, Vector3(side * 0.749, 0.293, -0.025), Vector3(0.505, 0.228, 0.774), IVORY, FABRIC, Basis(Vector3.UP, 0.116), SOFT)
	var blanket = 0x365466 if side < 0 else 0x7c4031
	_piece(bed, Vector3(-side * 0.316, 0.279, 0), Vector3(1.474, 0.103, 1.017), blanket, FABRIC)
	_piece(bed, Vector3(-side * 0.316, 0.142, -0.501), Vector3(1.474, 0.324, 0.054), blanket, FABRIC)
	for i in 6:
		var x = -side * (0.728 - 0.055 * i)
		_piece(bed, Vector3(x, 0.332, 0), Vector3(0.022, 0.005, 1.018), 0xb19978, FABRIC)
		_piece(bed, Vector3(x, 0.142, -0.529), Vector3(0.022, 0.322, 0.004), 0xb19978, FABRIC)
	_piece(bed, Vector3(side * 0.314, 0.349, 0), Vector3(0.214, 0.063, 1.03), 0xb9b69e, FABRIC)
