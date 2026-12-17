shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform float age;
varying float seed;
varying float wind;

void vertex() {
	seed = fract(float(INSTANCE_ID) * 0.75487766 + 0.21);
	wind = dot(normalize(MODEL_MATRIX[0].xz), vec2(0.48, 0.17));
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	vec2 drift = vec2(x * 0.16, y * 0.44 - age * 0.062) + seed * 15.0;
	float curl = texture(clouds, drift).r - 0.5;
	float roll = texture(clouds, drift * 2.1 + curl * 0.24 - vec2(0.0, age * 0.037)).r;
	float soot = texture(clouds, drift * 4.7 + roll * 0.24).r;
	float plume = 0.62 * roll + 0.38 * soot;
	float column = abs(x - wind * y + curl * 0.42);
	float smoke = smoothstep(0.24, 0.52, plume + curl * 0.49 - column * 0.53 + y * 0.14);
	float rim = 1.0 - smoothstep(0.71, 0.99, abs(x));
	float veil = rim * smoothstep(0.0, 0.054, y) * (1.0 - smoothstep(0.56, 1.0, y));
	vec2 tongues = vec2(x * 0.41, y * 0.52 - age * (0.25 + 0.06 * seed)) + seed * 23.0;
	float pulse = texture(clouds, tongues + curl * 0.12).r;
	float tips = texture(clouds, tongues * 2.32 + vec2(pulse * 0.13, -age * 0.15)).r;
	float fuel = 0.27 + (pulse - 0.5) * 0.62 + (tips - 0.5) * 0.45 + curl * 0.27;
	float heat = fuel - y - abs(x - y * wind) * 0.31;
	float flame = smoothstep(-0.069, 0.014, heat);
	float halo = exp(-column * 2.9 - y * 4.5);
	vec3 ash = mix(vec3(0.038, 0.034, 0.039), vec3(0.21, 0.18, 0.155), plume);
	ash += vec3(1.38, 0.24, 0.018) * halo * (1.27 - smoke);
	vec3 light = mix(vec3(0.77, 0.072, 0.009), vec3(1.55, 0.44, 0.023), smoothstep(-0.035, 0.066, heat));
	light += vec3(0.55, 0.66, 0.42) * smoothstep(0.06, 0.24, heat);
	ALBEDO = mix(ash, light, flame);
	ALPHA = veil * min(1.0, smoke * 0.93 + 1.18 * halo + flame);
}
