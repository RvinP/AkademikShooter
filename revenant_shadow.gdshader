shader_type spatial;
render_mode unshaded, depth_draw_never;

varying flat vec4 step_pose;

void vertex() {
	step_pose = INSTANCE_CUSTOM;
}

float sole(vec2 p, float swing, float lift, float side) {
	vec2 shoe = (p - vec2(0.115 * side, 0.045 - 0.285 * swing * side)) / vec2(0.142, 0.235);
	return (1.0 - smoothstep(0.12, 1.0, dot(shoe, shoe))) * (0.65 - 0.46 * max(0.0, side * lift));
}

void fragment() {
	vec2 p = UV - 0.5;
	vec2 stride = step_pose.xy * 2.0 - 1.0;
	float legs = round(step_pose.z * 3.0);
	float fall = step_pose.w;
	vec2 floor_pos = p * vec2(1.16, 1.24);
	float left = mod(legs, 2.0) * sole(floor_pos, stride.x, stride.y, 1.0);
	float right = floor(legs * 0.5) * sole(floor_pos, stride.x, stride.y, -1.0);
	vec2 spread = p * mix(vec2(2.05, 2.3), vec2(2.18, 1.96), fall);
	float body = max(0.0, 1.0 - dot(spread, spread));
	ALBEDO = vec3(0.012, 0.011, 0.015);
	ALPHA = min(0.90, body * body * (0.43 + 0.46 * fall) + max(left, right) * (1.0 - fall));
}
