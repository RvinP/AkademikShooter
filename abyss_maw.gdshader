shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform vec4 pulse;
uniform bool lure = false;
varying vec3 skin;

float tissue(vec2 p, vec2 scale) {
	vec2 q = p / scale;
	return exp(-dot(q, q));
}

vec2 sockets(vec2 p) {
	float x = abs(p.x + 0.06 * p.y) - 1.77;
	return vec2(x, p.y - 1.03 + 0.17 * x + 0.075 * p.x);
}

void vertex() {
	skin = VERTEX;
	float age = pulse.x;
	float gape = pulse.y;
	float strain = pulse.z;
	float sink = pulse.w;
	if (lure) {
		vec2 eye = sockets(skin.xy);
		float x = abs(skin.x);
		float y = skin.y;
		float socket = tissue(eye, vec2(1.09, 0.86));
		float brow = tissue(eye - vec2(0.0, 0.98 - 0.19 * eye.x * eye.x), vec2(1.43, 0.48));
		float lid = tissue(eye, vec2(0.75, 0.33));
		float cheek = tissue(vec2(x - 2.67, y + 0.35), vec2(0.92, 0.79));
		float hollow = tissue(vec2(x - 2.48, y + 1.97), vec2(0.67, 1.27));
		float bridge = tissue(vec2(skin.x, y - 0.35), vec2(0.51, 1.7));
		float nose = tissue(vec2(skin.x + 0.14, y + 0.66), vec2(0.54, 0.55));
		float wing = tissue(vec2(x - 0.59, y + 0.89), vec2(0.34, 0.39));
		float nostril = tissue(vec2(x - 0.45, y + 1.07), vec2(0.22, 0.16));
		float fold = tissue(vec2(x - 0.59 + y * 0.43, y + 1.91), vec2(0.19, 0.89));
		float chin = tissue(vec2(skin.x, y + 4.93), vec2(1.63, 0.71));
		vec2 lips = vec2(skin.x - 0.08 * y, y + 2.82 + 0.11 * skin.x);
		float r = length(lips / vec2(1.12 + 0.14 * lips.y, 1.04));
		float scream = 1.0 - smoothstep(0.68, 1.04, r);
		float lip = exp(-12.0 * abs(r - 1.08));
		float front = smoothstep(-3.85, -1.27, skin.z);
		float sculpt = 0.82 * brow - 1.45 * socket + 0.53 * lid + 0.65 * cheek - 0.73 * hollow;
		sculpt += 1.16 * bridge + 1.28 * nose + 0.72 * wing - 0.66 * nostril - 0.31 * fold;
		sculpt += 0.95 * chin - (1.34 + strain * 0.5) * scream + 0.57 * lip;
		VERTEX.z += front * sculpt;
		VERTEX.y -= smoothstep(1.6, 4.2, -y) * (0.32 * gape + 0.69 * strain - 0.44 * sink);
		float shade = 0.86 + 0.24 * brow + 0.19 * cheek + 0.25 * nose - 0.53 * hollow;
		shade *= 1.0 - smoothstep(0.17, 0.66, socket) * 0.96;
		shade *= 1.0 - smoothstep(0.12, 0.58, nostril) * 0.98;
		shade *= 1.0 - smoothstep(0.03, 0.71, scream) * 0.99;
		COLOR.rgb = mix(vec3(0.18, 0.125, 0.108), COLOR.rgb * shade, front);
		COLOR.rgb *= 1.0 - 0.47 * fold - vec3(0.27, 0.49, 0.48) * lip;
	} else {
		float snap = (gape - 1.0) * UV.x;
		VERTEX.y += snap;
		VERTEX.z += snap * 0.12 + strain * smoothstep(7.0, 24.0, skin.z) * 0.62;
		float heave = sin(age * 1.5 + 0.14 * skin.z + 0.17 * skin.x);
		VERTEX.x += 0.64 * heave * smoothstep(12.0, 49.0, abs(skin.x));
		VERTEX.y += (0.87 * heave - 2.0 * sink) * smoothstep(8.0, 42.0, -skin.z);
		float blink = pow(max(0.0, cos(age * 0.83 - 2.3)), 136.0);
		float lid = max(sink, blink * (1.0 - strain));
		VERTEX.y -= UV2.y * lid * (1.0 - smoothstep(2.4, 5.2, abs(UV2.y))) * 0.96;
	}
}

vec3 iris(vec2 p, vec3 grit) {
	p.x -= 0.58 + 0.34 * sin(pulse.x * 0.56);
	p.y += 0.16 * cos(pulse.x * 1.72);
	float r = length(p) / 2.24;
	float a = atan(p.y, p.x);
	vec2 ring = vec2(a / TAU, r * 0.057);
	float fibers = texture(patina, ring * vec2(3.0, 0.33)).r;
	float strand = sin(113.0 * a + 8.0 * fibers + 0.7 * sin(26.0 * a + 3.0 * r));
	float slit = length(p / vec2(0.89 - pulse.z * 0.29, 1.46));
	float edge = smoothstep(0.95, 1.05, slit + 0.09 * grit.r);
	float frost = exp(-abs(1.0 - slit) * 14.0) + 0.43 * exp(-abs(0.91 - r) * 32.0);
	vec3 strands = mix(vec3(0.105, 0.18, 0.18), vec3(0.58, 0.54, 0.34), fibers);
	vec3 color = strands * (0.43 + 0.63 * fibers + 0.23 * strand + frost) * edge;
	color = mix(color, vec3(0.079, 0.096, 0.084) * (0.52 + grit.g), smoothstep(0.84, 1.02, r));
	return color * (1.0 - 0.77 * smoothstep(0.5, 2.46, p.y));
}

void fragment() {
	vec2 uv = skin.xy + vec2(-0.49, 0.33) * skin.z;
	float stain = texture(grain, uv * 0.007).r;
	float bloom = texture(grain, uv * vec2(0.044, 0.016) + 0.071 * stain).r;
	vec3 scales = texture(patina, uv * 0.019 + 0.042 * bloom).rgb;
	vec3 grit = texture(patina, uv.yx * vec2(0.033, 0.106) + scales.rb * 0.009).rgb;
	float pits = smoothstep(0.62, 0.81, bloom + 0.26 * grit.r);
	float vein = exp(-43.0 * abs(0.5 - bloom - 0.12 * scales.g));
	float fold = sin(2.42 * skin.y + 0.72 * skin.z + 11.0 * stain + 3.37 * bloom);
	float tooth = smoothstep(0.0, 0.51, UV.y);
	float wet = smoothstep(0.12, 0.76, scales.r + 0.23 * grit.r);
	float crust = (1.0 - wet) * pits;
	float height = 0.22 * bloom + 0.053 * scales.b + 0.021 * grit.g - 0.047 * pits - 0.021 * vein;
	height += 0.047 * fold * (1.0 - tooth);
	height *= lure ? 0.27 : 1.0 - 0.68 * tooth;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	vec3 slope = (dFdx(height) * a + dFdy(height) * b) * sign(det) / max(abs(det), 0.0000001);
	vec3 sculpted = normalize(cross(dx, dy));
	if (dot(sculpted, NORMAL) < 0.0) {
		sculpted = -sculpted;
	}
	float emerge = 1.0 - smoothstep(69.0, 92.0, length(VERTEX));
	float beam = smoothstep(0.91, 0.995, VIEW.z) * emerge;
	float detail = 0.32 + 0.56 * stain + 0.44 * scales.r + 0.36 * grit.r + 0.12 * fold;
	vec3 tint = mix(vec3(0.62, 0.49, 0.37), vec3(1.03, 1.06, 1.02), smoothstep(0.1, 0.68, bloom));
	vec3 base = COLOR.rgb * tint * detail * (1.0 - 0.29 * pits - 0.27 * vein);
	vec3 glimmer = vec3(0.0);
	float glass = 0.0;
	if (lure) {
		float exposed = smoothstep(0.29, 0.74, pulse.y) * (1.0 - pulse.w);
		base *= 0.08 + 0.92 * exposed;
		vec2 eye = sockets(skin.xy);
		float pupil = tissue(eye - vec2(-0.09, 0.03), vec2(0.19, 0.21));
		glimmer = base * mix(vec3(0.43, 0.54, 0.57), vec3(0.86, 0.42, 0.23), pulse.z);
		glimmer += vec3(1.12, 0.94, 0.74) * pupil * smoothstep(-3.6, -1.9, skin.z);
		glimmer *= exposed * (0.88 + 0.1 * sin(4.0 * pulse.x));
	} else if (UV.y < -0.5) {
		glass = 1.0;
		base = iris(UV2, grit);
		float catchlight = tissue(UV2 - vec2(0.15, 0.92), vec2(0.46, 0.16));
		catchlight += 0.35 * tissue(UV2 - vec2(0.84, 0.79), vec2(0.14, 0.08));
		glimmer = base * 0.43 + vec3(0.76, 0.96, 1.0) * catchlight * (0.59 + 0.63 * beam);
		glimmer *= 1.0 - pulse.w;
	} else {
		float cavity = smoothstep(0.59, 0.73, scales.r + 0.16 * grit.r) * (1.0 - smoothstep(1.0, 1.68, UV.y));
		base *= 1.0 - 0.48 * cavity * tooth;
		glimmer = base * (0.041 + 0.13 * tooth + 0.16 * beam * tooth);
	}
	NORMAL = normalize(mix(NORMAL, sculpted, lure ? 0.86 : 0.18) - slope * (1.0 - glass));
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float oil = (0.26 + 0.74 * wet) * smoothstep(0.04, 0.23, base.r + base.g);
	glimmer += vec3(0.105, 0.21, 0.24) * edge * oil * (0.42 + 0.68 * beam);
	ALBEDO = base * emerge;
	ROUGHNESS = mix(0.56 - 0.33 * wet + 0.19 * crust, 0.14, glass);
	SPECULAR = (0.47 * oil + 0.41 * glass) * emerge;
	EMISSION = glimmer * emerge;
}
