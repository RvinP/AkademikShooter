uniform sampler2D fleece : repeat_enable, filter_linear_mipmap;

const vec3 STORM_LIGHT = vec3(-0.247, 0.518, -0.819);

vec3 horizon(vec3 ray) {
	float glow = smoothstep(-0.23, 0.89, dot(ray, STORM_LIGHT));
	return mix(vec3(0.32, 0.058, 0.153), vec3(0.91, 0.21, 0.19), glow);
}
