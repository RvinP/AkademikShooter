extends Node3D

signal damage(amount: int)

const Night = preload("res://coven_night.gd")
const Demon = preload("res://coven_demon.gd")
const M = preload("res://masonry.gd")
const COURT = [Vector2(-6.62, -12.62), Vector2(6.62, -12.62), Vector2(6.62, 3), Vector2(4, 5.62), Vector2(-4, 5.62), Vector2(-6.62, 3)]
const SPELLS = [
	{ hint = "ZEJDŹ Z LINII", windup = 1.18, duration = 0.26, width = 0.78, harm = 14 },
	{ hint = "WYJDŹ Z KRĘGU", windup = 1.34, duration = 1.55, width = 2.15, harm = 12 },
	{ hint = "SKOCZ", windup = 0.96, duration = 2.28, width = 0.42, harm = 12 },
]
const SPEED = 8.7
const SIGN = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform vec3 tint : source_color;
uniform int school;
uniform vec2 origin;
uniform vec2 aim;
uniform float width;
uniform float charge;
uniform float radius;
uniform float elapsed;
varying vec2 p;
void vertex() {
    p = VERTEX.xz;
}
void fragment() {
    vec2 delta = p - origin;
    float r = length(delta);
    float d = r - radius;
    float detail = 0.0;
    if (school == 0) {
        d = dot(delta, vec2(-aim.y, aim.x));
        float along = dot(aim, delta);
        if (along < 0.0) { discard; }
        detail = max(1.0 - smoothstep(0.02, 0.09, abs(d)), smoothstep(0.82, 1.0, cos(along * 7.0 - elapsed * 18.0)));
    } else if (school == 1) {
        float a = atan(delta.y, delta.x) + elapsed * 0.9;
        detail = step(0.15, cos(a * 14.0)) * smoothstep(0.60, 0.69, r / width);
        detail += 1.0 - smoothstep(0.03, 0.09, abs(r - width * (1.0 - charge)));
    } else if (charge < 1.0) {
        d = r - 0.45 - 1.45 * (1.0 - charge);
    }
    float edge = abs(d) - width;
    if (edge > 0.45) { discard; }
    float border = 1.0 - smoothstep(0.04, 0.113, abs(edge));
    float inside = 1.0 - smoothstep(-0.02, 0.08, edge);
    float hot = step(1.0, charge);
    float flare = max(border, detail * inside);
    ALBEDO = mix(tint, vec3(1.0), 0.54 * flare + hot * 0.26);
    ALPHA = clamp(flare * 0.92 + inside * (0.24 + 0.46 * hot + 0.18 * charge) + 0.23 * (1.0 - smoothstep(0.0, 0.45, abs(edge))), 0.0, 1.0);
}
"""

var warning := CanvasLayer.new()
var _hint := Label.new()
var _bar := ColorRect.new()
var _night := Night.new()
var _demons: Array[Demon] = []
var _arena := PackedVector2Array(COURT)
var _effect := Node3D.new()
var _sign := ShaderMaterial.new()
var _thread := MeshInstance3D.new()
var _fire := OmniLight3D.new()
var _time := 0.0
var _school := Demon.OPTICS
var _clock := -0.5
var _source: Vector2
var _target: Vector2
var _direction: Vector2
var _spent := false

func setup(campus: Node3D) -> void:
	add_child(_night)
	_night.setup(campus)
	var m := M.new()
	for i in campus.galleries.size():
		var demon := Demon.new()
		campus.galleries[i].add_child(demon)
		demon.setup(i, m)
		_demons.append(demon)
	m.finish()
	m.free()
	add_child(_effect)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Geometry2D.triangulate_polygon(_arena):
		surface.add_vertex(Vector3(_arena[i].x, 0.035, _arena[i].y))
	var field := MeshInstance3D.new()
	field.mesh = surface.commit()
	_sign.shader = Shader.new()
	_sign.shader.code = SIGN
	field.material_override = _sign
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_effect.add_child(field)
	var strand := StandardMaterial3D.new()
	strand.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_thread.mesh = BoxMesh.new()
	_thread.material_override = strand
	_thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_effect.add_child(_thread)
	_fire.omni_range = 4.25
	_effect.add_child(_fire)
	add_child(warning)
	warning.add_child(_hint)
	_hint.set_anchors_preset(Control.PRESET_CENTER)
	_hint.anchor_top = 0.62
	_hint.anchor_bottom = 0.62
	_hint.offset_left = -240
	_hint.offset_right = 240
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 19)
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.add_child(_bar)
	_bar.position = Vector2(120, 31)
	_bar.size = Vector2(240, 4)
	_retire()

func _retire() -> void:
	_effect.hide()
	_hint.hide()
	_clock = -0.55

func advance(delta: float, player: Vector3) -> void:
	_time += delta
	_night.fill.position = player + Vector3.UP * 1.85
	var point := Vector2(player.x, player.z)
	var spell: Dictionary = SPELLS[_school]
	if not Geometry2D.is_point_in_polygon(point, _arena):
		if _clock >= 0:
			_school = (_school + 1) % SPELLS.size()
		_retire()
	else:
		_clock += delta
		if _clock >= 0 and not _effect.visible:
			_begin(point, spell)
	var charge := clampf(_clock / spell.windup, 0, 1)
	for i in _demons.size():
		_demons[i].pose(_time, player, charge if i == _school else 0.0)
	if _clock < 0:
		return
	var active: float = _clock - spell.windup
	var radius := maxf(active * SPEED, 0.0) if _school == Demon.ACOUSTICS else 0.0
	var distance := point.distance_to(_source)
	var eta := -active
	if _school == Demon.ACOUSTICS:
		eta += maxf(0, distance - spell.width) / SPEED
	_show_cast(point, radius, charge, eta)
	if active >= 0 and not _spent:
		match _school:
			Demon.OPTICS:
				var offset := point - _source
				_spent = offset.dot(_direction) >= 0 and absf(offset.cross(_direction)) <= spell.width
			Demon.ROBOTICS:
				_spent = point.distance_to(_target) <= spell.width
			Demon.ACOUSTICS:
				_spent = distance <= radius + spell.width
		if _spent and (_school != Demon.ACOUSTICS or player.y < 0.42):
			damage.emit(spell.harm)
	if active >= spell.duration:
		_school = (_school + 1) % SPELLS.size()
		_retire()

func _begin(point: Vector2, spell: Dictionary) -> void:
	var demon := _demons[_school]
	var lip := demon.get_parent_node_3d().to_global(Vector3(0, 0, 1.8))
	_source = Vector2(lip.x, lip.z)
	_target = point
	_direction = _source.direction_to(point)
	if _direction.is_zero_approx():
		_direction = _source.direction_to(Vector2(0, -5))
	_spent = false
	_sign.set_shader_parameter("school", _school)
	_sign.set_shader_parameter("tint", demon.color)
	_sign.set_shader_parameter("origin", _target if _school == Demon.ROBOTICS else _source)
	_sign.set_shader_parameter("aim", _direction)
	_sign.set_shader_parameter("width", spell.width)
	_thread.material_override.albedo_color = demon.color
	_fire.light_color = demon.color
	_hint.text = "%s    /    %s" % [demon.name.to_upper(), spell.hint]
	_hint.add_theme_color_override("font_color", demon.color)
	_bar.color = demon.color
	_hint.show()
	_effect.show()

func _show_cast(point: Vector2, radius: float, charge: float, eta: float) -> void:
	_sign.set_shader_parameter("charge", charge)
	_sign.set_shader_parameter("radius", radius)
	_sign.set_shader_parameter("elapsed", _clock)
	_hint.visible = not _spent and (_school != Demon.ACOUSTICS or eta > -0.05)
	_bar.scale.x = clampf(eta / SPELLS[_school].windup, 0.0, 1.0)
	var origin := _demons[_school].heart.global_position
	var tip := _source if _school == Demon.ACOUSTICS else _target
	var end := Vector3(tip.x, 0.06, tip.y)
	var axis := end - origin
	var thickness := 0.028 + 0.062 * charge
	var turn := Basis(Quaternion(Vector3.UP, axis.normalized()))
	_thread.transform = Transform3D(turn, (origin + end) * 0.5).scaled_local(Vector3(thickness, axis.length(), thickness))
	if _school == Demon.ACOUSTICS:
		tip += _source.direction_to(point) * radius
	_fire.position = Vector3(tip.x, 0.68, tip.y)
	_fire.light_energy = 0.75 + 3.65 * charge * charge
