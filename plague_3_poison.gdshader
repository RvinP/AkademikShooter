shader_type spatial;
render_mode unshaded;

uniform float age;
uniform float dry;
varying vec2 point;
varying float seed;

void vertex() {
	seed = INSTANCE_CUSTOM.b;
	point = VERTEX.xz;
	VERTEX.y = -0.047 - seed * 0.003;
	VERTEX.y -= 1.48 * smoothstep(dry, dry + 0.28, age);
	if (age < INSTANCE_CUSTOM.r) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec2 uv = point + seed * 7.0;
	vec2 swell = sin(uv.yx * 4.1 + age * 3.2) + sin(uv * 7.5 - age * 1.4);
	vec2 curl = sin(uv * 5.1 + 1.4 * swell + age * 1.6);
	float acid = dot(curl, vec2(0.36, 0.27)) + 0.48;
	float shore = length(point) + 0.15 * acid;
	if (shore > 2.59) {
		discard;
	}
	vec2 cells = uv * 3.4 + swell * 0.17;
	float phase = fract(dot(floor(cells), vec2(0.618, 0.414)) + age * 1.9);
	vec2 bubble = fract(cells) - 0.5;
	float skin = abs(length(bubble) - (0.05 + 0.34 * phase));
	float foam = (1.0 - smoothstep(0.013, 0.065, skin)) * (1.0 - phase);
	float rim = smoothstep(2.27, 2.57, shore);
	float sheen = pow(max(0.0, 1.0 - abs(acid - 0.62)), 16.0);
	vec3 bile = mix(vec3(0.026, 0.069, 0.012), vec3(0.61, 0.91, 0.047), smoothstep(-0.3, 0.99, acid));
	ALBEDO = bile + vec3(0.92, 1.08, 0.43) * (rim + foam + 0.59 * sheen);
}
