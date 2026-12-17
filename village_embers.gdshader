shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.7 - UV.y);
	float t = TIME + MODEL_MATRIX[3].x;
	float bloom = exp(-12.0 * length(p)) * (0.62 + 0.06 * sin(t * 11.0));
	float h = max(0.0, p.y);
	float x = p.x - h * 0.23 + h * 0.06 * sin(18.0 * h - t * 2.5);
	vec2 cell = vec2(x * 70.0, (h - t * 0.17) * 31.0);
	float spark = fract(sin(dot(floor(cell), vec2(37.2, 7.81))) * 581.42);
	float mote = (1.0 - smoothstep(0.02, 0.15, length(fract(cell) - 0.5))) * step(0.97, spark);
	ALBEDO = vec3(1.0, 0.32, 0.055);
	ALPHA = bloom + mote * (1.0 - smoothstep(0.02, 0.19, abs(x))) * (1.0 - smoothstep(0.14, 0.67, h));
}
