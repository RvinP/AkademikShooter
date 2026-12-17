shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform float spin;
varying vec3 pigment;

void vertex() {
	float id = float(INSTANCE_ID);
	float seed = fract(id * 0.618034);
	float grain = fract(id * 0.27639 + 0.37);
	bool strand = INSTANCE_ID < 28;
	float age = fract(spin * (1.65 + 1.7 * grain) + seed);
	float lag = strand ? 0.12 + 0.17 * seed : 0.009 + 0.016 * grain;
	float t = age - UV.x * lag;
	float r = 3.7 - 3.13 * t;
	float arc = id * 4.31 + t * (2.6 + 4.9 * t);
	vec2 direction = vec2(cos(arc), sin(arc));
	float lift = sin(id * 1.78 + arc * 0.7) * (1.0 - t) * 2.45;
	float width = strand ? 0.052 * (1.0 - UV.x) : (0.043 + 0.11 * seed) * (1.0 - abs(UV.x - 0.32));
	width *= smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.86, 1.0, age));
	vec3 edge = vec3(direction.x, sin(id * 2.14 + t * 9.0), direction.y);
	VERTEX = vec3(direction.x * r, lift, direction.y * r) + edge * width * (UV.y - 0.5);
	vec3 clot = mix(vec3(0.47, 0.01, 0.06), vec3(1.0, 0.085, 0.036), seed);
	vec3 shard = mix(vec3(0.082, 0.025, 0.035), vec3(1.0, 0.42, 0.11), step(0.62, grain));
	pigment = strand ? clot : shard;
}

void fragment() {
	float cut = 1.0 - smoothstep(0.0, 0.19, UV.y + 0.16 * UV.x);
	ALBEDO = mix(pigment, vec3(1.0, 0.79, 0.51), cut);
}
