shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 pulse;
uniform bool portrait;
uniform float age;
uniform float jaw;
varying vec3 hide;

void vertex() {
	hide = VERTEX;
	if (portrait) {
		float chin = smoothstep(0.52, 1.04, -hide.y) * (1.0 - smoothstep(0.55, 1.04, abs(hide.x)));
		VERTEX.yz -= chin * jaw * vec2(1.0, 0.35);
		float locks = smoothstep(0.0, 3.2, 0.93 - hide.y) * smoothstep(0.89, 1.4, length(hide.xz));
		float gust = age * 3.7 + hide.y * 3.2 + hide.z * 2.8;
		VERTEX.xz += locks * vec2(0.16 * sin(gust), 0.24 * cos(gust * 0.7));
	}
}

void fragment() {
	vec2 uv = hide.xy + vec2(0.41, -0.46) * hide.z;
	float stain = texture(grain, uv * 0.119).r;
	float grainy = texture(grain, uv * 0.63 + 0.13 * stain).r;
	float streak = texture(grain, uv * vec2(1.46, 0.21) + grainy * 0.09).r;
	float pock = smoothstep(0.57, 0.75, grainy + 0.12 * streak);
	float gilding = smoothstep(0.07, 0.27, COLOR.g - COLOR.b) * smoothstep(0.14, 0.3, COLOR.g);
	float ivory = smoothstep(0.42, 0.75, COLOR.b);
	float dark = 1.0 - smoothstep(0.14, 0.33, COLOR.r);
	float relief = 0.009 * grainy + 0.005 * streak + 0.005 * pock;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	vec3 slope = (dFdx(relief) * a + dFdy(relief) * b) * sign(det) / max(abs(det), 0.0000001);
	NORMAL = normalize(NORMAL - slope);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float grime = smoothstep(0.37, 0.64, 0.48 * stain + 0.52 * streak);
	vec3 surface = COLOR.rgb * (0.54 + 0.57 * stain + 0.32 * grainy - 0.24 * pock);
	surface *= mix(vec3(1.0), vec3(0.66, 0.53, 0.45), grime);
	ALBEDO = surface;
	METALLIC = gilding * (0.76 - 0.38 * grime) + dark * 0.19;
	ROUGHNESS = 0.31 + 0.26 * grainy + 0.15 * grime - 0.14 * dark - 0.16 * gilding;
	SPECULAR = 0.56;
	vec3 ember = vec3(1.0, 0.111, 0.023);
	vec3 edge = mix(vec3(0.28, 0.14, 0.067), vec3(0.16, 0.184, 0.23), dark);
	vec3 glaze = rim * (edge + pulse.y * ember * 0.36) * (0.6 + stain);
	glaze += surface * (0.12 + 0.31 * gilding + 0.21 * ivory);
	glaze += COLOR.a * (COLOR.rgb * (0.68 + 1.19 * pulse.x + 0.57 * pulse.y) + ember * pulse.x);
	glaze += pulse.z * vec3(0.55, 0.213, 0.105) * (0.45 + rim + 0.48 * grainy);
	if (portrait) {
		vec2 eye = vec2(abs(hide.x) - 0.46, hide.y - 0.304);
		float fire = exp(-dot(eye * vec2(17.0, 27.0), eye)) * smoothstep(0.66, 0.92, hide.z);
		glaze += fire * (ember * 0.66 + COLOR.a * vec3(1.1, 0.92, 0.64));
	}
	EMISSION = glaze;
}
