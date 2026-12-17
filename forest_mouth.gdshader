shader_type spatial;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 rock;
varying float up;

void vertex() {
	rock = VERTEX;
	up = NORMAL.y;
}

void fragment() {
	vec2 uv = vec2(rock.x + rock.z * 0.63, rock.y + rock.z * 0.37 - rock.x * 0.16);
	vec3 fault = texture(patina, uv * vec2(0.048, 0.13)).rgb;
	vec3 vein = texture(patina, uv * vec2(0.17, 0.48) + fault.rb * 0.057).rgb;
	vec3 grit = texture(patina, uv * 1.65).rgb;
	float seam = smoothstep(0.055, 0.068, abs(vein.b - 0.46 + (grit.g - 0.35) * 0.19));
	float layer = fault.r * 0.71 + vein.r * 0.29 + UV.y * 0.09;
	vec3 shale = mix(vec3(0.082, 0.096, 0.117), vec3(0.36, 0.33, 0.29), smoothstep(0.28, 0.68, layer));
	float moss = smoothstep(0.36, 0.92, up + (fault.b - 0.45) * 2.4) * (1.0 - UV.x);
	shale = mix(shale, vec3(0.17, 0.22, 0.12), moss);
	float daylight = 1.0 - UV.x * (1.0 - smoothstep(-8.5, 5.2, rock.z));
	ALBEDO = shale * (grit.r + 0.51) * (0.54 + 0.46 * seam) * (0.045 + 0.955 * daylight);
	SPECULAR = 0.36 * daylight;
	ROUGHNESS = 0.48 + 0.38 * seam;
	float h = vein.r * 0.037 + grit.r * 0.007 + seam * 0.009;
	vec3 r = cross(dFdy(VERTEX), NORMAL);
	vec3 s = cross(NORMAL, dFdx(VERTEX));
	float det = dot(dFdx(VERTEX), r);
	NORMAL = normalize(NORMAL - (dFdx(h) * r + dFdy(h) * s) * sign(det) / max(0.000001, abs(det)));
}
