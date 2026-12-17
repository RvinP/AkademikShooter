shader_type sky;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform vec3 sun;

void sky() {
	vec2 uv = EYEDIR.xz / (0.18 + max(0.0, EYEDIR.y));
	uv *= vec2(0.12, 0.19);
	vec2 curl = texture(patina, uv * 0.68).rb - vec2(0.49, 0.45);
	uv += curl * 0.045;
	float veil = texture(patina, uv).r * 0.6 + texture(patina, uv * 2.71).r * 0.26
		+ texture(patina, uv * 6.93).r * 0.11 + texture(patina, uv * 15.0).r * 0.03;
	float radius = length(EYEDIR - sun);
	float glow = exp(-radius * 3.9);
	float cloud = smoothstep(0.34, 0.66, veil - glow * 0.115);
	float high = smoothstep(0.0, 0.86, EYEDIR.y);
	vec3 air = mix(vec3(0.87, 0.885, 0.88), vec3(0.28, 0.34, 0.4), high);
	vec3 steel = mix(vec3(0.51, 0.55, 0.58), vec3(0.14, 0.17, 0.2), high);
	vec3 bank = mix(air, steel, cloud * smoothstep(0.01, 0.36, EYEDIR.y));
	vec3 halo = vec3(1.0, 0.91, 0.77) * (0.19 * glow + 0.11 * exp(-radius * 16.0));
	float disc = 1.0 - smoothstep(0.016, 0.021, radius);
	COLOR = bank + halo * (1.0 - 0.66 * cloud) + vec3(0.72, 0.62, 0.51) * disc;
}
