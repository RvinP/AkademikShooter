shader_type spatial;
render_mode unshaded;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform float age;
varying vec3 skin;

void vertex() {
	skin = VERTEX;
}

void fragment() {
	vec2 uv = skin.xy + vec2(0.13, -0.22) * skin.z;
	float beat = pow(0.5 + 0.5 * sin(age * 5.2), 5.0);
	vec3 tissue = texture(patina, uv * 0.45 + beat * 0.03).rgb;
	float radius = length(uv);
	float angle = atan(uv.y, uv.x);
	float tendon = sin(14.0 * angle + 2.4 * tissue.g + 1.5 * sin(radius * 10.0 - age));
	float vessel = smoothstep(0.81, 0.99, tendon) * smoothstep(0.12, 0.7, radius);
	float blood = exp(-abs(tissue.g - 0.36) * 23.0);
	float center = pow(max(dot(VIEW, NORMAL), 0.0), 2.5);
	vec3 color = mix(vec3(0.87, 0.08, 0.015), vec3(1.0, 0.81, 0.28), center);
	color *= (1.3 + beat * 0.55 + tissue.b) * (1.0 - vessel * 0.52 - blood * 0.32);
	ALBEDO = color + vec3(1.0, 0.78, 0.51) * exp(-length((uv - vec2(-0.2, 0.28)) * vec2(9.0, 19.0)));
}
