shader_type spatial;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flow : repeat_enable, filter_linear_mipmap;
uniform vec3 fires[6];
uniform float daybreak = 0.0;
varying vec3 world;

void vertex() {
	if (abs(UV.y - 2.0) < 0.5) {
		VERTEX.xz += (UV.x - 0.44) * vec2(sin(TIME * 1.4 + VERTEX.y), cos(TIME + VERTEX.x)) * 0.29;
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float wash(vec2 uv) {
	return texture(flow, uv).r - 0.5;
}

float filament(float d, float thickness) {
	float aa = max(fwidth(d) * 0.48, 0.001);
	return (1.0 - smoothstep(thickness - aa, thickness + aa, abs(d))) * min(1.0, thickness / aa);
}

vec3 relief(vec3 pos, vec3 n, float h) {
	vec3 dx = dFdx(pos);
	vec3 dy = dFdy(pos);
	vec3 r = cross(dy, n);
	vec3 s = cross(n, dx);
	float det = dot(dx, r);
	vec3 slope = dFdx(h) * r + dFdy(h) * s;
	return normalize(n - slope * sign(det) / max(0.000001, abs(det)));
}

float reflection(vec3 lamp, vec2 mirrored, float width) {
	vec2 delta = lamp.xz - mirrored;
	float smear = width + 0.12 * length(lamp.xz - world.xz);
	return 1.0 / (1.0 + dot(delta, delta) / (smear * smear));
}

void fragment() {
	int kind = int(UV.y + 0.5);
	vec2 p = world.xz + world.y * vec2(0.71, 0.83);
	float fold = wash(p * 0.017);
	float silt = wash(p.yx * 0.074 + fold * 0.039);
	float chalk = wash(p * 0.236);
	vec3 gravel = texture(patina, p * 0.27).rgb - vec3(0.49, 0.34, 0.45);
	float grain = texture(patina, p.yx * 1.17).r - 0.49;
	float chip = chalk * 0.6 + gravel.g * 0.5 + gravel.r * 0.64 + grain * 0.47;
	float h = silt * 0.052 + chalk * 0.013 + gravel.r * 0.009 + grain * 0.003;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 glow = vec3(0.0);
	vec3 base;
	float wet = 0.0;
	if (kind == 1) {
		float bed = fold + silt * 0.46 + chip * 0.092;
		float drag = abs(abs(world.x + silt * 0.92) - 2.3 - 1.4 * sin(world.z * 0.41) - 2.9 * fold);
		float blood = 1.0 - smoothstep(0.58, 0.81, drag + chip * 0.85 + silt * 1.5);
		float pool = max(blood, 1.0 - smoothstep(-0.072, -0.018, bed));
		float seam = filament(silt + chalk * 0.29, 0.014) * smoothstep(0.019, 0.18, fold);
		float tide = filament(bed + 0.065, 0.009);
		base = mix(vec3(0.09, 0.14, 0.18), vec3(0.37, 0.35, 0.36), smoothstep(-0.18, 0.28, bed));
		base *= (1.0 + chip + tide * 0.47) * (1.0 - seam * 0.74 - pool * 0.33);
		base = mix(base, vec3(0.31, 0.007, 0.026) * (0.87 + chip), blood);
		wet = 0.38 + pool * 0.62;
		float ripple = wash(world.xz * vec2(0.16, 0.67) + vec2(0.0, TIME * 0.013));
		h = mix(h, ripple * 0.002, pool);
		vec3 eye = CAMERA_POSITION_WORLD - world;
		vec2 mirrored = world.xz - eye.xz * (2.15 / max(eye.y, 0.15));
		mirrored += (ripple * 0.91 + chip * 0.49) * vec2(0.69, 1.4);
		float fire = 0.0;
		for (int i = 0; i < 6; i++) {
			fire += reflection(fires[i], mirrored, 0.36);
		}
		float dawn = reflection(vec3(0.0, 2.15, -34.0), mirrored, 1.98) * (0.18 + daybreak);
		glow = vec3(0.09, 0.39, 0.57) * (0.15 + fresnel) * (1.0 - 0.79 * blood);
		glow += (vec3(1.38, 0.31, 0.1) * fire + vec3(1.0, 0.69, 0.27) * dawn) * (0.84 + ripple);
		glow *= 0.17 + 0.83 * pool;
		glow += vec3(0.19, 0.007, 0.018) * blood * (0.82 + ripple);
	} else if (kind == 5) {
		vec2 sky = world.xy * 0.117;
		float clouds = wash(sky * 0.38 + vec2(TIME * 0.005, 0.0)) + 0.37 * wash(sky + vec2(TIME * 0.008, 0.0));
		float sun = 1.0 - smoothstep(0.1, 0.51, length(sky - vec2(0.0, 0.27)) + clouds * 0.18);
		vec3 haze = mix(vec3(1.0, 0.53, 0.17), vec3(1.0, 0.95, 0.71), sun);
		glow = haze * (0.21 + 0.19 * sun + 1.06 * daybreak) * (0.97 + clouds * 0.48);
		base = vec3(0.0);
	} else if (kind == 4) {
		float marrow = smoothstep(0.61, 0.92, UV.x + silt * 0.5 + grain * 0.32);
		base = mix(vec3(0.51, 0.039, 0.053), vec3(0.97, 0.79, 0.56), marrow) * (0.8 + chip);
		glow = base * 0.49 + vec3(0.36, 0.69, 0.79) * fresnel;
		wet = 0.94;
	} else if (kind == 3) {
		base = vec3(0.24, 0.16, 0.11) * (0.85 + chip);
		METALLIC = 0.57;
		wet = 0.58;
	} else if (kind == 2) {
		base = vec3(0.56, 0.018, 0.053) * (0.87 + chip + silt);
		glow = base * (0.38 + 0.18 * sin(world.y * 3.5 + TIME * 2.8));
		wet = 0.92;
	} else {
		float band = world.y * 1.48 + world.x * 0.39 + world.z * 0.25 + 2.6 * fold + 0.95 * silt;
		float layer = sin(band * 4.2 + 0.8 * chalk);
		float vein = silt + fold * 0.51 + chalk * 0.12 + 0.014 * layer;
		float calcite = filament(vein, 0.021);
		float split = filament(vein - 0.11, 0.011);
		float bloom = smoothstep(0.073, 0.21, fold + 0.088 * sin(band));
		float light = 0.84 + silt * 0.66 + chip * 0.83 + layer * 0.11;
		float run = wash(vec2((world.x - world.z) * 0.25 + 0.018 * silt, world.y * 0.016));
		float gore = smoothstep(0.14, 0.21, run + 0.29 * fold + 0.07 * chip);
		float drop = smoothstep(0.74, 1.0, sin(world.y * 4.3 + TIME * 3.1 + 6.7 * run));
		base = mix(vec3(0.12, 0.14, 0.19), vec3(0.42, 0.36, 0.36), smoothstep(-0.14, 0.19, fold));
		base = mix(base, vec3(0.47, 0.012, 0.036), gore);
		base *= UV.x * (light + 0.54 * calcite - 0.49 * split) * mix(0.43, 1.0, smoothstep(0.0, 0.82, world.y));
		glow = vec3(0.12, 0.62, 0.81) * bloom * (calcite * 0.79 + 0.19 * exp(-abs(vein) * 14.0));
		glow = mix(glow, vec3(0.22, 0.012, 0.037) * (0.58 + drop + fresnel), gore);
		wet = max(gore, 0.38 + 0.51 * smoothstep(-0.09, 0.17, silt + fold * 0.52));
		h += layer * 0.008 - split * 0.007;
	}
	ALBEDO = max(base, vec3(0.0));
	EMISSION = glow;
	ROUGHNESS = mix(0.87, 0.12, wet);
	NORMAL = relief(VERTEX, NORMAL, h);
}
