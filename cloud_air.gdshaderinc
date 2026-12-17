uniform sampler2D fleece : repeat_enable, filter_linear_mipmap;

const vec3 DAWN = vec3(-0.565, 0.305, -0.767);

vec3 horizon(vec3 ray) {
	float warmth = smoothstep(-0.26, 0.97, dot(ray, DAWN));
	return mix(vec3(0.76, 0.885, 0.965), vec3(1.0, 0.825, 0.67), warmth);
}
