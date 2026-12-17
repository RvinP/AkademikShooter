shader_type spatial;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool stone;
varying vec3 world;
varying float up;
varying float elevation;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
	elevation = VERTEX.y;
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

void fragment() {
	vec2 p = world.xz + world.y * vec2(0.87, 0.59);
	float strata = texture(patina, p * 0.012).r - 0.49;
	vec3 silt = texture(patina, p.yx * 0.062).rgb - vec3(0.49, 0.34, 0.45);
	vec3 grit = texture(patina, p * 0.31).rgb - vec3(0.49, 0.34, 0.45);
	vec3 grain = texture(patina, (p + silt.rb * 0.012) * 1.15).rgb - vec3(0.49, 0.34, 0.45);
	float chip = grit.r * 0.52 + grain.g * 0.64 + grain.r * 0.46;
	float veins = silt.r + strata * 0.72 + chip * 0.55;
	float snow = 0.0;
	float relief_height = silt.r * 0.028 + grit.r * 0.012 + grain.r * 0.004;
	vec3 base;
	float wet;
	if (stone || elevation > 0.5) {
		float cracks = smoothstep(0.09, 0.19, abs(silt.b + grain.g * 0.33));
		base = vec3(0.275, 0.28, 0.285) * (0.95 - cracks * 0.53 + chip + strata);
		snow = smoothstep(0.64, 0.89, up + veins * 0.8 + world.y * 0.006);
		wet = (1.0 - snow) * 0.63;
		if (stone) {
			base *= mix(0.28, 1.0, smoothstep(-0.1, 0.52, elevation));
		}
	} else {
		base = mix(vec3(0.121, 0.102, 0.087), vec3(0.333, 0.263, 0.19), smoothstep(-0.19, 0.14, veins));
		float moss = smoothstep(0.046, 0.208, silt.b + strata * 0.56 + grit.g * 0.68);
		base = mix(base, vec3(0.171, 0.213, 0.125), moss);
		base *= (0.9 + chip * 1.29 + grain.b * 0.59) * (1.0 - UV.y * 0.79);
		wet = smoothstep(0.169, 0.219, -strata - silt.r * 0.53 - grit.r * 0.22 - chip * 0.09);
		float crossing = abs(UV.x + 0.44 * silt.r + 0.23 * strata);
		float track = (1.0 - smoothstep(1.26, 2.15, crossing + veins * 0.73)) * (1.0 - smoothstep(0.0, 4.0, world.z));
		float rut = (1.0 - smoothstep(0.05, 0.21, abs(crossing - 0.78))) * track;
		base = mix(base, vec3(0.37,0.284,0.185) * (1.03 + chip + silt.g - rut * 0.37), track);
		wet = max(wet, rut*0.91);
		relief_height -= rut * 0.048;
		relief_height *= 1.0 - wet * 0.96;
		float reflected = pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 3.0);
		EMISSION = vec3(0.21, 0.284, 0.32) * wet * (0.045 + reflected * 0.62) * (1.0 - UV.y);
	}
	vec3 frost = vec3(0.69, 0.715, 0.73) * (0.88 + chip * 0.8 + grit.b * 0.32);
	ALBEDO = mix(base, frost, snow) * (1.0 - wet * 0.24);
	ROUGHNESS = mix(0.88, 0.19, wet);
	NORMAL = relief(VERTEX, NORMAL, relief_height);
}
