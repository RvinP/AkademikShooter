shader_type spatial;
render_mode unshaded;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform float age;
uniform vec2 center;
uniform float radius;
uniform int peal;
uniform float warning;
uniform float surge;
uniform float reach;
uniform float flood;
varying vec2 point;

void vertex() {
	point = VERTEX.xz;
}

float line(float d, float half_width, float aa) {
	return 1.0 - smoothstep(half_width - aa, half_width + aa, abs(d));
}

vec2 grain(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.103, 0.107, 0.093));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

float fracture(vec2 p, float noise) {
	vec2 uv = p * 0.31 + noise * 0.29;
	vec2 tile = floor(uv);
	vec2 local = fract(uv);
	vec2 closest = vec2(5.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 cell = vec2(float(x), float(y));
			vec2 offset = cell + grain(tile + cell) * 0.8 - local;
			float d = dot(offset, offset);
			closest.y = min(closest.y, max(d, closest.x));
			closest.x = min(closest.x, d);
		}
	}
	return closest.y - closest.x;
}

vec3 gold(vec2 p, float r, float aa, float wear, float patina, vec3 ray) {
	float a = atan(p.x, p.y + 0.0001);
	float band = floor(r * 0.75);
	float blocks = 10.0 + 4.0 * band;
	vec2 tiles = vec2(a / TAU * blocks + 0.5 * band, r * 0.75);
	vec2 seam = abs(fract(tiles + 0.5) - 0.5) * vec2(TAU * r / blocks, 1.33333);
	float d = min(seam.x, seam.y);
	float id = grain(floor(tiles)).x;
	float scale = 1.0 - smoothstep(0.05, 0.21, aa);
	float groove = line(d, 0.019, aa) * scale;
	float lip = line(d - 0.052, 0.014, aa) * scale;
	float ring = abs(mod(r, 5.33333) - 2.66667);
	float rim = abs(ring - 2.1);
	float gilding = line(rim, 0.052, aa) + line(ring - 2.48, 0.072, aa);
	float spokes = abs(sin(a * 12.0));
	float petal = abs(ring - spokes * 1.72);
	float cut = min(petal, abs(ring - abs(cos(a * 12.0)) * 1.72));
	float filigree = line(cut, 0.044, aa) * scale;
	float burr = line(cut - 0.08, 0.033, aa) * scale;
	float stud = line(ring - 2.29, 0.103, aa) * smoothstep(0.85, 0.98, abs(cos(48.0 * a)));
	float etch = max(groove, max(filigree, line(rim - 0.14, 0.068, aa)));
	float sun = 0.33 + 0.36 * patina + 0.16 * id + 0.2 * wear;
	float hammered = abs(0.47 - wear) + 0.06 * id;
	float glint = pow(abs(ray.z), 64.0) * (0.19 + 1.6 * hammered);
	vec3 c = mix(vec3(0.059, 0.044, 0.041), vec3(0.59, 0.35, 0.133), sun * sun);
	c += vec3(0.43, 0.34, 0.22) * glint;
	c *= 1.0 - 0.81 * etch;
	c += vec3(0.54, 0.35, 0.14) * (lip + gilding + stud + burr * 0.61) * (0.14 + 0.87 * patina);
	return c;
}

vec3 rain(vec3 c, vec2 p, vec3 ray, float wear, float patina) {
	float wash = texture(clouds, p * vec2(0.058, 0.084) + patina * 0.18).r;
	float wet = smoothstep(0.37, 0.61, wash + (wear - 0.5) * 0.26);
	vec2 stain = vec2(p.x + p.y * 0.45, p.y) * vec2(0.13, 0.054);
	float pool = texture(clouds, stain + wash * 0.061).r;
	float blood = smoothstep(0.64, 0.68, pool + (wear - 0.5) * 0.18 + (patina - 0.5) * 0.26);
	vec2 drop = grain(floor(stain * 42.0));
	float spot = length(fract(stain * 42.0) - 0.15 - drop * 0.7);
	blood = max(blood, (1.0 - smoothstep(0.05, 0.13, spot)) * step(0.54, pool) * step(0.63, drop.y));
	c = mix(c * (1.0 - 0.44 * wet), vec3(0.115, 0.007, 0.012) + c * vec3(0.42, 0.082, 0.07), blood);
	vec2 ahead = -ray.xz / max(0.001, length(ray.xz));
	float along = dot(p, ahead);
	float travel = sqrt(max(0.0, along * along + 961.0 - dot(p, p))) - along;
	vec2 fire = p + ahead * travel;
	float angle = atan(fire.x, -fire.y + 0.001) + (wear - 0.5) * 0.31;
	float h = ray.y * travel / max(0.001, length(ray.xz));
	float flicker = texture(clouds, vec2(angle * 1.27, h * 0.023 - age * 0.18)).r;
	float flare = smoothstep(0.09, 0.24, abs(angle)) * smoothstep(-0.74, 0.97, cos(angle * 18.0));
	float streak = flare * (0.11 + 0.89 * smoothstep(0.28, 0.71, flicker + wear * 0.29));
	float sheen = (0.14 + 0.86 * max(wet, blood)) * exp(-max(h, 0.0) * 0.099);
	c += vec3(1.1, 0.32, 0.051) * streak * sheen;
	c += vec3(0.13, 0.12, 0.113) * wet * pow(1.0 - ray.y, 3.0);
	return c;
}

void fragment() {
	vec2 p = point;
	float r = length(p);
	float aa = clamp(0.48 * length(fwidth(p)), 0.001, 0.19);
	float wear = texture(clouds, p * vec2(0.34, 1.55)).r;
	float patina = texture(clouds, p * 0.027).r;
	vec3 ray = normalize(CAMERA_POSITION_WORLD - vec3(p.x, 0.0, p.y));
	vec3 c = gold(p, r, aa, wear, patina, ray);
	c = rain(c, p, ray, wear, patina);
	c = mix(c, vec3(1.0, 0.714, 0.24), line(abs(r - 21.73) - 0.16, 0.061, aa));
	c *= 1.0 - smoothstep(22.0, 37.0, r) * 0.87;
	vec2 offset = p - center;
	float d = length(offset) - radius;
	float power = max(warning, surge);
	float exposed = 1.0 - smoothstep(22.0, 24.0, r);
	vec3 hot = vec3(1.0, 0.19, 0.018);
	vec3 white = vec3(1.0, 0.81, 0.36);
	float pulse = 0.76 + 0.22 * sin(age * 5.0);
	if (power > 0.0) {
		c = mix(c, c * vec3(0.93, 0.27, 0.18), exposed * power * 0.67);
		c += exposed * hot * (warning * warning * 0.22 + 0.84 * surge * surge);
		if (peal == 1 || peal == 4 || peal == 7) {
			float crack = fracture(p + float(peal) * 7.49, wear + 0.51 * patina);
			float spread = exposed * power * (0.47 + 0.73 * smoothstep(reach - 8.0, reach, length(offset) + 13.0 * surge));
			float fissure = 0.014 + 0.076 * spread;
			float split = line(crack, fissure, aa * 0.41);
			c *= 1.0 - 0.81 * line(crack, fissure * 2.3, aa * 0.41) * sqrt(spread);
			c += (hot * 1.54 * exp(-crack * 7.0) + white * split * pulse) * sqrt(spread);
		}
		if (peal == 2 || peal == 5 || peal == 7) {
			float wave = length(offset) - reach;
			float ripples = line(wave, 0.24, aa) + 0.57 * line(wave - 1.33, 0.12, aa) + 0.36 * line(wave - 2.48, 0.07, aa);
			c += exposed * (white * ripples + hot * exp(-abs(wave) * 0.74)) * step(0.001, warning);
		}
		if (peal == 3 || peal == 6 || peal == 7) {
			float flame = texture(clouds, p * 0.095 + vec2(0.0, age * 0.28)).r;
			c += hot * (0.28 + 0.68 * smoothstep(0.47, 0.79, flame)) * exposed * power;
		}
	}
	if (radius > 0.0) {
		float border = line(d, 0.125, aa) + line(d + 0.47, 0.053, aa);
		float safe = 1.0 - smoothstep(-aa, aa, d);
		vec3 mint = vec3(0.14, 1.0, 0.77);
		vec3 haven = vec3(0.012, 0.17, 0.206) + mint * (0.45 * wear + 0.24 * patina + 0.27 * pulse * exp(-abs(d)));
		haven += line(d + 0.89, 0.09, aa) * mint * smoothstep(0.61, 0.91, cos(atan(offset.y, offset.x + 0.0001) * 32.0));
		c = mix(c, haven, safe) + border * vec3(0.71, 1.0, 1.0) + mint * exp(-abs(d) * 2.6) * 0.46;
	}
	ALBEDO = mix(c, c * vec3(0.22, 0.53, 0.68), smoothstep(0.05, 0.53, flood));
}
