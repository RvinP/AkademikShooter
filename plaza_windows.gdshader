shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform float age;
uniform float city_scale;
varying vec2 panes;
varying float seed;
varying float depth;
varying float side;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 p = (VERTEX + 0.5) * size / city_scale;
	panes = vec2(abs(NORMAL.x) > 0.5 ? p.z : p.x, p.y) / vec2(1.62, 2.6);
	seed = fract(float(INSTANCE_ID) * 0.61803 + 0.34);
	depth = smoothstep(42.0, 81.0, length(MODEL_MATRIX[3].xz) / city_scale);
	side = NORMAL.z;
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.103, 0.107, 0.093));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 uv = panes + seed * 12.1;
	vec2 room = floor(panes) + seed * 119.0;
	vec2 local = fract(panes) - 0.5;
	float id = hash(room);
	float soot = texture(clouds, uv * vec2(0.16, 0.039)).r;
	float charred = texture(clouds, uv * 0.051).r;
	float chips = texture(clouds, uv * 0.73).r;
	float loss = smoothstep(0.45, 0.67, charred + 0.21 * (chips - 0.5));
	vec2 edge = abs(local) - vec2(0.31 + 0.1 * step(0.55, seed), 0.32) - loss * (chips - 0.27) * 0.61;
	float aperture = 1.0 - smoothstep(-0.02, 0.02, max(edge.x, edge.y));
	float fire = texture(clouds, uv * vec2(0.41, 0.17) - vec2(0.0, age * 0.27)).r;
	float heat = smoothstep(0.53, 0.77, charred * 0.67 + id * 0.33 + 0.08 * (fire - 0.5));
	float glow = clamp(0.67 * fire + 0.56 * heat - local.y * 0.53, 0.0, 1.0);
	vec3 flame = mix(vec3(0.82, 0.086, 0.011), vec3(1.7, 0.81, 0.19), glow * glow);
	vec3 glass = vec3(0.022, 0.026, 0.034) + vec3(0.12, 0.12, 0.13) * step(id, 0.12);
	glass += flame * heat * (0.32 + glow);
	float bar = step(abs(local.x), 0.025) * step(0.28, id);
	glass *= 1.0 - 0.88 * bar;
	vec3 wall = mix(vec3(0.08, 0.071, 0.068), vec3(0.31, 0.285, 0.26), soot);
	wall *= (0.64 + 0.58 * chips) * (0.79 + side * 0.21) * (1.0 - loss * 0.8);
	wall += vec3(0.32, 0.077, 0.012) * heat * (0.5 + fire);
	wall *= 1.0 - 0.5 * step(0.45, abs(local.y));
	vec3 block = mix(wall, glass, aperture);
	ALBEDO = mix(block, vec3(0.23, 0.176, 0.156), depth * 0.52);
}
