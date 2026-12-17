shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float progress;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.2;
	float d = length(p);
	float clot = texture(grain, UV * 0.83).r;
	float streak = texture(grain, p / max(d, 0.01) * 0.31 + 0.12 * clot).r;
	float lip = d + (0.5 - clot) * 0.074 + (0.5 - streak) * 0.15;
	float ring = 1.0 - smoothstep(0.014, 0.062, abs(lip - 0.94));
	float front = 1.0 - smoothstep(0.0, 0.12, abs(lip - progress));
	float heat = step(progress, 1.0) * (ring + front + progress * progress * streak);
	ALBEDO = vec3(0.44, 0.007, 0.017) * clot + vec3(1.72, 0.21, 0.05) * heat;
	ALPHA = (1.0 - smoothstep(0.98, 1.01, lip)) * (1.0 - smoothstep(1.22, 1.8, progress)) * clamp(0.25 + 0.6 * streak + heat, 0.0, 1.0);
}
