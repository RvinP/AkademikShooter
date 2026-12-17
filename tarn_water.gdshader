shader_type spatial;
render_mode specular_disabled;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool peat;
varying vec3 local_pos;

void vertex() {
	float roll = sin(dot(VERTEX.xz, vec2(0.43, 0.59)) + TIME * 1.23);
	float crosswind = sin(dot(VERTEX.xz, vec2(0.62, -0.34)) - TIME * 0.93);
	VERTEX.y += (roll + crosswind) * 0.009 * smoothstep(0.0, 3.0, UV.y);
	local_pos = VERTEX;
}

float pines(float arc, float height, float count) {
	float tree = floor(arc * count);
	float seed = fract(sin(tree * 13.79) * 712.53);
	float x = abs(fract(arc * count) - 0.5);
	float y = height / (14.0 + seed * 22.0);
	float needles = fract(y * 8.0 + seed + x * 1.6);
	float crown = (1.0 - y) * (0.76 + 0.38 * needles) * smoothstep(0.24, 0.39, y);
	float width = max(crown, 0.055 * (1.0 - y));
	return 1.0 - smoothstep(width, width + 0.045, x);
}

vec3 reflection(vec2 p, vec3 ray, float mist) {
	vec2 span = vec2(53.0, 68.0);
	vec2 origin = p / span;
	vec2 axis = ray.xz / span;
	float a = max(dot(axis, axis), 0.0000001);
	float b = dot(origin, axis);
	float travel = (sqrt(b * b + a * (1.0 - dot(origin, origin))) - b) / a;
	vec2 rim = origin + axis * travel;
	float arc = atan(rim.y, rim.x) * 0.15915494 + 0.5;
	float h = max(0.0, ray.y) * travel;
	float near_row = pines(arc, h, 79.0);
	float far_row = pines(arc + 0.172, h * 1.06, 113.0);
	vec3 air = mix(vec3(0.455, 0.551, 0.597), vec3(0.127, 0.207, 0.264), smoothstep(0.03, 0.74, ray.y));
	air *= 0.79 + 0.42 * mist;
	vec3 shade = mix(vec3(0.045, 0.082, 0.089), vec3(0.195, 0.259, 0.282), smoothstep(8.0, 122.0, travel));
	vec3 reflected = mix(air, shade, max(near_row, far_row * 0.63));
	reflected = mix(shade, reflected, smoothstep(0.0, 4.8, h));
	float glare = length(ray - normalize(vec3(-0.34, 0.285, -1.0)));
	return reflected + vec3(1.0, 0.84, 0.63) * (0.19 * exp(-glare * 5.0) + 1.18 * exp(-glare * glare * 730.0));
}

void fragment() {
	vec2 p = local_pos.xz;
	vec2 current = vec2(TIME * 0.007, -TIME * 0.004);
	vec3 mud = texture(patina, p * 0.17).rgb;
	vec3 sand = texture(patina, p * 0.81 + mud.rb * 0.012).rgb;
	vec2 swells = texture(patina, p * vec2(0.014, 0.038) + current).rb - vec2(0.49, 0.45);
	vec2 chop = texture(patina, p.yx * vec2(0.11, 0.025) + swells * 0.025 - current * 2.4).br - vec2(0.45, 0.49);
	float crest = sin(p.y * 8.3 + p.x * 1.8 + swells.x * 9.0 + TIME * 2.2);
	crest *= 1.0 - smoothstep(0.1, 0.62, length(fwidth(p)));
	float shore = UV.y + 0.2 * (mud.r - 0.49) + 0.12 * swells.x + crest * 0.018;
	float wet = smoothstep(-0.045, 0.066, shore);
	float deep = smoothstep(-0.99, 0.68, UV.x + swells.x + mud.b - 0.45);
	vec3 bed = mix(vec3(0.129, 0.097, 0.071), vec3(0.275, 0.257, 0.177), mud.b);
	bed *= (mud.r + sand.g + sand.r * 0.35) * (0.51 + 0.49 * smoothstep(0.0, 0.79, -shore));
	vec3 ink = peat ? vec3(0.029, 0.038, 0.044) : vec3(0.025, 0.082, 0.096);
	vec3 shallows = mix(bed, ink * 1.9, smoothstep(0.06, 3.4, shore));
	ALBEDO = mix(shallows, ink * 0.42, deep);
	ROUGHNESS = mix(0.84, 0.24, wet);
	vec3 eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec2 slope = swells * 0.21 + chop * 0.139 + vec2(0.004, 0.018) * crest;
	vec3 normal = normalize(vec3(slope.x, 1.0, slope.y));
	vec3 ray = reflect(-eye, normal);
	vec3 sky = reflection(p, ray, 0.5 + swells.y);
	float fresnel = pow(1.0 - clamp(dot(eye, normal), 0.0, 1.0), 3.0);
	float silver = smoothstep(0.035, 0.11, slope.y + slope.x * 0.34) * smoothstep(0.06, 0.29, ray.y);
	vec3 glint = peat ? vec3(0.78, 0.55, 0.365) : vec3(0.68, 0.84, 0.91);
	float foam = (1.0 - smoothstep(0.0, 0.08, abs(shore - 0.095))) * smoothstep(0.31, 0.64, sand.r);
	vec3 sheen = sky * (0.19 + fresnel * 0.69) * (peat ? 0.76 : 0.97);
	sheen += glint * (0.26 * foam + silver * 0.43);
	vec3 shelf = peat ? vec3(0.13, 0.095, 0.056) : vec3(0.084, 0.165, 0.144);
	shelf *= (0.54 + mud.r * sand.r) * smoothstep(0.06, 1.7, shore) * (1.0 - deep);
	EMISSION = wet * (sheen + shelf + ink * (0.49 - 0.24 * deep));
}
