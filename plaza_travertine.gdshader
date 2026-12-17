shader_type spatial;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying float finish;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	finish = INSTANCE_CUSTOM.x;
}

void fragment() {
	vec3 face = abs(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec2 uv = face.y > max(face.x, face.z) ? world.xz : (face.z > face.x ? world.xy : world.zy);
	float aa = max(0.001, 0.41 * length(fwidth(uv)));
	float rain = texture(clouds, uv * vec2(0.078, 0.0061)).r;
	float wash = texture(clouds, uv * 0.014 + 0.09 * rain).r;
	float pore = texture(clouds, uv * vec2(0.57, 1.4)).r;
	float soot = smoothstep(0.42, 0.75, rain * 0.45 + wash * 0.55 + (pore - 0.5) * 0.23);
	float base = smoothstep(-1.0, 9.0, world.y + wash * 3.0);
	vec3 pigment = COLOR.rgb;
	float roughness = 0.77;
	if (finish < 1.5) {
		vec2 courses = uv / vec2(1.63, 0.68);
		courses.x += 0.5 * floor(courses.y);
		vec2 joint = abs(fract(courses + 0.5) - 0.5) * vec2(1.63, 0.68);
		float edge = min(joint.x, joint.y) + (pore - 0.5) * 0.047;
		float grout = (1.0 - smoothstep(0.007 - aa, 0.02 + aa, edge)) * (1.0 - smoothstep(0.044, 0.24, aa));
		float block = textureLod(clouds, floor(courses) * vec2(0.39, 0.23), 0.0).r;
		float strata = texture(clouds, uv * vec2(0.051, 0.45) + 0.32 * wash).r;
		pigment *= (0.67 + 0.26 * block + 0.32 * strata) * (1.0 - 0.67 * grout);
		pigment *= mix(vec3(1.0), vec3(0.36, 0.32, 0.31), soot);
		roughness -= 0.29 * soot;
	} else if (finish < 2.5) {
		float oxide = smoothstep(0.48, 0.7, 0.65 * wash + 0.35 * rain);
		pigment = mix(pigment, pigment * vec3(0.34, 0.76, 0.82), oxide);
		METALLIC = 0.58 - 0.38 * oxide;
		roughness = 0.34 + 0.36 * oxide;
	} else if (finish < 3.5) {
		float reflection = 1.0 - abs(dot(VIEW, NORMAL));
		EMISSION = vec3(0.32, 0.23, 0.16) * reflection * (0.52 + wash);
		pigment *= 0.16;
		roughness = 0.13;
	} else {
		EMISSION = pigment * 2.1;
		pigment = vec3(0.0);
	}
	float grime = (0.39 + 0.61 * base) * (0.72 + 0.31 * pore + 0.18 * wash);
	ALBEDO = pigment * grime;
	ROUGHNESS = roughness;
}
