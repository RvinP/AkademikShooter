extends Node3D

const Routes = preload("res://swarm_routes.gd")
const RAM_WIDTH := 1.08
const WEB_WIDTH := 0.48
const WAVE_SPEED := 10.0
const RAYS := 256
const SIGN := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform vec3 tint : source_color;
uniform float charge;
uniform float age;
uniform bool active;
uniform bool ring;
uniform bool web;
uniform float front;
uniform sampler2D reach : filter_nearest, repeat_enable;
uniform float span;
varying vec3 p;
void vertex() {
	p = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	if (ring && VERTEX.y != 0.0) {
		VERTEX.xz *= front;
		p.xz *= front;
	}
}
void fragment() {
	float line = 0.0;
	float fill = 0.0;
	if (ring) {
		float angle = atan(p.x, p.z);
		float r = length(p.xz);
		if (r > texture(reach, vec2(angle / TAU, 0.5)).r * span) { discard; }
		float d = abs(r - front);
		line = 1.0 - smoothstep(0.06, 0.15, d);
		fill = (1.0 - smoothstep(0.1, 0.55, d)) * 0.75;
		if (p.y != 0.0) {
			float tooth = 0.12 + 0.33 * pow(abs(cos(angle * 32.0)), 4.0);
			if (p.y + 0.23 > tooth) { discard; }
			line = smoothstep(0.8, 1.0, (p.y + 0.23) / tooth);
		}
	} else if (p.y != 0.0) {
		float h = UV.y;
		float bow = sin(p.z * 3.9 + age * 3.0) * 0.08;
		float diagonal = abs(abs(fract(p.z * 0.82) - 0.5) * 2.0 - h);
		line = 1.0 - smoothstep(0.01, 0.035, min(diagonal, abs(h - 0.45 - bow)));
		line = max(line, 1.0 - smoothstep(0.015, 0.055, min(h, 1.0 - h)));
		fill = 0.12;
	} else {
		float edge = abs(UV.x * 2.0 - 1.0);
		line = smoothstep(0.84, 0.96, edge);
		float arrow = (p.z + edge * 0.65) * 4.5 - age * 12.0;
		line = max(line, web ? 1.0 - smoothstep(0.04, 0.19, edge) : smoothstep(0.79, 0.93, cos(arrow)));
		fill = 0.23 + charge * 0.25;
	}
	ALBEDO = mix(tint, vec3(1.0, 0.89, 0.73), line * (active ? 0.8 : 0.42));
	ALPHA = clamp(fill + line * (active ? 1.0 : 0.7 + 0.25 * sin(age * 19.0)), 0.0, 1.0);
}
"""

var _ink := ShaderMaterial.new()
var _lanes: Array[Node3D] = []
var _limits: Image
var _texture: ImageTexture
var _rim: MeshInstance3D
var _wash: MeshInstance3D

func setup(wave: int, tint: Color) -> void:
	top_level = true
	hide()
	_ink.shader = Shader.new()
	_ink.shader.code = SIGN
	_ink.set_shader_parameter("tint", tint)
	var floor := PlaneMesh.new()
	floor.size = Vector2.ONE
	if wave == 5:
		_ink.set_shader_parameter("ring", true)
		_limits = Image.create_empty(RAYS, 1, false, Image.FORMAT_L8)
		_texture = ImageTexture.create_from_image(_limits)
		_ink.set_shader_parameter("reach", _texture)
		var rim := CylinderMesh.new()
		rim.radial_segments = RAYS
		rim.top_radius = 1.0
		rim.bottom_radius = 1.0
		rim.height = 0.46
		rim.rings = 0
		rim.cap_top = false
		rim.cap_bottom = false
		_rim = _shape(self, rim, 0.24)
		_wash = _shape(self, floor, 0.034)
	else:
		var web := wave == 6
		_ink.set_shader_parameter("web", web)
		var curtain := PlaneMesh.new()
		curtain.orientation = PlaneMesh.FACE_X
		curtain.size = Vector2(1.0, 1.24)
		for i in (4 if web else 1):
			var arm := Node3D.new()
			add_child(arm)
			_lanes.append(arm)
			_shape(arm, floor, 0.034)
			if web:
				_shape(arm, curtain, 0.65)

func _shape(host: Node3D, mesh: Mesh, y: float) -> MeshInstance3D:
	var effect := MeshInstance3D.new()
	effect.mesh = mesh
	effect.material_override = _ink
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effect.position.y = y
	host.add_child(effect)
	return effect

func lane(index: int, axis: Vector3) -> void:
	var arm := _lanes[index]
	arm.visible = axis.length_squared() > 0.0001
	if arm.visible:
		arm.position = axis * 0.5
		arm.rotation.y = atan2(axis.x, axis.z)
		arm.scale = Vector3(2.0 * (WEB_WIDTH if _lanes.size() > 1 else RAM_WIDTH), 1.0, axis.length())

func clip_ring(routes: Routes, distance: float) -> void:
	var origin := global_position
	for i in RAYS:
		var ray := Vector3.BACK.rotated(Vector3.UP, (i + 0.5) * TAU / RAYS)
		var end := routes.landing(origin, origin + ray * distance)
		_limits.set_pixel(i, 0, Color(origin.distance_to(end) / distance, 0, 0))
	_texture.update(_limits)
	_ink.set_shader_parameter("span", distance)
	_rim.extra_cull_margin = distance
	_wash.scale = Vector3(distance * 2.0, 1, distance * 2.0)

func pose(wind: float, active: bool, age: float) -> void:
	_ink.set_shader_parameter("charge", wind)
	_ink.set_shader_parameter("active", active)
	_ink.set_shader_parameter("age", age)
	if _limits:
		_ink.set_shader_parameter("front", maxf(0.04, age * WAVE_SPEED) if active else 2.2 - wind * 1.68)
	elif _lanes.size() > 1:
		for arm in _lanes:
			arm.scale.y = 1.0 if active else 0.08 + 0.31 * wind
