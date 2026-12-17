shader_type sky;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap;

void sky() {
	vec3 moon = normalize(vec3(0.218, 0.398, -1.0));
	float r = distance(EYEDIR, moon);
	vec2 p = EYEDIR.xz / (0.25 + max(EYEDIR.y, 0.0));
	float cloud = texture(patina, p * vec2(0.32, 0.62)).r * 0.63
		+ texture(patina, p * 1.84).r * 0.27 + texture(patina, p * 5.3).r * 0.1;
	float horizon = exp(-3.3 * abs(EYEDIR.y));
	vec3 sky = mix(vec3(0.043, 0.035, 0.092), vec3(0.86, 0.19, 0.102), horizon);
	sky += vec3(1.05, 0.23, 0.055) * exp(-3.65 * r);
	sky = mix(sky, vec3(0.063, 0.043, 0.095), smoothstep(0.41, 0.64, cloud) * 0.92);
	float maria = texture(patina, EYEDIR.xy * 5.1).r;
	float disc = 1.0 - smoothstep(0.129, 0.131, r);
	sky += disc * vec3(1.0, 0.58, 0.27) * (1.21 - maria * 0.59) * (1.0 - smoothstep(0.48, 0.68, cloud));
	COLOR = sky;
}
