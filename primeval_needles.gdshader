shader_type spatial;
render_mode cull_disabled;

uniform sampler2D spray : filter_linear_mipmap, repeat_disable;
varying float exposure;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float crown = smoothstep(2.0, 10.0, VERTEX.y);
	float wind = sin(world.z * 0.58 + TIME * 1.1 + sin(world.x * 0.73));
	VERTEX.y += UV.x * UV.x * wind * (0.046 + crown * 0.2);
	VERTEX.y *= mix(1.0 - smoothstep(25.0, 37.0, distance(CAMERA_POSITION_WORLD, world)), 1.0, crown);
	exposure = COLOR.r * mix(1.47, 0.85, crown);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float needles = texture(spray, UV).r;
	if (needles < 0.33) { discard; }
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 green = mix(vec3(0.055, 0.075, 0.068), vec3(0.215, 0.249, 0.158), UV.x);
	ALBEDO = green * exposure * (0.66 + needles * 0.41);
	ROUGHNESS = 0.88;
}
