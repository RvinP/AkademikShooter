shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform float age;
uniform float flood;
varying vec3 wall;

void vertex() {
	float x = VERTEX.x;
	float level = 0.5 - VERTEX.z;
	float swell = textureLod(clouds, vec2(x * 0.019, age * 0.18), 0.0).r;
	float wake = textureLod(clouds, vec2(x * 0.048, level * 1.94 + age * 0.19), 0.0).r;
	float lift = smoothstep(0.0, 0.13, flood);
	float height = 74.0 + swell * 30.0 + wake * 12.0 + sin(x * 0.34 + 3.2 * age) * 4.8;
	VERTEX.y = -4.0 + height * level * lift;
	VERTEX.z = 8.3 * smoothstep(0.59, 0.97, level) - sin(level * PI) * 4.7;
	VERTEX.z += (wake - 0.5) * 4.8 + (swell - 0.5) * 5.2 * level;
	wall = vec3(x, VERTEX.y, level);
}

void fragment() {
	float h = wall.z;
	vec2 uv = wall.xy;
	vec2 flow = vec2(uv.x * 0.017, uv.y * 0.009 - age * 0.154);
	float swell = texture(clouds, flow).r;
	float spray = texture(clouds, vec2(uv.x * 0.11, uv.y * 0.046 - age * 0.29) + swell * 0.28).r;
	float churn = texture(clouds, uv * 0.14 + vec2(swell, spray * 0.13 + age * 0.62)).r;
	float mist = texture(clouds, uv * 0.49 - age * 0.38 + churn * 0.24).r;
	float lace = 0.52 * spray + 0.27 * churn + 0.21 * mist;
	float lip = smoothstep(0.72, 0.99, h);
	float toe = 1.0 - smoothstep(0.0, 0.23, h);
	float spume = smoothstep(0.59, 0.77, lace + 0.45 * lip + 0.29 * toe);
	float curtain = smoothstep(0.31, 0.89, swell * 0.57 + spray * 0.42 + 0.21 * h);
	vec3 sea = mix(vec3(0.009, 0.042, 0.121), vec3(0.09, 0.68, 0.74), curtain);
	sea += vec3(0.14, 0.28, 0.33) * pow(churn, 3.0);
	sea += vec3(0.34, 0.61, 0.69) * pow(spray, 5.0);
	ALBEDO = mix(sea, vec3(0.61, 0.84, 0.92) + mist * 0.36, spume);
}
