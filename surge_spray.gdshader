shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D turbulence : repeat_enable, filter_linear_mipmap;
uniform vec3 motion;
varying vec2 sheet;

void vertex() {
	float x = VERTEX.x;
	float t = motion.x;
	float front = motion.y + 6.0*sin(0.067*x + 0.58*t) + 1.75*sin(0.24*x - 0.97*t);
	float crest = 44.5 + 4.8*sin(0.09*x + 1.3*t) + 2.6*sin(0.31*x - 0.95*t);
	sheet = VERTEX.xy;
	VERTEX.y = -2.5 + motion.z * (crest + sheet.y + 2.0);
	VERTEX.z = front + 1.5 + sheet.y * 0.17;
}

void fragment() {
	vec2 flow = sheet - motion.x * vec2(3.2, 7.0);
	float billow = texture(turbulence, flow * vec2(0.006, 0.008)).r;
	float spray = texture(turbulence, flow * 0.024 + 0.068*billow).r;
	float droplets = texture(turbulence, sheet * 0.18 - motion.x * 0.39).r;
	float mask = 1.0 - smoothstep(0.0, 12.9, abs(sheet.y));
	float density = mask * (0.93*billow + 0.72*spray + 0.32*droplets);
	ALBEDO = mix(vec3(0.27, 0.47, 0.49), vec3(0.86, 0.94, 0.93), spray);
	ALPHA = motion.z * smoothstep(0.24, 1.3, density) * smoothstep(1.5, 8.0, -VERTEX.z);
}
