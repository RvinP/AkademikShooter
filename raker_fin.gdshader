shader_type spatial;
render_mode cull_disabled;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform bool wing;
uniform float age;
uniform float strain;
uniform float sink;
varying vec3 skin;

void vertex() {
	skin = VERTEX;
	if (wing) {
		float edge = smoothstep(10.0, 110.0, abs(skin.x));
		float wave = 1.68 * age - abs(skin.x) * 0.054 + skin.z * 0.035;
		VERTEX.y += edge * (18.0 * sin(wave) + 25.0 * strain - 55.0 * sink);
		VERTEX.z += edge * (9.0 * cos(wave) - 25.0 * strain);
	} else {
		float tail = smoothstep(14.0, 48.0, -skin.z);
		float wave = age * 1.64 + skin.z * 0.099;
		VERTEX.x += tail * (19.0 * sin(wave) + 7.0 * strain);
		VERTEX.y += tail * (13.0 * cos(wave * 1.5) + 46.0 * sink);
		VERTEX.z += tail * 8.0 * sin(skin.y * 0.078 + age);
	}
}

void fragment() {
	vec2 uv = skin.xy + vec2(0.32, -0.27) * skin.z;
	vec3 grain = texture(patina, uv * 0.031).rgb;
	float pores = texture(patina, uv * 0.2 + grain.rb * 0.08).g;
	float vein = exp(-abs(grain.g + pores * 0.2 - 0.55) * 31.0);
	vec3 flesh = COLOR.rgb * (0.28 + grain.r + 0.75 * pores);
	float lamps = COLOR.a;
	if (wing) {
		float rib = abs(sin(UV.x * 67.0 + UV.y * 2.8 + grain.b * 0.37));
		float band = fract(UV.y * 7.0 + sin(UV.x * 29.0) * 0.25);
		float dots = 1.0 - smoothstep(0.12, 0.36, length(vec2(rib, band - 0.5)));
		lamps += dots * (0.7 + 0.3 * sin(7.0 * UV.x - age * 2.1));
		flesh *= 0.57 + 0.36 * rib + 0.35 * exp(-rib * 12.0);
	}
	float rim = pow(1.0 - abs(dot(VIEW, NORMAL)), 3.0);
	ALBEDO = flesh * (1.0 - 0.55 * vein);
	ROUGHNESS = 0.29 + pores * 0.21;
	EMISSION = (0.1 + 0.35 * rim) * flesh + lamps * mix(vec3(0.17, 0.91, 0.86), vec3(1.0, 0.23, 0.06), strain) * (1.0 - sink);
}
