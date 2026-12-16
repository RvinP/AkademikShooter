extends Node3D

const M = preload("res://masonry.gd")
const Eclipse = preload("res://eclipse.gd")
const WET_STONE = """
shader_type spatial;
render_mode depth_draw_never;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 stone;
void vertex() {
    stone = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
    float pool = texture(grain, stone * 0.006).r;
    float ripple = texture(grain, stone * vec2(0.13, 0.38)).r - 0.5;
    float grit = texture(grain, stone * 0.86).r - 0.5;
    float wet = smoothstep(0.24, 0.74, pool + ripple * 0.3);
    NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(grit, 0.0, ripple, 0.0)).xyz * 0.18);
    ALBEDO = vec3(0.018, 0.037, 0.067);
    ROUGHNESS = mix(0.42, 0.13, wet);
    SPECULAR = 0.95;
    ALPHA = 0.18 + 0.36 * wet;
}
"""

var fill := OmniLight3D.new()

func setup(campus: Node3D) -> void:
	Eclipse.apply_to(campus)
	for lamp: OmniLight3D in campus.find_children("*", "OmniLight3D", false, false):
		if lamp.position.z > 7:
			lamp.light_color = Color("ffae53")
			lamp.light_energy = 3.8
			lamp.omni_range = 6.4
		elif lamp.position.x != 0:
			lamp.position.y = 8.45
			lamp.light_energy = 3.2
			lamp.omni_range = 10.0
		else:
			lamp.light_color = Color("79baff")
			lamp.light_energy = 1.3
	_lanterns()
	var masonry: MultiMeshInstance3D = campus.find_children("*", "MultiMeshInstance3D", false, false)[0]
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = WET_STONE
	material.set_shader_parameter("grain", masonry.material_override.get_shader_parameter("grain"))
	for z in [-4.5, 23.0]:
		var stone := MeshInstance3D.new()
		var floor_mesh := PlaneMesh.new()
		floor_mesh.size = Vector2(20, 23) if z < 0 else Vector2(48, 32)
		stone.mesh = floor_mesh
		stone.position = Vector3(0, 0.002, z)
		stone.material_override = material
		stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(stone)
	fill.light_color = Color("ffe5cb")
	fill.omni_range = 6.8
	fill.omni_attenuation = 0.92
	fill.light_energy = 0.72
	fill.position = Vector3(0, 1.85, 25)
	add_child(fill)

func _lanterns() -> void:
	var glow := GradientTexture2D.new()
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0.0, 0.23, 1.0])
	glow.gradient.colors = PackedColorArray([Color("fff2aed9"), Color("ffad4d50"), Color("f97a2800")])
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1, 0.5)
	var m := M.new()
	m.at(self)
	for side in [-1, 1]:
		var sconce := Vector3(side * 3.35, 3.1, 7.92)
		m.beam(sconce, sconce + Vector3.FORWARD * 0.75, 0.14, M.IRON)
		m.put(sconce, Vector3(0.44, 0.77, 0.44), M.LAMP, M.GLOW)
		for y in [-0.43, 0.43]:
			m.put(sconce + Vector3.UP * y, Vector3(0.58, 0.11, 0.58), M.GOLD, M.COPPER)
		m.put(sconce + Vector3.UP * 0.64, Vector3(0.86, 0.35, 0.86), M.PATINA, M.COPPER, M.SPIRE)
		for z in [11.7, 17.7, 23.7]:
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(side * 5.87, 3.55, z)
			lamp.light_color = Color("ffab52")
			lamp.light_energy = 3.2
			lamp.omni_range = 7.7
			lamp.omni_attenuation = 1.65
			add_child(lamp)
			var halo := Sprite3D.new()
			halo.position = lamp.position + Vector3.UP * 0.18
			halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			halo.texture = glow
			halo.pixel_size = 3.5 / glow.width
			add_child(halo)
	m.finish()
	m.free()
