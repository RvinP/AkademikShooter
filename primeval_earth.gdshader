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
	float snow = smoothstep(0.115, 0.235, veins + grit.g * 0.58);
	float relief_height = silt.r * 0.028 + grit.r * 0.012 + grain.r * 0.004;
	vec3 base;
	float wet;
	if (stone || UV.x > 0.5) {
		float cracks = smoothstep(0.09, 0.19, abs(silt.b + grain.g * 0.33));
		base = vec3(0.275, 0.28, 0.285) * (0.95 - cracks * 0.53 + chip + strata);
		snow = smoothstep(0.64, 0.89, up + veins * 0.8 + world.y * 0.006);
		wet = (1.0 - snow) * 0.63;
		if (stone) {
			base *= mix(0.28, 1.0, smoothstep(-0.1, 0.52, elevation));
		}
	} else {
		base = mix(vec3(0.137, 0.123, 0.111), vec3(0.355, 0.327, 0.293), smoothstep(-0.19, 0.14, veins));
		base *= 0.9 + chip * 1.29 + grain.b * 0.59;
		wet = smoothstep(0.169, 0.219, -strata - silt.r * 0.53 - grit.r * 0.22 - chip * 0.09);
		relief_height *= 1.0 - wet * 0.96;
		float reflected = pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 3.0);
		EMISSION = vec3(0.52, 0.58, 0.63) * wet * (0.09 + reflected * 0.79);
	}
	vec3 frost = vec3(0.69, 0.715, 0.73) * (0.88 + chip * 0.8 + grit.b * 0.32);
	ALBEDO = mix(base, frost, snow) * (1.0 - wet * 0.24);
	ROUGHNESS = mix(0.88, 0.19, wet);
	NORMAL = relief(VERTEX, NORMAL, relief_height);
}
