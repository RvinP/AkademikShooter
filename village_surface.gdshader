shader_type spatial;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
varying float kind;
varying float elevation;

void vertex() {
	kind = INSTANCE_CUSTOM.x;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	elevation = world.y;
	vec3 n = abs(MODEL_NORMAL_MATRIX * NORMAL);
	vec3 p = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	if (kind == 2.0) {
		UV = (abs(NORMAL.z) > 0.5 ? p.xy : p.zy);
		if (length(MODEL_MATRIX[1].xyz) > length(MODEL_MATRIX[0].xyz)) {
			UV = UV.yx;
		}
	} else if (kind == 3.0) {
		UV = p.zx;
	} else {
		UV = n.y > max(n.x, n.z) ? world.xz : (n.x > n.z ? world.zy : world.xy);
	}
	if (kind == 5.0) {
		float t = TIME * 9.0 + world.x * 17.0 + world.z * 11.0;
		float tip = VERTEX.y + 0.5;
		VERTEX.x += tip * (0.32 + 0.29 * sin(t));
		VERTEX.y += tip * (0.19 * cos(t * 1.27));
	}
}

void fragment() {
	vec3 weather = texture(patina, UV * 0.16).rgb;
	vec3 pore = texture(patina, UV * 1.17).rgb;
	vec3 color = COLOR.rgb * (0.42 + weather.r * 0.76 + pore.g * 0.59);
	float roughness = 0.84;
	if (kind == 1.0 || kind == 3.0) {
		bool slate = kind == 3.0;
		vec2 grid = (UV + (weather.rg - 0.5) * 0.075) * (slate ? vec2(5.3, 3.9) : vec2(1.63, 3.15));
		grid.x += floor(grid.y) * 0.49;
		vec2 joint = abs(fract(grid) - 0.5);
		float seam = smoothstep(0.39, 0.5, max(joint.x, joint.y) + 0.075 * (pore.r - 0.5));
		float slab = textureLod(patina, floor(grid) * 0.078, 0.0).r;
		color *= (0.6 + slab * 0.72) * (1.0 - 0.62 * seam);
		roughness = slate ? 0.47 : 0.77;
	} else if (kind == 2.0) {
		float grain = texture(patina, UV * vec2(0.35, 1.37)).b;
		color *= 0.33 + grain * 1.38;
	} else if (kind >= 4.0) {
		EMISSION = COLOR.rgb * (1.15 + 0.17 * sin(TIME * 6.0 + UV.x) + 0.26 * pore.r);
		color = vec3(0.0);
	}
	ALBEDO = color * mix(0.43, 1.0, smoothstep(0.0, 1.3, elevation + weather.r - 0.41));
	NORMAL = normalize(NORMAL + vec3(pore.r - 0.5, pore.g - 0.33, 0.0) * 0.27);
	ROUGHNESS = roughness;
}
