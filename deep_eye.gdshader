shader_type spatial;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform vec2 pupil;
uniform vec2 gaze;
uniform float age;
uniform float gap;
uniform float flare;
varying vec3 skin;

void vertex() {
	skin = VERTEX;
	float rim = smoothstep(25.0, 46.0, length(skin.xy));
	float swell = 1.8 * sin(0.26 * skin.x + 0.13 * skin.y + age) + sin(0.43 * skin.y);
	float rib = cos(1.17 * length(skin.xy * vec2(0.67, 1.0)) + 0.9 * sin(skin.x * 0.59));
	VERTEX += NORMAL * rim * (rib + swell);
}

vec3 iris(vec2 p, vec3 grain) {
	vec2 eye = p / 17.0;
	float r = length(eye);
	float slit = length(p / pupil);
	float a = atan(eye.y, eye.x);
	vec2 polar = vec2(a / TAU, r);
	float rays = texture(patina, polar * vec2(3.0, 0.044)).r;
	float lines = texture(patina, polar * vec2(10.0, 0.14)).g;
	float fibers = 0.5 + 0.5 * cos(187.0 * a + 4.0 * rays + 3.0 * sin(48.0 * a - r * 4.0));
	float ring = 1.0 - smoothstep(0.69, 1.03, r);
	float halo = exp(-abs(slit - 1.11) * 9.0) + exp(-abs(r - 0.92) * 24.0);
	vec3 strands = mix(vec3(0.045, 0.27, 0.31), vec3(0.68, 0.97, 0.81), rays);
	strands = mix(strands, vec3(1.0, 0.43, 0.18), flare);
	vec3 color = strands * (ring + halo) * (0.18 + lines + fibers * 0.36);
	color += vec3(0.054, 0.105, 0.11) * (grain.r + grain.b);
	color += vec3(0.64, 0.91, 0.78) * exp(-abs(slit - 1.035) * 35.0);
	color *= smoothstep(0.98, 1.02, slit);
	vec2 glint = eye - vec2(-0.15, 0.26);
	color += vec3(0.76, 0.98, 1.0) * exp(-length(glint * vec2(15.0, 54.0))) * (0.64 + grain.b);
	color += vec3(0.31, 0.48, 0.57) * exp(-abs(r - 0.62) * 35.0) * smoothstep(0.37, 0.64, eye.y) * grain.b;
	return color;
}

void fragment() {
	vec2 p = skin.xy - gaze;
	vec2 uv = skin.xy + vec2(-0.29, 0.44) * skin.z;
	vec3 scales = texture(patina, uv * 0.037).rgb;
	vec3 grit = texture(patina, uv * 0.25 + scales.gb * 0.19).rgb;
	float fold = abs(p.y + 0.3 * sin(p.x * 0.33));
	float arch = 0.019 * skin.x * skin.x;
	float lid = fold + arch * gap / 12.6 - gap;
	float crease = (fold + arch - gap) * 1.22 + scales.r * 3.1 + 1.65 * sin(0.4 * skin.x + scales.g * 3.0);
	float ridges = 0.5 + 0.5 * sin(crease);
	float veins = exp(-18.0 * abs(scales.g + 0.22 * grit.r - 0.41));
	vec3 hide = vec3(0.035, 0.092, 0.105) * (0.24 + scales.b + grit.g * 0.7) * (0.22 + ridges);
	hide += vec3(0.29, 0.44, 0.48) * pow(ridges, 7.0) * grit.b * scales.r;
	hide *= (0.35 + smoothstep(-8.0, 21.0, p.y)) * (1.0 - veins * 0.41);
	hide *= 0.22 + 0.78 * smoothstep(0.0, 2.2, lid);
	hide += vec3(0.03, 0.08, 0.09) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float socket = 1.0 - smoothstep(17.0, 36.0, length(p));
	hide += vec3(1.0, 0.26, 0.08) * flare * socket * (0.48 * veins + exp(-abs(lid - 0.53) * 1.8));
	float exposed = 0.0;
	if (lid < 0.0 && skin.z > 0.0) {
		vec3 lens = iris(p, grit) * (0.25 + 0.75 * smoothstep(0.0, 3.4, -lid));
		exposed = smoothstep(0.0, 0.36, -lid);
		hide = mix(hide, lens, exposed);
	}
	ALBEDO = hide * (0.84 - 0.73 * exposed);
	EMISSION = hide * (0.44 + 0.52 * exposed);
	ROUGHNESS = 0.24 + 0.23 * grit.r;
	SPECULAR = (0.19 + 0.29 * scales.r) * (1.0 - exposed);
}
