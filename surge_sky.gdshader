shader_type sky;

uniform sampler2D harbor : source_color, repeat_enable, filter_linear;
uniform vec3 sun;

void sky() {
	float bearing = atan(EYEDIR.x, -EYEDIR.z) - atan(sun.x, -sun.z);
	float altitude = asin(clamp(EYEDIR.y, -1.0, 1.0));
	float latitude = 0.616 + (asin(sun.y) - altitude) * 16.0 / (9.0 * PI);
	vec3 clouds = texture(harbor, vec2(0.5 + bearing / TAU, clamp(latitude, 0.001, 0.999))).rgb;
	float dawn = smoothstep(-0.45, 0.98, dot(EYEDIR, sun));
	float haze = exp(-abs(altitude) * 3.2);
	float corona = smoothstep(0.075, 0.091, distance(EYEDIR, sun));
	vec3 copper = mix(vec3(0.24, 0.31, 0.37), vec3(1.0, 0.42, 0.12), dawn);
	vec3 smoke = clouds * mix(vec3(0.85, 1.03, 1.08), vec3(1.45, 1.04, 0.77), dawn);
	COLOR = mix(clouds, smoke + copper * haze * (0.32 + clouds.r * 0.64), corona);
}
