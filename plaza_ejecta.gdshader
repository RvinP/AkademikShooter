shader_type spatial;
render_mode unshaded, depth_prepass_alpha;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform vec4 origins[20];
uniform float births[20];
uniform float age;
varying vec3 tint;
varying float smoke;

mat2 turn(float a) {
	return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
}

void vertex() {
	int slot = INSTANCE_ID / 96;
	int piece = INSTANCE_ID % 96;
	vec4 hit = origins[slot];
	float t = (age - births[slot]) * inversesqrt(max(0.001, hit.w));
	smoke = -1.0;
	tint = vec3(0.0);
	float last = piece < 16 ? 0.94 : (piece < 40 ? 0.83 : 0.62);
	if (hit.w == 0.0 || t >= last) {
		VERTEX = vec3(0.0);
	} else {
		float id = float(piece) + births[slot] * 1.37;
		vec3 seed = fract(vec3(0.754878, 0.56984, 0.414214) * id + vec3(0.17, 0.42, 0.73));
		float angle = id * 2.399963;
		vec3 outwards = vec3(cos(angle), 0.0, sin(angle));
		vec3 up = vec3(0.0, 1.0, 0.0);
		if (piece < 16) {
			float drift = 1.0 - exp(-t * 5.3);
			vec3 p = hit.xyz + hit.w * (outwards * (0.13 + drift * (0.45 + seed.x * 0.61)) + up * (0.03 + t * (0.14 + 0.48 * seed.y)));
			float diameter = hit.w * (0.24 + drift * (0.53 + 0.63 * seed.z));
			UV = VERTEX.xy;
			UV2 = vec2(seed.x, seed.y - t * 0.19);
			smoke = (1.0 - smoothstep(0.07, 0.94, t)) * smoothstep(0.45, 2.6, distance(p, CAMERA_POSITION_WORLD));
			tint = mix(vec3(0.29, 0.22, 0.19), vec3(1.0, 0.49, 0.15), exp(-t * 9.0));
			VERTEX = p + diameter * (INV_VIEW_MATRIX[0].xyz * UV.x + INV_VIEW_MATRIX[1].xyz * UV.y);
		} else {
			bool stone = piece < 40;
			float life = (stone ? 0.49 : 0.28) + 0.34 * seed.y;
			float speed = (stone ? 1.0 : 1.91) + 1.71 * seed.z;
			vec3 p = hit.xyz + hit.w * (outwards * (0.09 + 0.35 * seed.x + speed * t) + up * (0.01 + 8.6 * t * (life - t)));
			float size = hit.w * smoothstep(0.24, max(1.32, hit.w * 0.61), distance(p, CAMERA_POSITION_WORLD)) * (1.0 - smoothstep(life * 0.8, life, t));
			vec3 v = VERTEX;
			if (stone) {
				v.xz *= 0.72 + 0.53 * v.y + 0.32 * v.x;
				v.y += v.z * (seed.y - 0.5);
				v *= vec3(1.0, 0.23 + 0.37 * seed.z, 0.74) * (0.039 + 0.093 * seed.x);
				mat2 roll = turn(angle + t * (6.0 + 19.0 * seed.y));
				mat2 yaw = turn(1.7 * angle - t * 8.0);
				v.xy = roll * v.xy;
				v.xz = yaw * v.xz;
				vec3 n = NORMAL;
				n.xy = roll * n.xy;
				n.xz = yaw * n.xz;
				float light = max(0.0, dot(n, vec3(-0.49, 0.78, 0.39)));
				tint = vec3(0.048, 0.029, 0.021) + vec3(0.65, 0.43, 0.21) * light * (0.42 + seed.x);
				tint += vec3(1.55, 0.29, 0.016) * max(0.0, -NORMAL.y) * exp(-t * 3.5);
			} else {
				vec3 along = normalize(outwards * speed + up * (8.6 * (life - 2.0 * t)));
				vec3 side = cross(outwards, up);
				v = (side * v.x + cross(side, along) * v.z) * (0.003 + 0.004 * v.y) + along * v.y * (0.026 + 0.092 * seed.x);
				tint = mix(vec3(1.7, 0.18, 0.01), vec3(2.0, 1.16, 0.36), VERTEX.y + 0.5);
			}
			VERTEX = p + v * size;
		}
	}
}

void fragment() {
	ALBEDO = tint;
	ALPHA = 1.0;
	if (smoke >= 0.0) {
		float dust = texture(clouds, UV2 + UV * 0.28).r;
		float edge = length(UV) + (0.5 - dust) * 0.19;
		ALPHA = smoke * (1.0 - smoothstep(0.09, 0.47, edge)) * (0.12 + 0.79 * dust);
		ALBEDO *= 0.58 + dust;
	}
}
