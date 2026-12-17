shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.745 - UV.y) * vec2(2.6, 3.4);
	float t = TIME + MODEL_MATRIX[3].x;
	float pulse = sin(11.0 * t) + 0.48 * sin(24.0 * t);
	float y = max(p.y, 0.0);
	float curl = sin(14.0 * y - 10.0 * t) + sin(22.0 * y - 16.0 * t);
	float x = p.x - y * (0.11 + 0.072 * curl);
	float peak = y + 0.16 * sin(27.0 * x + 5.0 * t) - 0.065 * pulse;
	float radius = abs(x) * 3.8 + peak * peak;
	float fire = (1.0 - smoothstep(0.76, 0.91, radius)) * smoothstep(-0.09, 0.04, p.y);
	float halo = exp(-4.3 * length(p - vec2(0.0, 0.31))) * (0.89 + 0.084 * pulse);
	vec2 cell = vec2((p.x - y * 0.14) * 15.0, (y - t * 0.83) * 9.0);
	float spark = step(0.966, fract(sin(dot(floor(cell), vec2(88.5, 43.2))) * 938.2));
	spark *= (1.0 - smoothstep(0.05, 0.19, length(fract(cell) - 0.5))) * smoothstep(0.2, 0.8, y);
	spark *= (1.0 - smoothstep(1.0, 2.4, y)) * (1.0 - smoothstep(0.2, 0.61, abs(x)));
	vec3 flame = mix(vec3(1.0, 0.21, 0.018), vec3(1.0, 0.92, 0.48), 1.0 - smoothstep(0.15, 0.81, radius));
	ALBEDO = flame * fire + vec3(1.0, 0.32, 0.035) * (halo + spark);
	ALPHA = 1.0;
}
