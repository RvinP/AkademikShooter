shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;

uniform float age;
uniform float call;
varying vec2 point;

void vertex() {
	point = VERTEX.xy;
}

void fragment() {
	vec2 p = point;
	float radius = length(p);
	float a = atan(p.y, p.x) + 0.036 * age;
	float rays = pow(abs(cos(a * 12.0)), 19.0);
	float ring = abs(radius - 1.17);
	float width = max(0.035, fwidth(radius));
	float arc = 1.0 - smoothstep(0.018, 0.047 + width, ring);
	arc += 0.74 * (1.0 - smoothstep(0.0, 0.018 + width, abs(radius - 1.42)));
	arc += rays * smoothstep(1.12, 1.2, radius) * (1.0 - smoothstep(1.44, 1.94 + 0.48 * cos(a * 4.0), radius));
	float glow = 0.63 * exp(-ring * 2.56) + 0.29 * exp(-radius * 0.47);
	float y = p.y * 0.037;
	float beam = (p.x - p.y * 0.31) / (1.0 - y);
	float grit = sin(beam * 7.3 + age * 0.31) + sin(beam * 13.2 - age * 0.24);
	float streaks = pow(0.5 + 0.5 * cos(beam * 2.72 + sin(beam * 1.09 + age * 0.33)), 4.0);
	float falloff = exp(-0.045 * beam * beam) * (1.0 - smoothstep(0.42, 0.5, abs(UV.x - 0.5)));
	falloff *= smoothstep(-10.0, 1.5, p.y) * (1.0 - smoothstep(14.0, 19.0, p.y));
	float shafts = (0.17 + 0.044 * grit + 0.37 * streaks) * falloff;
	vec3 gold = vec3(1.0, 0.72, 0.32);
	ALBEDO = (gold * (1.75 * arc + glow) + vec3(1.0, 0.92, 0.79) * shafts) * (0.88 + 0.85 * call);
	ALPHA = 1.0;
}
