shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform float age;
varying float seed;
varying float wind;

void vertex() {
	seed = fract(dot(MODEL_MATRIX[3].xz, vec2(0.371, 0.613)));
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 up = vec3(0.0, 1.0, 0.0);
	wind = dot(side.xz, vec2(0.49, 0.21));
	VERTEX.xy *= vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0.0), vec4(up, 0.0), vec4(cross(side, up), 0.0), MODEL_MATRIX[3]);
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
	float fringe = texture(clouds, tongues * 5.3 + tips * 0.19 - vec2(0.0, age * 0.19)).r;
	float fuel = 0.186 + (pulse - 0.5) * 0.36 + (tips - 0.5) * 0.26 + curl * 0.17;
	float heat = fuel - y - abs(x - y * wind + curl * 0.19) * 0.34 + (fringe - 0.5) * 0.24;
	float flame = smoothstep(-0.112, 0.036, heat);
	float halo = exp(-column * 2.9 - y * 4.5);
	vec3 ash = mix(vec3(0.038, 0.034, 0.039), vec3(0.21, 0.18, 0.155), plume);
	ash += vec3(0.81, 0.16, 0.022) * halo * (1.27 - smoke);
	vec3 light = mix(vec3(0.78, 0.116, 0.019), vec3(1.65, 0.59, 0.098), smoothstep(-0.053, 0.053, heat));
	light += vec3(0.55, 0.8, 0.67) * smoothstep(0.042, 0.2, heat);
	ALBEDO = mix(ash, light, flame);
	ALPHA = veil * min(1.0, smoke * 0.71 + halo + flame);
}
