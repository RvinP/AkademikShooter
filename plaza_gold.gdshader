shader_type spatial;
render_mode specular_disabled;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform float age;
uniform float radius;
varying vec3 point;

void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
	float motif = a * 12.0 * (1.0 + floor(band / 32.0));
	float spokes = abs(sin(motif));
	float petal = abs(ring - spokes * 1.72);
	float cut = min(petal, abs(ring - abs(cos(motif)) * 1.72));
	float filigree = line(cut, 0.044, aa) * scale;
	float burr = line(cut - 0.08, 0.033, aa) * scale;
	float stud = line(ring - 2.29, 0.103, aa) * smoothstep(0.85, 0.98, abs(cos(4.0 * motif)));
	float etch = max(groove, max(filigree, line(rim - 0.14, 0.068, aa)));
	float sun = 0.33 + 0.36 * patina + 0.16 * id + 0.2 * wear;
	float hammered = abs(0.47 - wear) + 0.06 * id;
	float glint = pow(abs(ray.z), 64.0) * (0.07 + 0.63 * hammered);
	vec3 c = mix(vec3(0.059, 0.044, 0.041), vec3(0.59, 0.35, 0.133), sun * sun);
	c += vec3(0.43, 0.34, 0.22) * glint;
	c *= 1.0 - 0.81 * etch;
	c += vec3(0.54, 0.35, 0.14) * (lip + gilding + stud + burr * 0.61) * (0.14 + 0.87 * patina);
	float aisle = r * abs(sin(9.0 * a)) / 9.0;
	float border = abs(aisle - 2.2);
	float inset = 1.0 - smoothstep(2.2 - aa, 2.2 + aa, aisle);
	float diamond = abs(mod(r, 4.0) - 2.0) + 1.1 * aisle;
	float braid = line(border, 0.11, aa) + line(border - 0.29, 0.032, aa) * scale;
	braid += line(diamond - 1.68, 0.053, aa) + line(diamond - 0.4, 0.13, aa);
	float path = smoothstep(12.0, 27.0, r);
	c *= mix(vec3(1.0), vec3(0.23, 0.33, 0.49), inset * path);
	c += vec3(0.73, 0.45, 0.17) * braid * path * (0.23 + patina);
	return c;
}

vec3 street(vec2 p, float aa, float wear, float patina, vec3 ray) {
	float wash = texture(clouds, p * 0.009 + 0.12 * patina).r;
	vec2 bond = p * vec2(2.6, 3.2);
	bond.y += 0.72 * sin(p.x * 0.55);
	bond.x += 0.5 * floor(bond.y);
	vec2 id = grain(floor(bond));
	vec2 local = fract(bond) - 0.5;
	vec2 edge = abs(local);
	float d = max(edge.x, edge.y) + 0.38 * pow(min(edge.x, edge.y), 4.0) + 0.055 * (wear - 0.5);
	float detail = 1.0 - smoothstep(0.024, 0.11, aa);
	float mortar = smoothstep(0.41 - aa, 0.47 + aa, d);
	float bevel = line(d - 0.37, 0.047, aa * 2.0) * max(0.0, local.x - local.y);
	float stone = mix(0.5, id.x, detail) * 0.41 + 0.36 * patina + 0.23 * wear;
	vec3 c = mix(vec3(0.065, 0.055, 0.058), vec3(0.47, 0.32, 0.22), stone);
	c *= 0.53 + 0.82 * wash;
	c *= 1.0 - detail * mortar * 0.75;
	c += vec3(0.39, 0.24, 0.13) * detail * bevel * (0.32 + id.y);
	float wet = smoothstep(0.46, 0.67, patina + (wear - 0.5) * 0.19);
	c *= 1.0 - 0.36 * wet;
	c += vec3(0.36, 0.14, 0.056) * wet * pow(1.0 - abs(ray.y), 4.0);
	return c;
}

vec3 strata(vec3 p, vec3 face, float heat) {
	vec2 cliff = abs(face.x) > abs(face.z) ? p.zy : p.xy;
	vec2 uv = face.y > 0.72 ? p.xz : cliff;
	float grit = texture(clouds, uv * 0.19).r;
	float fault = texture(clouds, p.xz * 0.043 + p.y * vec2(0.009, 0.014)).r;
	float bed = -p.y + 4.0 * fault + 0.35 * grit;
	float layer = sin(bed * 1.36 + 1.7 * sin(bed * 0.39));
	float wall = 1.0 - smoothstep(0.29, 0.8, face.y);
	float ochre = 0.58 * grit + 0.32 * fault + 0.26 * layer * wall;
	vec3 c = mix(vec3(0.041, 0.027, 0.032), vec3(0.34, 0.165, 0.083), clamp(ochre, 0.0, 1.0));
	float light = max(0.0, dot(face, vec3(-0.74, 0.31, 0.47)));
	c *= 0.47 + 0.83 * light + 0.17 * sin(bed * 8.0) * wall;
	float crack = fracture(uv * 0.71, grit + 0.55 * fault);
	float seam = exp(-12.0 * abs(layer)) * wall * smoothstep(0.44, 0.62, fault);
	float molten = smoothstep(1.5, 100.0, -p.y);
	float pulse = 0.84 + 0.16 * sin(2.3 * age + 11.0 * fault);
	float veins = seam + exp(-12.0 * crack) * (0.24 + 0.76 * molten);
	c += vec3(1.0, 0.14, 0.012) * (veins * (pulse + heat) + heat * 0.22);
	c += vec3(0.92, 0.45, 0.054) * veins * veins * molten;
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
	float city = radius * 1.07;
	float travel = sqrt(max(0.0, along * along + city * city - dot(p, p))) - along;
	vec2 fire = p + ahead * travel;
	float angle = atan(fire.x, -fire.y + 0.001) + (wear - 0.5) * 0.31;
	float h = ray.y * travel * (31.0 / city) / max(0.001, length(ray.xz));
	float flicker = texture(clouds, vec2(angle * 1.27, h * 0.023 - age * 0.18)).r;
	float flare = smoothstep(0.09, 0.24, abs(angle)) * smoothstep(-0.74, 0.97, cos(angle * 18.0));
	float streak = flare * (0.11 + 0.89 * smoothstep(0.28, 0.71, flicker + wear * 0.29));
	float sheen = (0.14 + 0.86 * max(wet, blood)) * exp(-max(h, 0.0) * 0.099);
	c += vec3(1.1, 0.32, 0.051) * streak * sheen;
	float ripple = texture(clouds, p * vec2(0.1, 0.84) + wear * 0.077).r;
	float sun = dot(ahead, vec2(-0.407, -0.913)) + (ripple - 0.5) * 0.044;
	float mirror = smoothstep(0.94, 1.02, sun) * smoothstep(0.16, 0.65, wash + 0.7 * ripple - 0.26);
	c += vec3(1.14, 0.68, 0.31) * mirror * wet * (0.25 + 0.75 * wear);
	c += vec3(0.16, 0.16, 0.171) * wet * pow(1.0 - ray.y, 3.0);
	return c;
}

void fragment() {
	vec2 p = point.xz;
	float r = length(p);
	float aa = clamp(0.48 * length(fwidth(p)), 0.001, 0.19);
	float wear = texture(clouds, p * vec2(0.34, 1.55)).r;
	float patina = texture(clouds, p * 0.027).r;
	vec3 ray = normalize(CAMERA_POSITION_WORLD - point);
	vec3 face = normalize(cross(dFdx(point), dFdy(point)));
	face *= sign(face.y);
	float heat = 1.0 - smoothstep(0.0, 1.6, age - UV.y);
	vec3 c;
	if (point.y < -1.5) {
		c = strata(point, face, heat);
	} else if (r > radius) {
		c = street(p, aa, wear, patina, ray);
	} else {
		c = gold(p, r, aa, wear, patina, ray);
		c = rain(c, p, ray, wear, patina);
		c = mix(c, vec3(1.0, 0.714, 0.24), line(abs(r - radius + 0.27) - 0.16, 0.061, aa));
	}
	if (point.y < 0.0 && point.y >= -1.5) {
		float cut = -point.y * (0.65 + wear * 0.7);
		float ash = smoothstep(0.002, 0.055, cut);
		float rim = exp(-abs(cut - 0.065) * 25.0);
		float split = fracture(p * 2.45, wear + 0.51 * patina);
		float fissure = line(split, 0.024, aa);
		float pulse = 0.75 + 0.17 * sin(age * 3.8 + 12.0 * patina);
		float facet = dot(face, vec3(-0.74, 0.31, 0.47));
		vec3 rock = vec3(0.024, 0.017, 0.021) + vec3(0.33, 0.21, 0.15) * max(0.0, facet) * (wear + 0.14);
		rock += c * (0.035 + 0.14 * rim);
		vec3 ember = vec3(1.0, 0.123, 0.009) * (rim + 0.68 * exp(-split * 8.0));
		ember += vec3(1.0, 0.52, 0.083) * fissure * (0.41 + 0.89 * rim);
		rock += ember * (pulse + 1.18 * heat) + heat * heat * vec3(0.58, 0.09, 0.005);
		c = mix(c, rock, ash);
	}
	NORMAL = mat3(VIEW_MATRIX) * face;
	ALBEDO = c * 0.71;
	EMISSION = c * (point.y < -0.01 ? 0.7 : 0.26);
}
