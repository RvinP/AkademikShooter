shader_type spatial;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 soil = texture(patina, world * 0.19).rgb;
	vec3 grit = texture(patina, world * 0.85).rgb;
	float damp = texture(patina, world * 0.052).r;
	float bend = 1.45 * sin(world.y * 0.19);
	float edge = abs(world.x - bend);
	float track = 1.0 - smoothstep(0.055, 0.2, abs(edge - 0.86) + 0.065 * (soil.r - 0.5));
	float road = 1.0 - smoothstep(2.35, 3.9, edge + 2.8 * (soil.r - 0.5));
	vec2 uv = world + 0.115 * (soil.rg - vec2(0.5, 0.33)) + 0.044 * grit.rg;
	uv *= vec2(2.35, 3.7);
	uv.x += floor(uv.y) * 0.473;
	vec2 p = abs(fract(uv) - 0.5);
	float lip = max(p.x, p.y) + 0.34 * max(0.0, p.x + p.y - 0.65);
	float stone = 1.0 - smoothstep(0.35, 0.51, lip);
	float id = textureLod(patina, floor(uv) * 0.073, 0.0).r;
	float wet = smoothstep(0.5, 0.65, damp - 0.17 * soil.r + track * 0.13);
	vec3 clay = mix(vec3(0.145, 0.132, 0.108), vec3(0.368, 0.267, 0.213), soil.r);
	vec3 cobble = vec3(0.42, 0.39, 0.365) * (0.53 + 0.75 * id);
	vec3 base = mix(clay, cobble, road * stone);
	base *= 0.61 + 0.49 * grit.g + 0.44 * soil.r - 0.28 * wet - 0.12 * track;
	ALBEDO = base * (1.0 - 0.4 * (1.0 - stone) * road);
	ROUGHNESS = mix(0.85, 0.22, wet) - 0.085 * road;
	float height = (stone - dot(p, p) * 0.5) * road * 0.018 + soil.r * 0.03 + grit.g * 0.012 - 0.012 * track;
	vec2 slope = vec2(dFdx(height), dFdy(height)) / max(vec2(length(dFdx(world)), length(dFdy(world))), vec2(0.003));
	NORMAL = normalize(NORMAL - slope.x * normalize(dFdx(VERTEX)) - slope.y * normalize(dFdy(VERTEX)));
}
