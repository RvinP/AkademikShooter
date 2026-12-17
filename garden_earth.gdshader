shader_type spatial;
render_mode cull_disabled;

varying vec3 world;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float grain(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(cell), hash(cell + vec2(1,0)), f.x),
		mix(hash(cell + vec2(0,1)), hash(cell + vec2(1)), f.x), f.y);
}

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec2 p = world.xz + world.y * vec2(0.57, 1.18);
	float stain = grain(p * 0.68);
	float flecks = grain(p * 6.7);
	float grit = grain(p * 43.0);
	vec3 color = COLOR.rgb;
	float dusk = smoothstep(15.6, 22.0, world.z) * (1.0 - smoothstep(5.0, 8.0, abs(world.x)));
	if (UV.x > 0.5) {
		float edge = abs(world.x + 0.42 * sin(world.z * 0.53)) + stain * 0.7 + flecks * 0.37;
		float trail = 1.0 - smoothstep(1.27, 2.44, edge);
		color = mix(vec3(0.18, 0.34, 0.13), vec3(0.61, 0.68, 0.23), stain);
		color = mix(color, vec3(0.78, 0.61, 0.37), trail * smoothstep(2.2, 7.0, world.z));
		color = mix(color, vec3(0.42, 0.36, 0.34), smoothstep(15.0, 19.8, world.z + stain));
	} else {
		float seam = fract(world.y * 1.48 + 1.4 * stain + flecks * 0.29);
		color *= 0.78 + 0.22 * smoothstep(0.0, 0.23, seam);
	}
	color *= mix(vec3(1), vec3(0.23, 0.24, 0.35), dusk);
	ALBEDO = color * (0.61 + 0.41 * stain + 0.22 * flecks + 0.19 * grit);
	ROUGHNESS = 0.91;
}
