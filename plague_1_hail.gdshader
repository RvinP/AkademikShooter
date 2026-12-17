shader_type spatial;

uniform float age;
varying vec3 inclusion;
varying float clot;

void vertex() {
	float t = age - INSTANCE_CUSTOM.r;
	float id = float(INSTANCE_ID);
	vec3 seed = fract(vec3(0.754878, 0.56984, 0.414214) * id + 0.35);
	float a = id * 2.399963;
	vec3 side = vec3(cos(a), 0.0, sin(a));
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 axis;
	vec3 p;
	float width;
	float height;
	if (t < 0.0) {
		bool tooth = INSTANCE_CUSTOM.g == 0.0;
		axis = normalize(vec3(0.56 * sin(INSTANCE_CUSTOM.b * 4.1), 1.0, -0.91));
		width = tooth ? 0.39 : 0.04 + seed.z * 0.11;
		height = tooth ? 0.65 : width * (1.2 + seed.x * 2.6);
		p = axis * (-t * 15.0 + height);
		if (!tooth) {
			p += side * (0.32 + seed.y * 0.78) + axis * seed.z * 2.6;
		}
	} else {
		float life = 0.28 + 0.34 * seed.y;
		vec3 speed = side * (1.7 + 2.9 * seed.x);
		p = speed * t + up * (15.0 * t * (life - t));
		axis = normalize(speed + up * (15.0 * (life - t * 2.0)));
		width = (0.032 + 0.093 * seed.z) * (1.0 - smoothstep(life * 0.56, life, t));
		height = width * (1.0 + 2.2 * seed.y);
	}
	vec3 across = normalize(cross(up, axis));
	vec3 v = VERTEX * 2.0;
	inclusion = v + 3.0 * seed;
	clot = 0.51 + 0.22 * sin(dot(inclusion, vec3(3.2, 4.7, -2.6))) + 0.16 * cos(dot(inclusion, vec3(7.5, 1.4, 5.2)));
	v.xz *= vec2(0.86 + seed.y * 0.24, 0.69 + seed.z * 0.29) * (0.82 + 0.39 * clot);
	v.xz += v.y * (seed.xy - 0.5) * 0.62;
	float twist = (4.0 + seed.x * 6.0) * age + a;
	v.xz = mat2(vec2(cos(twist), sin(twist)), vec2(-sin(twist), cos(twist))) * v.xz;
	vec3 flank = across * v.x + cross(across, axis) * v.z;
	NORMAL = normalize(flank + axis * (v.y * width / max(height, 0.001)));
	vec3 body = axis * height * v.y + flank * width;
	VERTEX = p + body * smoothstep(0.18, 0.89, length((MODELVIEW_MATRIX * vec4(p, 1.0)).xyz));
}

void fragment() {
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	face *= sign(dot(face, VIEW));
	NORMAL = normalize(mix(NORMAL, face, 0.58));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.8);
	float seam = dot(inclusion, vec3(1.7, 4.3, -2.4)) + 5.7 * clot;
	float frost = 1.0 - smoothstep(0.0, 0.09 + fwidth(seam), abs(sin(seam)));
	float pulp = smoothstep(0.26, 0.73, clot + 0.13 * sin(2.3 * seam));
	vec3 blood = mix(vec3(0.62, 0.046, 0.036), vec3(0.147, 0.006, 0.014), pulp);
	vec3 reflected = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
	float sky = smoothstep(0.18, 0.81, reflected.y);
	ALBEDO = blood + vec3(0.14, 0.073, 0.061) * frost;
	ROUGHNESS = 0.14 + 0.12 * pulp + 0.16 * frost;
	SPECULAR = 0.84;
	EMISSION = blood * (0.26 + 0.31 * rim) + vec3(0.86, 0.78, 0.72) * sky * (0.063 + 0.68 * rim);
	ALPHA = clamp(0.57 + 0.33 * pulp + 0.24 * rim + 0.06 * frost, 0.0, 0.98);
}
