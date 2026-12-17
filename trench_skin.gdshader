shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float age;
uniform float charge;
uniform float decay;
uniform bool crown;
varying vec3 skin;

void vertex() {
	skin = VERTEX;
	if (crown) {
		float angle = atan(skin.y, skin.x);
		float radius = length(skin.xy);
		float flex = sin(5.0 * angle - age * 1.7 + radius * 0.18);
		float tip = 1.0 - smoothstep(13.0, 40.0, radius);
		VERTEX.xy *= 1.0 + tip * (0.12 * flex - 0.37 * charge - 0.48 * decay);
		VERTEX.z += (1.7 + tip * 3.2) * flex + charge * tip * 12.0;
	} else {
		float drift = smoothstep(0.0, 46.0, -skin.y);
		float flow = 0.19 * skin.y + age * 2.1 + skin.z * 0.12;
		VERTEX.x += drift * (5.0 * sin(flow) + 2.4 * cos(0.13 * skin.x - age));
		VERTEX.z += drift * (4.0 * cos(flow * 0.84) + 8.0 * charge);
		VERTEX.y += drift * (2.1 * sin(flow) + charge * 9.0);
		VERTEX.x *= 1.0 - drift * charge * 0.35;
	}
}

void fragment() {
	vec2 uv = vec2(skin.x + 0.54 * skin.y, skin.z - 0.77 * skin.y);
	float stain = texture(grain, uv * 0.096).r;
	float cell = texture(grain, uv * vec2(0.38, 0.19) + stain * 0.14).r;
	float pore = texture(grain, uv * 2.9).r;
	float lace = 1.0 - smoothstep(0.008, 0.051, abs(cell - 0.52));
	float lip = pow(1.0 - abs(dot(VIEW, NORMAL)), 2.0);
	float path = crown ? length(skin.xy) : skin.y;
	float pulse = pow(0.5 + 0.5 * cos(path * 0.68 + age * 3.85 + cell * 2.1), 5.0);
	vec3 tissue = COLOR.rgb * (0.42 + stain + pore * 0.37) * (1.0 - lace * 0.43);
	vec3 glow = mix(COLOR.rgb, vec3(1.0, 0.17, 0.08), charge * 0.86);
	ALBEDO = tissue;
	ROUGHNESS = 0.21 + 0.38 * pore;
	SPECULAR = 0.52;
	EMISSION = (glow * COLOR.a * (0.31 + 0.92 * pulse + lip * 0.42 + 0.44 * charge) +
		vec3(0.075, 0.25, 0.34) * lip * (0.36 + stain) + tissue * 0.13) * (1.0 - decay);
}
