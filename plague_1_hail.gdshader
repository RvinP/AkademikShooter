shader_type spatial;
render_mode unshaded;

uniform float age;
varying float fire;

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
		width = tooth ? 0.29 : 0.025 + seed.z * 0.077;
		height = tooth ? 0.65 : 0.15 + seed.x * 0.76;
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
	v.xz *= 1.0 + v.y * 0.57;
	float twist = 7.0 * age + a;
	v.xz = mat2(vec2(cos(twist), sin(twist)), vec2(-sin(twist), cos(twist))) * v.xz;
	fire = 0.58 - 0.36 * v.y + 0.18 * seed.x;
	vec3 body = axis * height * v.y + (across * v.x + cross(across, axis) * v.z) * width;
	VERTEX = p + body * smoothstep(0.18, 0.89, length((MODELVIEW_MATRIX * vec4(p, 1.0)).xyz));
}

void fragment() {
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float mirror = abs(dot(face, vec3(-0.45, 0.69, 0.56)));
	float ice = pow(1.0 - abs(dot(VIEW, face)), 2.0);
	vec3 blood = mix(vec3(0.31, 0.002, 0.017), vec3(1.8, 0.032, 0.075), fire * (0.5 + mirror));
	ALBEDO = blood + vec3(1.0, 0.36, 0.23) * ice + vec3(1.4, 1.22, 0.94) * pow(mirror, 19.0);
}
