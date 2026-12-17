shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform float age;
uniform float call;

void vertex() {
	if (COLOR.a > 0.3 && COLOR.a < 0.7) {
		float span = abs(VERTEX.x);
		float beat = age * 1.93 - span * 0.19 + sign(VERTEX.x) * 0.24;
		VERTEX.y += span * (0.105 * sin(beat) + 0.115 * call);
		VERTEX.z += span * (0.13 * cos(beat) + 0.037 * sin(age * 5.1 + VERTEX.x) * UV.y);
		VERTEX.x += 0.13 * sin(beat + UV.y * 1.8) * UV.y;
	} else if (COLOR.a < 0.3) {
		float hem = smoothstep(0.9, 5.5, -VERTEX.y);
		VERTEX.x += 0.59 * hem * sin(2.4 * age + VERTEX.y * 1.4);
		VERTEX.z += 0.32 * hem * sin(3.2 * age + VERTEX.x * 2.8 + VERTEX.y);
	}
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (dot(n, VIEW) < 0.0) {
		n = -n;
	}
	float rim = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	float light = dot(n, vec3(0.38, 0.81, 0.44));
	vec3 c = COLOR.rgb;
	if (COLOR.a > 0.7) {
		float shine = pow(max(0.0, dot(n, normalize(VIEW + vec3(0.3, 0.92, 0.26)))), 12.0);
		float glint = pow(abs(sin(UV.x * 9.4248 + 0.33)), 13.0);
		float inner = smoothstep(0.75, 0.92, UV.y);
		c *= vec3(1.0, 0.76, 0.48) * (0.84 + 0.58 * light + 0.31 * rim);
		c += vec3(1.0, 0.92, 0.61) * (0.51 * glint + 1.62 * shine + 0.12 * call);
		c = mix(c, vec3(0.18, 0.057, 0.012) + vec3(1.35, 0.72, 0.16) * call, inner);
	} else if (COLOR.a > 0.3) {
		float shaft = abs(UV.x - 0.5);
		float barb = sin(87.0 * (UV.y - 0.39 * shaft)) * (1.0 - smoothstep(0.012, 0.064, fwidth(UV.y)));
		c *= 1.06 + 0.23 * light + 0.18 * call + 0.095 * barb;
		c += vec3(0.32, 0.31, 0.27) * (1.0 - smoothstep(0.0, 0.105, shaft));
		c += vec3(0.23, 0.17, 0.098) * (0.31 + call) * UV.y;
	} else {
		float pleat = sin(62.83 * UV.x + sin(UV.y * 16.0));
		c *= 0.78 + 0.42 * light + 0.09 * pleat;
		c += vec3(0.58, 0.48, 0.31) * rim * rim * (0.82 + call) * COLOR.r;
	}
	ALBEDO = c;
}
