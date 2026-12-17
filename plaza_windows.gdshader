shader_type spatial;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform float age;
uniform float city_scale = 1.0;
varying vec2 panes;
varying vec2 repeat_count;
varying float seed;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)) / city_scale;
	vec3 p = VERTEX * size;
	seed = fract(0.61 * size.x + 0.37 * size.z);
	if (UV.x < 0.5) {
		bool side = abs(NORMAL.x) > 0.5;
		repeat_count = round(vec2(side ? size.z : size.x, size.y) / vec2(4.5, 5.3));
		panes = vec2((side ? VERTEX.z : VERTEX.x) + 0.5, VERTEX.y) * repeat_count;
	} else {
		repeat_count = vec2(1.0);
		panes = vec2(abs(NORMAL.x) > abs(NORMAL.z) ? p.z : p.x, p.y);
	}
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.103, 0.107, 0.093));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float band(float x, float half_width, float aa) {
	return 1.0 - smoothstep(half_width - aa, half_width + aa, abs(x));
}

void fragment() {
	vec2 uv = panes + seed * 12.1;
	float grain = texture(clouds, uv * 0.49).r;
	float patina = texture(clouds, uv * vec2(0.087, 0.031)).r;
	float aa = max(0.001, 0.44 * length(fwidth(panes)));
	vec3 stone = vec3(0.91, 0.825, 0.69);
	vec3 paint = COLOR.rgb;
	if (UV.x > 1.5) {
		vec2 tile = panes * vec2(3.0, 5.5);
		float barrel = cos(tile.x * TAU) * 0.115 - 0.28 * band(fract(tile.y) - 0.5, 0.085, 0.055);
		paint = mix(vec3(0.47, 0.215, 0.13), vec3(0.8, 0.41, 0.254), seed);
		paint *= 1.0 + barrel * (1.0 - smoothstep(0.018, 0.13, aa));
	} else if (UV.x > 0.5) {
		paint = mix(paint, stone, 0.68);
	} else {
		vec2 room = floor(panes);
		vec2 p = fract(panes) - 0.5;
		float id = hash(room + seed * 131.0);
		float detail = 1.0 - smoothstep(0.11, 0.42, aa);
		float corner = min(panes.x, repeat_count.x - panes.x);
		float masonry = band(corner, 0.16 + 0.075 * step(0.5, fract(panes.y * 2.0)), aa);
		float course = band(p.y + 0.415, 0.034, aa);
		paint = mix(paint, stone, (0.48 * masonry + 0.47 * course) * detail);
		paint *= 0.68 + 0.32 * smoothstep(0.15, 2.2, panes.y);
		paint *= 0.67 + 0.33 * smoothstep(0.04, 0.36, repeat_count.y - panes.y);
		float ground = 1.0 - step(1.0, panes.y);
		float width = 0.174 + 0.11 * ground;
		float top = 0.275 - 0.07 * step(repeat_count.y - 1.0, panes.y);
		float opening = max(abs(p.x) - width, max(p.y - top, -p.y - 0.28 - 0.27 * ground));
		float arch = length(vec2(p.x, max(0.0, p.y - 0.04))) - width;
		opening = mix(opening, arch, ground);
		float jamb = band(opening - 0.024, 0.044, aa);
		float lintel = band(p.y - top - 0.06, 0.036, aa) * band(p.x, 0.283, aa);
		float sill = band(p.y + 0.31, 0.029, aa) * band(p.x, 0.256, aa);
		float shutters = band(abs(p.x) - 0.296, 0.073, aa) * band(p.y, 0.258, aa) * step(0.32, seed);
		paint = mix(paint, vec3(0.135, 0.167, 0.135), shutters * detail * (1.0 - ground));
		paint = mix(paint, stone, max(jamb, max(lintel, sill) * (1.0 - ground)) * detail);
		float pane = 1.0 - smoothstep(-aa, aa, opening);
		float divider = max(band(p.x, 0.014, aa), band(p.y - 0.075, 0.014, aa)) * detail;
		vec3 glass = mix(vec3(0.064, 0.06, 0.058), vec3(0.19, 0.206, 0.208), id);
		paint = mix(paint, glass + divider * 0.11, pane);
		float blaze = smoothstep(0.6, 0.81, patina + id * 0.24);
		float light = max(step(0.94, id), blaze) * (0.82 + 0.16 * sin(age * 4.3 + id * 230.0));
		EMISSION = vec3(1.35, 0.49, 0.123) * light * (pane * (1.0 - divider) + 0.27 * exp(-abs(opening) * 9.0));
	}
	float streak = texture(clouds, uv * vec2(0.21, 0.013)).r;
	float soot = smoothstep(0.49, 0.77, patina * 0.64 + streak * 0.36 + (grain - 0.5) * 0.17);
	ALBEDO = paint * (0.43 + 0.46 * streak + 0.32 * grain) * (1.0 - soot * 0.78);
	ROUGHNESS = 0.91;
}
