shader_type spatial;
render_mode unshaded;

uniform float age;
varying vec3 rock;
varying float flame;

mat2 turn(float a) {
	return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
}

void vertex() {
	float t = age - INSTANCE_CUSTOM.r;
	float piece = INSTANCE_CUSTOM.g;
	float id = float(INSTANCE_ID);
	vec3 seed = fract(id * vec3(0.618034, 0.414214, 0.754878) + 0.3);
	float a = piece * 2.399963;
	vec3 side = vec3(cos(a), 0.0, sin(a));
	vec3 up = vec3(0.0, 1.0, 0.0);
	rock = VERTEX * 2.0;
	vec3 v = rock * (0.95 + 0.13 * sin(dot(rock, vec3(7.0, -11.0, 6.0)) + id));
	vec3 p;
	if (t < 0.0) {
		vec3 axis = normalize(vec3(-0.75 * cos(PI * INSTANCE_CUSTOM.b), 0.82, -1.0));
		p = up * 0.82 - axis * (t * 17.0);
		if (piece == 0.0) {
			v.xy = turn(age * 3.1) * v.xy;
			v.yz = turn(age * 4.6) * v.yz;
			v *= 1.39;
			flame = -1.0;
		} else {
			vec3 right = normalize(cross(axis, up));
			vec3 high = cross(right, axis);
			float wake = fract(seed.x + age * (0.95 + seed.y));
			float width = (0.34 + 0.57 * seed.y) * (1.0 - wake);
			p += axis * (0.43 + 6.9 * wake) + (right * side.x + high * side.z) * (1.11 + 0.4 * seed.z);
			v = (right * v.x + high * v.z) * width + axis * v.y * (0.35 + 2.53 * width);
			flame = max(0.0, 0.89 - 0.77 * wake - rock.y * 0.26);
		}
	} else {
		float life = 0.39 + 0.36 * seed.y;
		p = side * (0.69 + (5.8 + 4.8 * seed.x) * t) + up * (0.36 + 21.0 * t * (life - t));
		v.yz = turn(t * 12.0 + a) * v.yz;
		v *= (0.18 + 0.38 * seed.z) * (1.0 - smoothstep(life * 0.61, life, t));
		flame = seed.z > 0.46 ? -1.0 : 1.0 - t;
	}
	VERTEX = p + v * smoothstep(0.53, 2.85, length((MODELVIEW_MATRIX * vec4(p, 1.0)).xyz));
}

void fragment() {
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float edge = 1.0 - abs(dot(VIEW, face));
	float heat = flame;
	if (flame < 0.0) {
		vec3 faults = sin(rock * 8.0 + 1.32 * sin(rock.yzx * 6.0 + rock.zxy * 2.0));
		float seam = abs(dot(faults, vec3(0.71, 0.53, 0.42)) + 0.14 * sin(rock.z * 32.0));
		heat = 1.18 * exp(-seam * 6.2) + edge * edge * 0.95;
	}
	float light = abs(dot(face, vec3(-0.34, 0.81, 0.47)));
	vec3 coal = vec3(0.043, 0.024, 0.036) + vec3(0.17, 0.068, 0.026) * light;
	vec3 lava = mix(vec3(1.26, 0.062, 0.002), vec3(1.93, 1.12, 0.46), smoothstep(0.27, 0.94, heat));
	ALBEDO = mix(coal, lava, smoothstep(0.05, 0.39, heat));
}
