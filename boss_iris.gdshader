shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float flare;
varying vec3 globe;

void vertex() {
	globe = VERTEX * 2.0;
}

void fragment() {
	vec2 p = globe.xy;
	float r = length(p);
	vec2 radial = p / max(0.01, r);
	float fiber = texture(grain, radial * 2.6 + p * 0.39).r;
	float speck = texture(grain, p * 2.8).r;
	float pupil = smoothstep(0.87, 1.08, length(p * vec2(5.1 + flare * 3.0, 1.72)) + fiber * 0.13);
	float rim = 1.0 - smoothstep(0.76, 1.02, r + (speck - 0.5) * 0.2);
	vec3 fire = mix(tint, vec3(1.0, 0.94, 0.76), flare + 0.33 * (1.0 - r));
	ALBEDO = vec3(0.04, 0.016, 0.012) + tint * 0.23 * pupil;
	EMISSION = fire * (0.25 + 2.3 * fiber * fiber + 0.6 * speck) * pupil * (0.34 + 0.9 * rim);
	ROUGHNESS = 0.19;
	SPECULAR = 0.87;
}
