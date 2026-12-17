shader_type spatial;

uniform sampler2D flow : repeat_enable, filter_linear_mipmap;
varying vec3 skin;
varying float beat;
varying float tilt;

void vertex() {
	skin = VERTEX;
	tilt = NORMAL.y;
	beat = 0.5 + 0.5 * sin(TIME * 2.4 + skin.z * 0.35 - skin.y * 0.42);
	float breath = sin(TIME * 1.21 - skin.z * 0.3);
	VERTEX.y += 0.12 * breath * smoothstep(2.9, 6.2, skin.y);
	if (abs(UV.y - 2.0) < 0.5) {
		float loose = sin(UV.x * 2.61);
		VERTEX.xz += loose * vec2(sin(skin.y * 2.7 + TIME * 1.75), breath) * 0.16;
		VERTEX += NORMAL * (0.03 * beat);
	} else if (abs(UV.y - 1.0) > 0.5) {
		VERTEX += NORMAL * (0.065 * beat);
	}
}

void fragment() {
	vec2 uv = skin.xz + skin.y * vec2(0.39, 0.62);
	float knot = texture(flow, uv * 0.061).r - 0.5;
	float pulp = texture(flow, uv.yx * 0.34 + knot * 0.08).r - 0.5;
	float fibers = texture(flow, vec2(skin.x + skin.z * 0.64, skin.y * 0.17) * 0.49 + knot * 0.14).r - 0.5;
	float silk = smoothstep(0.08, 0.36, fibers + 0.24 * pulp);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	vec3 reflection = vec3(0.29, 0.63, 0.74) * rim * (0.54 + silk + pulp);
	if (abs(UV.y - 1.0) < 0.5) {
		float barb = smoothstep(0.04, 0.37, UV.x + fibers * 0.34 + knot * 0.39);
		float clot = smoothstep(0.65, 0.94, UV.x + knot * 0.34 + silk * 0.25);
		vec3 enamel = mix(vec3(0.47, 0.053, 0.049), vec3(0.96, 0.82, 0.6), barb);
		ALBEDO = mix(enamel, vec3(0.44, 0.011, 0.028), clot) * (0.87 + knot + pulp * 0.33);
		EMISSION = ALBEDO * 0.34 + reflection * 0.68;
		ROUGHNESS = 0.28 - 0.14 * silk;
	} else {
		float artery = 1.0 - smoothstep(0.016, 0.058, abs(knot + 0.24 * pulp));
		float bleed = smoothstep(0.26, 0.61, fibers + 0.28 * sin(skin.y * 5.2 + TIME * 2.8 + knot * 3.0));
		float torn = 0.0;
		if (UV.y > 2.5) {
			float h = tilt * 1.35;
			float x = abs(skin.x - h * 0.29 + pulp * 0.16);
			float slash = abs(mod(x, 0.79) - 0.395) + 0.18 * h * h;
			torn = (1.0 - smoothstep(0.05, 0.17, slash)) * (1.0 - step(2.37, x));
		}
		vec3 red = mix(vec3(0.22, 0.006, 0.021), vec3(0.88, 0.095, 0.12), clamp(0.47 + knot * 1.45 + pulp, 0.0, 1.0));
		ALBEDO = red * (0.81 + fibers + 0.45 * silk);
		EMISSION = red * (0.36 + artery * (0.49 + beat * 0.52) + bleed * 0.62) + reflection;
		EMISSION += vec3(1.95, 0.55, 0.19) * torn * (0.82 + beat * 0.5);
		ROUGHNESS = 0.19 - silk * 0.09;
	}
}
