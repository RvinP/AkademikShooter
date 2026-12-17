shader_type spatial;
render_mode skip_vertex_transform, unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;

uniform sampler2D flow : repeat_enable, filter_linear_mipmap;
varying float kind;
varying float phase;
varying float distance_fade;

void vertex() {
	kind = INSTANCE_CUSTOM.x;
	phase = INSTANCE_CUSTOM.y * 6.28318;
	vec3 p = MODEL_MATRIX[3].xyz;
	vec3 eye = CAMERA_POSITION_WORLD - p;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	if (kind > 1.5) {
		right = normalize(vec3(eye.z, 0.0, -eye.x) + vec3(0.001, 0.0, 0.0));
		up = vec3(0.0, 1.0, 0.0);
		p.xz += INSTANCE_CUSTOM.zw * VERTEX.y;
	} else if (kind < 0.5) {
		p += vec3(cos(phase + TIME * 0.53), sin(phase + TIME * 0.67) * 0.47, sin(phase - TIME * 0.51));
	}
	p += right * VERTEX.x * MODEL_MATRIX[0].x + up * VERTEX.y * MODEL_MATRIX[1].y;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	distance_fade = exp(-0.021 * length(eye));
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = dot(q, q);
	vec3 color;
	if (kind > 1.5) {
		float climb = 1.0 - UV.y;
		float x = q.x / (1.0 - climb * 0.64);
		float fog = texture(flow, vec2(x * 0.33 + TIME * 0.003, climb * 0.48)).r;
		float streaks = texture(flow, vec2(x * 0.71 + phase, TIME * 0.004)).r;
		float core = exp(-x * x * 17.0);
		float shaft = exp(-x * x * 5.2) * (0.25 + streaks * streaks * 2.3) + core;
		color = vec3(0.23, 0.83, 1.0) * shaft * fog * (0.11 + 0.47 * climb * climb);
	} else if (kind > 0.5) {
		float flicker = 0.87 + 0.083 * sin(phase + TIME * 14.0) + 0.06 * cos(TIME * 9.0);
		float smoke = texture(flow, vec2(q.x * 0.39 + phase, q.y * 0.31 + TIME * 0.21)).r;
		float heat = q.x + (smoke - 0.5) * 0.26 * (0.55 - q.y);
		float flame = length(vec2(heat * (10.0 - 17.0 * q.y), q.y * 3.9 + 0.29));
		float wick = (1.0 - smoothstep(0.39, 1.1, flame + 0.66 * smoke - 0.31)) * smoothstep(-0.38, -0.28, q.y);
		color = vec3(1.0, 0.31, 0.044) * (exp(-r * 6.3) * 0.33 + exp(-r * 39.0) * 0.53 + wick);
		color += vec3(1.0, 0.81, 0.36) * wick * wick;
		color *= flicker;
	} else {
		float glow = 0.57 + 0.41 * sin(phase + TIME * 2.3);
		color = mix(vec3(0.45, 1.0, 0.81), vec3(1.0, 0.78, 0.26), step(2.5, phase));
		color *= glow * (1.3 * exp(-r * 111.0) + 0.24 * exp(-r * 5.5));
	}
	ALBEDO = color;
	ALPHA = distance_fade;
}
