shader_type spatial;
render_mode unshaded, fog_disabled;

uniform float age;
varying vec3 tissue;

void vertex() {
	tissue = VERTEX;
}

void fragment() {
	float beat = pow(0.5 + 0.5 * sin(age * 5.8), 3.0);
	float edge = max(0.0, dot(NORMAL, VIEW));
	float twist = tissue.x * 17.0 + sin(tissue.y * 8.0 + 1.2 * beat) + 1.5 * tissue.z;
	float fold = sin(twist + 0.41 * cos(tissue.y * 15.0 - age));
	float veins = 1.0 - smoothstep(0.02, 0.21, abs(fold + 0.4 * cos(tissue.y * 9.0)));
	vec3 ember = mix(vec3(0.68, 0.045, 0.013), vec3(1.55, 0.76, 0.21), edge);
	ember += vec3(0.32, 0.37, 0.55) * pow(edge, 4.0) * (0.64 + beat);
	ALBEDO = ember * (1.0 - veins * (0.85 - edge * 0.54)) + vec3(0.41, 0.13, 0.045) * beat;
}
