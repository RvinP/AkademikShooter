shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform vec4 shots[12];
uniform float clock;
varying flat vec4 charge;
varying flat float layer;
varying flat float radius;
varying float energy;

void vertex() {
	vec4 shot = shots[INSTANCE_ID];
	float age = max(0.0, clock - shot.w);
	charge = vec4(shot.rgb, age);
	vec3 origin = MODEL_MATRIX[3].xyz;
	radius = length(MODEL_MATRIX[0].xyz);
	float side = VERTEX.x;
	float u = VERTEX.y;
	layer = VERTEX.z;
	UV = vec2(side, u);
	VERTEX = vec3(0.0);
	energy = 0.0;
	if (age < 1.0) {
		float seed = float(INSTANCE_ID) * 2.4 + dot(origin.xz, vec2(0.43, 0.72));
		float spread = 1.0 - 0.91 * (1.0 - age) * (1.0 - age);
		float fade = 1.0 - smoothstep(0.4, 1.0, age);
		vec3 up = vec3(0.0, 1.0, 0.0);
		if (layer < 2.0) {
			float a = TAU * u + seed;
			vec3 radial = vec3(cos(a), 0.0, sin(a));
			float wave = sin(11.0 * a + age * 10.0) + 0.55 * sin(29.0 * a - age * 17.0);
			float reach = spread * (1.0 - layer * (0.09 + 0.22 * age));
			float band = reach * (0.092 + 0.028 * layer);
			float crest = 0.038 + 0.017 * wave + layer * (0.055 + 0.032 * wave);
			VERTEX = radial * (reach + band * (side + 0.13 * wave));
			VERTEX.y = 0.006 + spread * crest - side * band * (0.56 + layer * 0.41);
			energy = fade * (1.0 - 0.57 * layer) * (0.88 + 0.17 * wave);
		} else if (layer == 2.0) {
			float depth = -MODELVIEW_MATRIX[3].z / radius;
			energy = (1.0 - smoothstep(0.0, 0.44, age)) * smoothstep(0.38, 1.27, depth);
			if (energy > 0.0) {
				UV.y = u * 2.0 - 1.0;
				vec3 billboard = INV_VIEW_MATRIX[0].xyz * side + INV_VIEW_MATRIX[1].xyz * UV.y;
				VERTEX = up * (0.034 + 0.12 * age) + billboard * (0.21 + 0.42 * spread);
			}
		} else {
			bool ember = layer >= 43.0;
			vec3 roll = fract((layer + seed) * vec3(0.75488, 0.56984, 0.41421));
			float a = layer * 2.399963 + seed;
			vec3 radial = vec3(cos(a), 0.0, sin(a));
			vec3 tangent = vec3(-radial.z, 0.0, radial.x);
			float life = age / (0.64 + 0.36 * roll.z);
			float head = 0.12 + 0.88 * life * (2.0 - life);
			float tail = ember ? max(0.0, head - 0.045 - 0.12 * roll.x) : head * smoothstep(0.16, 1.0, life);
			float t = mix(tail, head, u);
			float base = ember ? 0.0 : spread * (0.08 + roll.x * 0.64);
			float run = ember ? 0.53 + 0.58 * roll.y : 0.13 + 0.2 * roll.z;
			float rise = 0.12 + 0.55 * roll.y * roll.y;
			float bend = (roll.x - 0.5) * (ember ? 0.06 : 0.38);
			float sag = ember ? 0.52 : 0.23;
			vec3 path = radial * run + up * rise;
			vec3 curve = tangent * bend - up * (sag * rise);
			vec3 point = radial * base + t * (path + t * curve);
			vec3 across = cross(path + 2.0 * t * curve, CAMERA_POSITION_WORLD - origin - point * radius);
			across = dot(across, across) > 0.000001 ? normalize(across) : INV_VIEW_MATRIX[0].xyz;
			float width = ember ? 0.005 : 0.022 * (1.0 - 0.67 * u);
			VERTEX = point + across * side * width * (0.64 + 0.64 * roll.z);
			energy = (1.0 - smoothstep(0.55, 1.0, life)) * (0.47 + 0.53 * roll.x);
		}
	}
}

void fragment() {
	float age = charge.w;
	float depth = -VERTEX.z / radius;
	float visibility = smoothstep(0.06, 0.31, depth) * smoothstep(0.22, 0.94, -VERTEX.z);
	float aa = min(0.35, 0.5 * fwidth(UV.x));
	float d = abs(UV.x);
	float hot;
	float glow;
	if (layer < 2.0) {
		float a = TAU * UV.y;
		float swirl = sin(21.0 * a + 8.0 * age + 1.4 * sin(9.0 * a - 13.0 * age));
		float lip = abs(UV.x - 0.07 * swirl);
		float wake = abs(UV.x + 0.48 + 0.2 * swirl + 0.08 * sin(a * 53.0 - 15.0 * age));
		hot = 0.84 * (1.0 - smoothstep(0.024, 0.108 + aa, lip));
		glow = 1.17 * exp(-4.3 * lip) + 0.57 * exp(-15.0 * wake);
		visibility *= 1.0 - layer * smoothstep(-0.65, 0.2, swirl);
	} else if (layer == 2.0) {
		d = length(UV);
		float a = atan(UV.y, UV.x + 0.00001);
		float spokes = pow(max(0.0, cos(7.0 * a + 2.8 * age)), 9.0);
		float flare = exp(-48.0 * abs(UV.y)) + 0.47 * exp(-37.0 * abs(UV.x));
		hot = 1.36 * exp(-13.0 * d);
		glow = 1.54 * exp(-5.0 * d) + (0.61 * spokes + flare) * exp(-2.6 * d);
	} else {
		float tip = smoothstep(0.72, 1.0, UV.y);
		hot = (0.43 + 0.64 * tip) * (1.0 - smoothstep(0.045, 0.19 + aa, d));
		glow = (1.12 + 0.53 * tip) * exp(-4.1 * d);
		visibility *= smoothstep(0.0, 0.32, UV.y) * (1.0 - smoothstep(0.92, 1.0, UV.y));
	}
	ALBEDO = vec3(hot) + charge.rgb * glow;
	ALPHA = energy * visibility * (1.0 - smoothstep(0.73, 1.0, d));
}
