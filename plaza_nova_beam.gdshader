shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, world_vertex_coords;

uniform vec4 shots[24];
uniform float clock;
varying flat vec4 charge;
varying float flow;
varying float power;

void vertex() {
	vec4 shot = shots[INSTANCE_ID];
	float age = max(0.0, clock - shot.w);
	charge = vec4(shot.rgb, age);
	vec3 origin = MODEL_MATRIX[3].xyz;
	VERTEX = origin;
	flow = 0.0;
	power = 0.0;
	if (age < 1.0) {
		vec3 ray = -MODEL_MATRIX[2].xyz;
		float width = length(MODEL_MATRIX[0].xyz);
		float t = UV.y * UV.y * UV.y;
		float travel = t * length(ray);
		vec3 side = cross(ray, CAMERA_POSITION_WORLD - origin);
		side = dot(side, side) > 0.0000001 ? normalize(side) : INV_VIEW_MATRIX[0].xyz;
		vec3 point = origin + ray * t;
		float eye = distance(point, CAMERA_POSITION_WORLD);
		float cap = eye * (0.024 + 0.06 * smoothstep(0.02, 0.4, width));
		float halo = max(width * 3.3, eye * 0.0048);
		float flare = smoothstep(0.0, 0.38, travel + 0.42 * t);
		halo *= cap / (cap + halo) * (0.24 + 0.76 * flare);
		flow = log(1.0 + travel * 3.0) * 6.3 + float(INSTANCE_ID) * 4.7;
		float wave = flow - age * 10.0;
		float whip = sin(wave + 0.57 * sin(wave * 2.4)) + 0.46 * sin(wave * 4.3);
		float curl = whip * (0.036 + 0.11 * age) * (1.0 - t) * flare;
		VERTEX = point + side * halo * (curl + (UV.x * 2.0 - 1.0) * (1.0 - 0.36 * age));
		power = flare * (1.0 - smoothstep(0.04, 1.0, age));
		power *= 0.83 + 0.4 * exp(-6.0 * abs(UV.y - age * 1.9));
	}
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float age = charge.w;
	float q = flow - age * 14.0;
	float aa = min(0.32, 0.5 * fwidth(x));
	float twist = sin(q + 0.8 * sin(q * 0.7 - 3.0 * x));
	float churn = sin(2.6 * q + 9.0 * x + 1.5 * twist);
	float d = abs(x - 0.028 * churn);
	float core = 1.0 - smoothstep(0.047, 0.155 + aa, d);
	float sheath = exp(-d * (4.8 + 1.1 * twist)) * (1.08 + 0.25 * churn);
	float braid = abs(abs(x - 0.09 * churn) - abs(0.49 * twist));
	float threads = (1.0 - smoothstep(0.0, 0.058 + aa * 0.5, braid)) * (0.34 + 0.23 * churn);
	ALBEDO = vec3(core * (1.05 - age)) + charge.rgb * (sheath + threads + 0.12 * (1.0 - d));
	ALPHA = power * (1.0 - smoothstep(0.64, 1.0, abs(x))) * smoothstep(0.15, 0.58, -VERTEX.z);
}
