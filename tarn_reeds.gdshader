shader_type spatial;
render_mode cull_disabled, world_vertex_coords;

varying float pale;

void vertex() {
	float breeze = sin(VERTEX.z * 0.58 + TIME * 1.1 + sin(VERTEX.x * 0.73));
	VERTEX.xz += vec2(0.047, 0.018) * breeze * VERTEX.y * VERTEX.y;
	pale = 0.7 + 0.3 * sin(VERTEX.x * 7.3 + VERTEX.z * 4.1);
}

void fragment() {
	vec3 blade = mix(vec3(0.064, 0.086, 0.049), vec3(0.465, 0.427, 0.222), smoothstep(0.07, 0.94, UV.x));
	ALBEDO = mix(blade, vec3(0.192, 0.094, 0.043), UV.y) * pale;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.85;
}
