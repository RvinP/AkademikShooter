shader_type sky;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform vec3 sun;
uniform float night;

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
	vec3 air = mix(vec3(0.44, 0.51, 0.53), vec3(0.16, 0.219, 0.27), high);
	vec3 steel = mix(vec3(0.213, 0.271, 0.31), vec3(0.061, 0.085, 0.118), high);
	vec3 bank = mix(air, steel, cloud * smoothstep(0.01, 0.36, EYEDIR.y));
	vec3 halo = vec3(1.0, 0.82, 0.67) * (0.135 * glow + 0.084 * exp(-radius * 16.0));
	float disc = 1.0 - smoothstep(0.016, 0.021, radius);
	COLOR = (bank + halo * (1.0 - 0.66 * cloud) + vec3(0.72, 0.62, 0.51) * disc) * mix(vec3(1.0), vec3(0.09, 0.13, 0.41),night);
}
