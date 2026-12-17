shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform float silver = 1.0;

float grain(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float mottling(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(grain(cell), grain(cell + vec2(1, 0)), f.x),
		mix(grain(cell + vec2(0, 1)), grain(cell + vec2(1)), f.x), f.y);
}

void fragment() {
	vec3 tint = COLOR.rgb;
	vec2 pixel = fwidth(UV);
	if (UV.x > 7.0) {
		EMISSION = tint * 0.77;
		ALBEDO = tint * 0.5;
		ROUGHNESS = 0.24;
	} else {
		if (UV.x > 3.0) {
			float strand = UV.x * 23.0 + 1.6 * sin(4.0 * UV.y + UV.x);
			float fiber = mottling(vec2(strand, UV.y * 1.9));
			tint *= silver * (1.0 + (fiber - 0.5) * 1.16 / (1.0 + 15.0 * pixel.x));
			EMISSION = tint * (0.09 + 0.37 * pow(1.0 - abs(dot(VIEW, NORMAL)), 3.0));
		} else {
			vec2 skin = UV * vec2(2400.0, 960.0);
			float wear = mottling(skin * 0.042) * 0.47 + mottling(skin * 0.25) * 0.33;
			float grit = (grain(floor(skin)) - 0.5) / (1.0 + 850.0 * pixel.y);
			tint *= 0.6 + wear + grit * 0.59;
		}
		ALBEDO = tint;
		ROUGHNESS = 0.91;
		SPECULAR = 0.19;
	}
}
