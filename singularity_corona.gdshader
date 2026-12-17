shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;

uniform float progress;
uniform float rim;
varying vec2 point;

void vertex() {
	point = VERTEX.xy;
}

void fragment() {
	float r = length(point);
	float angle = atan(point.y, point.x + 0.00001);
	float gap = max(0.0, r - rim);
	float swirl = angle - progress * 9.0 + gap * 1.75;
	float flux = 0.46 + 0.23 * sin(7.0 * swirl) + 0.18 * sin(13.0 * swirl + progress * 21.0);
	float fire = flux + 0.12 * sin(31.0 * swirl + gap * 21.0);
	float glow = exp(-gap * (8.5 - 5.0 * fire));
	float filament = abs(gap - 0.09 - 0.07 * fire);
	float glare = exp(-gap * 26.0) + flux * exp(-filament * 42.0);
	vec3 flame = vec3(1.0, 0.13, 0.02) * glow + vec3(1.0, 0.89, 0.58) * glare;
	vec3 color = flame * smoothstep(0.0, 0.15, rim);
	if (progress > 0.915) {
		float snap = smoothstep(0.915, 0.941, progress);
		float wave = smoothstep(0.937, 1.0, progress);
		float crack = abs(r - 0.17 - 3.75 * wave - 0.17 * fire);
		float ray = exp(-abs(point.y + 0.13 * point.x) * 21.0 - r * 0.74);
		float burst = exp(-r * (1.5 + 2.0 * fire)) + ray;
		float shock = exp(-crack * 29.0) + 0.42 * exp(-crack * 6.0);
		color += snap * (1.0 - wave) * (vec3(3.0, 2.1, 1.5) * burst + vec3(1.6, 0.42, 0.17) * shock);
	}
	ALBEDO = color;
	ALPHA = 1.0;
}
