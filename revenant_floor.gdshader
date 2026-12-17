shader_type spatial;

uniform sampler2D mottling : repeat_enable, filter_linear_mipmap;
varying flat vec2 spill;

void vertex() {
	spill = INSTANCE_CUSTOM.xy;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 offset = vec2(spill.y, spill.y * 3.7);
	float pool = texture(mottling, p * vec2(0.13, 0.24) + offset).r;
	float clot = texture(mottling, p * 0.93 - offset).r;
	float edge = length(p) - 0.56 + (pool - 0.5) * 0.65 + (clot - 0.5) * 0.19;
	if (edge > 0.0 && clot < 0.73 + edge * 0.56) {
		discard;
	}
	float dry = smoothstep(-0.15, 0.0, edge) + spill.x;
	vec3 fresh = vec3(0.38, 0.045, 0.049) * (0.61 + 0.53 * pool + 0.27 * clot);
	ALBEDO = mix(fresh, vec3(0.135, 0.036, 0.028), min(1.0, dry * 0.68));
	ROUGHNESS = min(0.91, 0.25 + 0.38 * dry + 0.17 * clot);
	SPECULAR = 0.32;
	NORMAL_MAP = vec3(0.5 + 0.08 * p * smoothstep(-0.08, 0.0, edge), 1.0);
}
