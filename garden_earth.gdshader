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
	float blood;
	float dusk = smoothstep(15.6, 22.0, world.z) * (1.0 - smoothstep(5.0, 8.0, abs(world.x)));
	if (UV.x > 0.5) {
		float edge = abs(world.x + 0.42 * sin(world.z * 0.53)) + stain * 0.7 + flecks * 0.37;
		float trail = 1.0 - smoothstep(1.27, 2.44, edge);
		color = mix(vec3(0.076, 0.18, 0.15), vec3(0.26, 0.47, 0.22), stain);
		color = mix(color, vec3(0.64, 0.42, 0.32), trail * smoothstep(2.2, 7.0, world.z));
		color = mix(color, vec3(0.42, 0.36, 0.41), smoothstep(15.0, 19.8, world.z + stain));
		blood = smoothstep(0.65, 0.72, stain + 0.25 * flecks - 0.26 * edge) * smoothstep(3.0, 6.0, world.z);
	} else {
		float seam = fract(world.y * 1.48 + 1.4 * stain + flecks * 0.29);
		color *= 0.78 + 0.22 * smoothstep(0.0, 0.23, seam);
		blood = smoothstep(0.76, 0.82, grain(world.xz * 1.41 + 0.11 * stain) + flecks * 0.14 - 0.023 * max(0.0, 50.0 - world.y) * float(world.z < 0.0));
	}
	color = mix(color, vec3(0.66, 0.019, 0.043), blood);
	color *= mix(vec3(1), vec3(0.43, 0.38, 0.53), dusk);
	ALBEDO = color * (0.61 + 0.41 * stain + 0.22 * flecks + 0.19 * grit);
	EMISSION = color * (0.41 * blood + 0.06);
	ROUGHNESS = mix(0.91, 0.19, blood);
}
