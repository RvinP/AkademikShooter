extends Node3D

const CENTERS := [Vector3(-38, 0, -340), Vector3(40, 0, -1130), Vector3(-36, 0, -1940)]
const LODGES := [
	[
		Vector3(-11, 27, 56), Vector3(-20, 20, 96), Vector3(-29, 4, 107), Vector3(-16, -23, 39),
		Vector3(14, 29, -110), Vector3(11, 15, -39), Vector3(18, 0, -103), Vector3(15, -17, -83)
	], [
		Vector3(-19, 31, 129), Vector3(-12, 22, 68), Vector3(-29, 9, 124), Vector3(-28, -5, 65),
		Vector3(-10, -26, 19), Vector3(14, 19, -46), Vector3(18, 0, -122), Vector3(11, -15, -32), Vector3(22, -24, -77)
	], [
		Vector3(-15, 23, 82), Vector3(-28, 1, 76), Vector3(-25, -19, 46), Vector3(-12, -30, 30),
		Vector3(12, 31, -126), Vector3(19, 15, -104), Vector3(18, 0, -87), Vector3(13, -21, -48)
	]
]
const BONFIRES := [
	[Vector2(-8, 17), Vector2(-23, 1), Vector2(-10, -16), Vector2(7, 24), Vector2(8, -23)],
	[Vector2(-7, 29), Vector2(-23, -1), Vector2(-9, -15), Vector2(8, 14), Vector2(15, -22)],
	[Vector2(-9, 20), Vector2(-23, 3), Vector2(-12, -16), Vector2(9, 24), Vector2(7, -27)]
]
enum { BARK, IVORY, SINEW, PELT, SIGN_HIDE, FLESH, STONE, COALS, FLAP }
const WOOD := 0x59402e
const BONE := 0xd8bc8a
const CORD := 0xaa7546

const PLUME := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying flat float phase;

void vertex() {
	phase = MODEL_MATRIX[3].x * 1.36 + MODEL_MATRIX[3].z * 0.31;
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 up = vec3(0.0, 1.0, 0.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0.0), vec4(up, 0.0), vec4(cross(side, up), 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 6.0, (1.0 - UV.y) * 8.0);
	float t = TIME + phase;
	float y = p.y;
	float slow = texture(grain, (p * vec2(1.7, 0.94) - vec2(0.24, 1.23) * t) / 128.0).r - 0.5;
	float eddy = texture(grain, (p * vec2(4.3, 3.6) + slow - vec2(0.6, 3.8) * t) / 128.0).r - 0.5;
	float x = p.x - y * (0.13 + 0.16 * slow) - eddy * 0.32;
	float smoke = 1.0 - smoothstep(0.0, 0.37 + 0.19 * y, abs(x));
	smoke *= smoothstep(0.3, 1.6, y) * (1.0 - smoothstep(2.0, 7.9, y));
	smoke *= max(0.0, 0.49 + slow * 0.88 + eddy * 0.65);
	vec2 cell = vec2((x + eddy * 0.19) * 6.0, (y - t * 1.85) * 5.0);
	float spark = step(0.945, textureLod(grain, (floor(cell) + 0.5) / 128.0, 0.0).r);
	spark *= 1.0 - smoothstep(0.04, 0.23, length((fract(cell) - 0.5) * vec2(1.6, 0.7)));
	spark *= (1.0 - smoothstep(1.0, 4.1, y)) * (1.0 - smoothstep(0.3, 1.0, abs(x)));
	float tongue = texture(grain, (vec2(x, y) * vec2(9.0, 3.1) - vec2(0.0, t * 5.6)) / 128.0).r;
	float heat = 1.0 - length(vec2(x * 1.56, y * 0.81)) + (tongue - 0.5) * 0.67 + eddy * 0.4;
	float fire = smoothstep(-0.02, 0.18, heat) * smoothstep(0.03, 0.17, y);
	float glow = exp(-2.2 * length(p - vec2(0.0, 0.55))) * (0.67 + eddy * 0.53);
	vec3 ash = mix(vec3(0.15, 0.14, 0.14), vec3(0.72, 0.27, 0.09), exp(-y * 0.72));
	vec3 flame = mix(vec3(1.0, 0.18, 0.02), vec3(1.0, 0.97, 0.62), smoothstep(0.0, 0.77, heat));
	ALBEDO = (ash * smoke + flame * (glow + spark + fire * 2.0)) / max(0.001, smoke + glow + spark + fire * 2.0);
	ALPHA = min(1.0, smoke + glow + fire + spark);
}
"""

var _camp: StaticBody3D
var _frame: Transform3D
var _st := SurfaceTool.new()
var _vertices := 0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 1904
	var pixels := PackedByteArray()
	pixels.resize(128 * 128)
	for i in pixels.size():
		pixels[i] = _rng.randi() & 255
	var image := Image.create_from_data(128, 128, false, Image.FORMAT_L8, pixels)
	image.generate_mipmaps()
	var grain := ImageTexture.create_from_image(image)
	var weather := ShaderMaterial.new()
	weather.shader = preload("res://hamlet_weather.gdshader")
	weather.set_shader_parameter("grain", grain)
	var plume := ShaderMaterial.new()
	plume.shader = Shader.new()
	plume.shader.code = PLUME
	plume.set_shader_parameter("grain", grain)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(6, 8)
	sheet.material = plume
	for i in CENTERS.size():
		_camp = StaticBody3D.new()
		_camp.position = CENTERS[i]
		add_child(_camp)
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_vertices = 0
		for plot: Vector3 in LODGES[i]:
			_at(plot.x, plot.y, plot.z, 4.7)
			_lodge(i)
		match i:
			0:
				_rack(-6.8, 32, 30, true)
				_rack(7.4, 19, -70, false)
				_rack(-8, -21, 28, false)
				_arch(9, -14, -12, 1.0)
			1:
				_arch(-9, 33, 25, 1.24)
				_rack(9, 29, -43, false)
				_rack(7, 23, -60, false)
				_rack(8, 10, -110, true)
				_rack(-7.3, -19, 65, false)
				_rack(-24, 4, 87, true)
			2:
				for j in 3:
					_arch(-9.4, 33 - 4.4 * j, 8 - 7 * j, 1.55 - 0.24 * j)
				_arch(10, -14, -25, 1.5)
				_arch(-10, -21, 20, 1.25)
				_rack(9, 18, -50, true)
				_rack(-24, -4, 73, false)
		_fires(i, sheet)
		_st.generate_normals()
		var village := MeshInstance3D.new()
		village.mesh = _st.commit()
		village.material_override = weather
		village.visibility_range_end = 96.0
		_camp.add_child(village)
	_st.clear()

func _at(x: float, z: float, degrees: float, radius: float) -> void:
	assert(absf(x) >= 4.0 + radius and absf(x) + radius <= 44.0 and absf(z) + radius <= 39.0)
	assert(not Rect2(-21, -13, 18, 27).grow(radius).has_point(Vector2(x, z)))
	assert(not Rect2(3, -6, 9, 12).grow(radius).has_point(Vector2(x, z)))
	_frame = Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), Vector3(x, 0, z))

func _solid(shape: Shape3D, at := Vector3.ZERO) -> void:
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.transform = _frame.translated_local(at)
	_camp.add_child(collider)

func _paint(tint: int, kind: int) -> void:
	_st.set_color(Color.hex((tint << 8) | kind))

func _point(p: Vector3, u: float, v: float) -> void:
	_st.set_uv(Vector2(u, v))
	_st.add_vertex(_frame * p)
	_vertices += 1

func _join(width: int, closed := true) -> void:
	var start := _vertices - width * 2
	for i in (width if closed else width - 1):
		var a := start + i
		var b := start + (i + 1) % width
		_st.add_index(a)
		_st.add_index(a + width)
		_st.add_index(b)
		_st.add_index(b)
		_st.add_index(a + width)
		_st.add_index(b + width)

func _ring(center: Vector3, across: Vector3, depth: Vector3, sides: int, v: float) -> void:
	for i in sides:
		var angle := TAU * i / sides
		_point(center + across * sin(angle) + depth * cos(angle), float(i) / sides, v)

func _rod(a: Vector3, b: Vector3, r: float, tip: float, tint := WOOD, kind := BARK) -> void:
	_paint(tint, kind)
	var axis := b - a
	var turn := Basis(Quaternion(Vector3.UP, axis.normalized()))
	var sides := 4 if r < 0.04 else 6
	_ring(a, turn.x * r, turn.z * r, sides, 0.0)
	_ring(b, turn.x * tip, turn.z * tip, sides, axis.length())
	_join(sides)
	for i in range(1, sides - 1):
		var end := _vertices - sides
		_st.add_index(end - sides)
		_st.add_index(end + i - sides)
		_st.add_index(end + i + 1 - sides)
		_st.add_index(end)
		_st.add_index(end + i + 1)
		_st.add_index(end + i)

func _lash(a: Vector3, b: Vector3, radius: float) -> void:
	_rod(a, b, radius, radius * 0.94, CORD, SINEW)

func _stone(p: Vector3, size: float) -> void:
	_paint(0x73685c if _rng.randf() > 0.45 else 0x554d49, STONE)
	var x := Vector3.RIGHT * size
	var z := Vector3.BACK * size * _rng.randf_range(0.6, 1.0)
	_ring(p - Vector3.UP * 0.05, x, z, 5, 0)
	_ring(p + Vector3(0.13, 0.71, 0.04) * size, x * 0.76, z * 0.75, 5, 0.7)
	_join(5)
	_ring(p + Vector3(-0.2, 0.97, 0.13) * size, Vector3.ZERO, Vector3.ZERO, 5, 1)
	_join(5)

func _lodge(style: int) -> void:
	const PANELS := 10
	const ROW := PANELS * 3 + 1
	var radius := _rng.randf_range(3.0, 3.8)
	var height: float = [5.1, 3.1, 3.9][style] * _rng.randf_range(0.89, 1.18)
	var bow: float = [0.045, 0.255, 0.17][style]
	var tint: int = [0xb37a50, 0x826856, 0xb69f80][style]
	var crown := Vector3(_rng.randf_range(-0.45, 0.45), height, -0.37)
	var hull := PackedVector3Array()
	var poles := PackedVector3Array()
	_paint(tint, PELT)
	for j in 7:
		var t := j / 6.0
		var r := radius * (1.0 - 0.92 * t + sin(t * PI) * bow)
		var gap := 0.36 * (1.0 - smoothstep(0.0, 2.38, t * height))
		for i in ROW:
			var u := i / 3.0
			var angle := lerpf(gap, TAU - gap, u / PANELS)
			var drape := 0.12 * sin(u * TAU * 0.3) - 0.105 * absf(sin(PI * u))
			var p := crown * t + Vector3(sin(angle), 0, cos(angle) * 0.91) * (r + drape * (1.0 - t))
			p.y += sin(5.0 * angle + t) * 0.09 - 0.12 * (1.0 - t)
			_point(p, u, t * height)
			if i % 3 == 0:
				poles.append(p)
				if j % 3 == 0:
					hull.append(p)
		if j > 0:
			_join(ROW, false)
	var barrier := ConvexPolygonShape3D.new()
	barrier.points = hull
	_solid(barrier)
	for i in PANELS + 1:
		var foot := poles[i]
		var shoulder := poles[3 * (PANELS + 1) + i]
		var tip := poles[6 * (PANELS + 1) + i]
		var end := tip + (tip - shoulder).normalized() * _rng.randf_range(0.54, 1.32)
		var rib := style == 2 and i % 2 == 0
		var kind := IVORY if rib else BARK
		var color := BONE if rib else WOOD
		_rod(foot, shoulder, 0.115, 0.08, color, kind)
		_rod(shoulder, end, 0.083, 0.012 if rib else 0.046, color, kind)
		_lash(shoulder.lerp(foot, 0.045), shoulder.lerp(tip, 0.055), 0.099)
		_stone(foot * 1.04, _rng.randf_range(0.21, 0.45))
	_lash(crown - Vector3.UP * 0.08, crown + Vector3.UP * 0.14, radius * 0.108)
	_paint(0x482519, FLAP)
	for j in 7:
		var left := poles[j * (PANELS + 1)]
		var right := poles[j * (PANELS + 1) + PANELS]
		if j > 0 and left.distance_to(right) < 0.02:
			_point(left, 0.0, left.y)
			_point(left, 0.5, left.y)
			_point(left, 1.0, left.y)
			_join(3, false)
			break
		_point(right, 0.0, right.y)
		_point(right.lerp(left, 0.56) + Vector3.FORWARD * 0.29, 0.5, left.y)
		_point(left, 1.0, left.y)
		if j:
			_join(3, false)

func _arch(x: float, z: float, angle: float, span: float) -> void:
	_at(x, z, angle, 2.8 * span)
	for side: int in [-1, 1]:
		_paint(BONE, IVORY)
		for i in 15:
			var t := i / 14.0
			var a := t * 1.91 - 0.18
			var p := Vector3(side * 2.19 * cos(a), 3.35 * sin(a) + 0.41, side * t * 0.17)
			var normal := Vector3(side * 3.35 * cos(a), 2.19 * sin(a), 0).normalized()
			var thickness := lerpf(0.26, 0.014, pow(t, 1.5)) * span
			_ring(p * span, normal * thickness * side, Vector3.BACK * thickness, 8, t * 5.0)
			if i:
				_join(8)
		var foot := Vector3(2.16 * side, 0, 0) * span
		var socket := CylinderShape3D.new()
		socket.height = 2.6 * span
		socket.radius = 0.32 * span
		_solid(socket, foot + Vector3.UP * socket.height * 0.5)
		for j in 5:
			_stone(foot + Vector3.RIGHT.rotated(Vector3.UP, j * TAU / 5.0) * 0.32, 0.38)
		_lash(foot + Vector3.UP * 0.45, foot + Vector3.UP * 0.75, 0.29 * span)
	var knot := Vector3.UP * 3.75 * span
	_lash(knot - Vector3.RIGHT * 0.24, knot + Vector3.RIGHT * 0.24, 0.245 * span)
	for i in 9:
		var a := (i - 4) * 0.14
		var p := Vector3(2.19 * sin(a), 3.35 * cos(a) + 0.41, -signf(a) * 0.1) * span
		var tooth := p + Vector3.DOWN * _rng.randf_range(0.13, 0.58)
		_lash(p, tooth, 0.016)
		_rod(tooth, tooth + Vector3(0.055, -0.26, 0.02), 0.071, 0.009, BONE, IVORY)

func _rack(x: float, z: float, angle: float, painted: bool) -> void:
	_at(x, z, angle, 2.65)
	var frame := BoxShape3D.new()
	frame.size = Vector3(4.08, 2.44, 0.33)
	_solid(frame, Vector3.UP * 1.22)
	for side: int in [-1, 1]:
		var p := Vector3(2 * side, 0, 0)
		for end: int in [-1, 1]:
			_rod(p + Vector3.BACK * 0.68 * end, p + Vector3(0.13 * side, 2.91, -0.16 * end), 0.093, 0.056)
		_lash(p + Vector3(0.1 * side, 2.22, 0), p + Vector3(0.1 * side, 2.52, 0), 0.16)
		_stone(p, 0.33)
	_rod(Vector3(-2.47, 2.38, 0), Vector3(2.51, 2.39, 0), 0.104, 0.071)
	if painted:
		_paint(0xd0a36f, SIGN_HIDE)
		for j in 9:
			var t := j / 8.0
			for i in 13:
				var u := (i - 6) / 6.0
				var width := 1.69 - 0.47 * sin(t * PI) + 0.07 * sin(j * 3.7)
				var y := 0.25 + 1.88 * t + (0.13 * cos(u * 7.0) + 0.05 * sin(i * 3.8)) * (t - 0.5)
				_point(Vector3(u * width, y, (u * u - 1.0) * 0.22 + 0.038 * sin(13 * u + t)), u, t)
			if j:
				_join(13, false)
		for side: int in [-1, 1]:
			for j in 5:
				var t := j / 4.0
				var edge := 1.69 - 0.47 * sin(t * PI) + 0.07 * sin(j * 7.4)
				var p := Vector3(side * (edge - 0.06), 0.26 + 1.88 * t, 0)
				_lash(p, Vector3(side * (2.0 + t * 0.1), p.y + (t - 0.5) * 0.42, 0.64 - t * 0.71), 0.022)
		return
	for i in 10:
		var top := Vector3(-1.78 + i * 0.39, _rng.randf_range(1.87, 2.23), 0.04)
		var length := _rng.randf_range(0.74, 1.61)
		_lash(Vector3(top.x, 2.48, 0), top, 0.021)
		_paint(0x893629 if i % 3 else 0x56211c, FLESH)
		for j in 6:
			var t := j / 5.0
			var size := 0.024 + 0.115 * sin(t * PI) + 0.038 * sin(i * 3.9 + j) * sin(t * PI)
			var p := top + Vector3(0.065 * sin(t * 5 + i) * t, -length * t, 0.076 * sin(t * 7) * t)
			_ring(p, Vector3.LEFT * size, Vector3.BACK * size * 0.54, 5, t)
			if j:
				_join(5)
		if i % 3 == 0:
			for j in 4:
				var p := top + Vector3(-0.09, -length * (0.28 + j * 0.11), 0.044)
				_rod(p, p + Vector3(0.24, -0.077, 0.05), 0.035, 0.019, BONE, IVORY)

func _fires(style: int, sheet: QuadMesh) -> void:
	var fires := MultiMesh.new()
	fires.transform_format = MultiMesh.TRANSFORM_3D
	fires.mesh = sheet
	fires.instance_count = 1 + BONFIRES[style].size()
	for i in fires.instance_count:
		var site: Vector2 = Vector2(9, -6) if i == 0 else BONFIRES[style][i - 1]
		var edge := i == 0
		_at(site.x, site.y - (1.25 if edge else 0.0), 0, 1.23)
		var pit := CylinderShape3D.new()
		pit.height = 0.46
		pit.radius = 0.94
		_solid(pit, Vector3.UP * 0.21)
		for j in 13:
			var ray := Vector3.RIGHT.rotated(Vector3.UP, j * TAU / 13.0)
			_stone(ray * 0.91, _rng.randf_range(0.22, 0.32))
			var root := ray * 0.71 + Vector3.UP * 0.08
			_rod(root, root * -0.39 + Vector3.UP * _rng.randf_range(0.27, 0.57), 0.086, 0.053, 0x321f19)
		_rod(Vector3.UP * 0.02, Vector3.UP * 0.16, 0.72, 0.61, 0xff571c, COALS)
		var origin := Vector3(site.x, 0, site.y)
		fires.set_instance_transform(i, Transform3D(Basis.IDENTITY, origin + Vector3.UP * 4.0))
		var light := OmniLight3D.new()
		light.position = origin + Vector3.UP * 1.32
		light.light_color = Color("ffa264") if site.x < 0 else Color("ff903f")
		light.light_energy = 7.8 if site.x < 0 else 6.1
		light.omni_range = 22.0 if site.x < 0 else 16.0
		light.omni_attenuation = 0.91
		light.distance_fade_enabled = true
		light.distance_fade_begin = 46.0
		light.distance_fade_length = 22.0
		_camp.add_child(light)
	var plumes := MultiMeshInstance3D.new()
	plumes.multimesh = fires
	plumes.extra_cull_margin = 3.0
	plumes.visibility_range_end = 96.0
	plumes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_camp.add_child(plumes)
