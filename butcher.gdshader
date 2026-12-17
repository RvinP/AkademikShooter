shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float bile;
uniform float glint;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	int layer = int(round(8.0 * COLOR.a));
	vec2 uv = vec2(local.x + 0.73 * local.z, local.y - 0.26 * local.z);
	float blotch = texture(grain, uv * 0.31).r;
	float pore = texture(grain, uv * 4.7).r;
	float crust = texture(grain, uv * 1.65 + blotch * 0.15).r;
	vec3 tint = OUTPUT_IS_SRGB ? sqrt(COLOR.rgb) : COLOR.rgb;
	float blood = 0.0;
	float relief = 0.003 * pore;
	ROUGHNESS = 0.54 + 0.3 * pore;
	SPECULAR = 0.29;
	if (layer == 0) {
		float vein = 1.0 - smoothstep(0.005, 0.032, abs(crust - 0.43));
		float bruise = smoothstep(0.54, 0.82, blotch + pore * 0.14);
		tint *= mix(vec3(1.0), vec3(0.64, 0.27, 0.39), bruise);
		tint *= vec3(1.0) - vein * vec3(0.31, 0.42, 0.23);
		relief += 0.002 * vein - 0.006 * bruise;
		blood = smoothstep(0.76, 0.84, crust * 0.55 + blotch * 0.45 + pore * 0.13);
	} else if (layer == 1) {
		vec2 cloth = local.xy;
		float streak = texture(grain, cloth * vec2(1.7, 0.086) + crust * 0.023).r;
		float bib = 1.0 - smoothstep(0.11, 0.6, abs(cloth.x + 0.14 * sin(5.3 * cloth.y)));
		float spill = blotch * 0.36 + streak * 0.34 + 0.21 * crust + 0.1 * pore;
		spill += 0.15 * bib + 0.14 * smoothstep(0.67, 1.01, cloth.y);
		blood = smoothstep(0.62, 0.68, spill);
		tint *= 0.91 - 0.41 * smoothstep(0.49, 0.62, spill);
		relief += 0.001 * sin(cloth.x * 700.0) * sin(cloth.y * 620.0);
	} else if (layer == 3 || layer == 4) {
		float rust = smoothstep(0.47, 0.69, blotch * 0.45 + crust * 0.38 + pore * 0.29);
		tint = mix(tint, vec3(0.36, 0.096, 0.034), rust);
		METALLIC = 0.77 - 0.64 * rust;
		ROUGHNESS = 0.31 + rust * 0.51;
		relief += 0.008 * rust;
		if (layer == 4) {
			blood = smoothstep(0.53, 0.64, -local.y * 0.89 + 0.44 * blotch + 0.26 * crust);
			EMISSION = vec3(0.64, 0.25, 0.11) * glint * (1.0 - rust);
		}
	} else if (layer == 5) {
		ROUGHNESS = 0.24;
		EMISSION = tint * (0.12 + glint * 0.69);
	} else if (layer == 6) {
		EMISSION = tint * (1.1 + bile * 2.5);
	} else if (layer == 7) {
		blood = 1.0;
	}
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	vec3 slope = (dFdx(relief) * a + dFdy(relief) * b) * sign(det) / max(abs(det), 0.0000001);
	NORMAL = normalize(NORMAL - 0.55 * slope);
	ROUGHNESS = mix(ROUGHNESS, 0.21 + 0.29 * crust, blood);
	tint = mix(tint, vec3(0.43, 0.013, 0.011) * (0.31 + crust), blood);
	ALBEDO = tint * (0.49 + 0.71 * blotch + 0.34 * pore);
	EMISSION += ALBEDO * 0.08;
}
