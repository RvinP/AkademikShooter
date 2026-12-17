shader_type spatial;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 bark = vec3(0.134, 0.119, 0.103);
	if (UV.x > 0.025) {
		vec2 uv = vec2(world.x * 0.79 + world.z * 0.61, world.y);
		vec3 crack = texture(patina, uv * vec2(0.64, 0.12)).rgb;
		vec3 peel = texture(patina, uv * vec2(0.13, 0.56) + crack.rg * 0.012).rgb;
		float line = texture(patina, uv * vec2(0.29, 1.59)).b;
		float wound = smoothstep(0.515, 0.63, peel.b * 0.57 + line * 0.43 + (crack.r - 0.49) * 0.23);
		float foot = smoothstep(0.13, 1.96, UV.y + 2.7 * (crack.r - 0.43));
		float paper = smoothstep(0.025, 0.091, UV.x) * (1.0 - wound) * foot;
		bark = mix(bark * (0.48 + crack.r), vec3(0.83, 0.812, 0.77) * (0.66 + peel.r * 0.59), paper);
		NORMAL = normalize(NORMAL + vec3(crack.r - 0.49, line - 0.45, peel.r - 0.49) * 0.33);
	}
	ALBEDO = bark;
	ROUGHNESS = 0.87;
}
