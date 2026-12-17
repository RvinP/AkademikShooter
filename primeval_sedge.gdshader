shader_type spatial;
render_mode cull_disabled;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
varying float pale;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(world.z * 1.21 - TIME * 1.84 + sin(world.x * 0.94));
	VERTEX.x += UV.y * UV.y * (0.049 * gust + 0.013 * sin(TIME * 4.1 + world.z * 4.7));
	pale = textureLod(patina, world.xz * 0.018, 2.0).r;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	float glaze = smoothstep(0.48, 0.78, pale * 0.71 + UV.x * 0.42);
	vec3 straw = mix(vec3(0.33, 0.278, 0.206), vec3(0.8, 0.758, 0.677), glaze);
	ALBEDO = straw * (0.28 + UV.y * 1.21);
	ROUGHNESS = 0.94;
}
