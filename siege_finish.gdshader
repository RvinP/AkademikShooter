shader_type spatial;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;

void fragment() {
	int finish = int(UV2.x + 0.5);
	bool soiled = finish >= 16;
	if (soiled) {
		finish -= 16;
	}
	vec3 base = COLOR.rgb;
	vec3 surface = texture(patina, UV).rgb;
	vec2 pores = texture(patina, UV * 3.73).rg - vec2(0.5, 0.33);
	float stain = surface.r - 0.5;
	float scratch = smoothstep(0.54, 0.84, surface.g);
	float wear = UV2.y * smoothstep(0.18, 0.73, surface.r + pores.r);
	float roughness = 0.73;
	float relief = 0.11;
	base *= 1.0 + 0.42 * stain + 0.28 * pores.r;
	if (finish <= 4) {
		bool brass = finish == 3;
		bool paint = finish == 4;
		float exposed = max(scratch * 0.85, wear * 0.68);
		if (paint) {
			exposed = max(exposed, smoothstep(0.67, 0.73, surface.r + pores.r * 0.54));
		}
		float oxide = smoothstep(0.63, 0.81, surface.r + pores.r * 0.5) * (1.0 - exposed);
		if (finish == 2) {
			oxide *= 0.12;
			float grind = texture(patina, UV.yx * vec2(0.37, 2.5)).g;
			base *= 0.88 + 0.36 * grind;
			vec3 ray = reflect(-VIEW, NORMAL);
			float glint = smoothstep(0.82, 0.98, abs(ray.y + ray.x * 0.3));
			EMISSION = vec3(0.15, 0.19, 0.21) * glint * (0.25 + grind);
		}
		base = mix(base, brass ? vec3(0.95, 0.75, 0.42) : vec3(0.73, 0.75, 0.77), exposed);
		base = mix(base, brass ? vec3(0.18, 0.32, 0.27) : vec3(0.35, 0.19, 0.12), oxide);
		METALLIC = mix(paint ? 0.15 + exposed * 0.6 : 0.64, 0.09, oxide);
		roughness = (finish == 2 ? 0.31 : 0.47) - exposed * 0.18 + oxide * 0.31;
		relief = 0.048 + oxide * 0.23;
	} else if (finish == 6) {
		base *= 1.0 + pores.g * 0.48 + 0.54 * wear + scratch * 0.6;
		roughness = 0.64 - wear * 0.26;
		relief = 0.26;
	} else if (finish == 7) {
		vec2 weave = UV * 91.0;
		vec2 thread = cos(weave * 6.28318) * (1.0 - smoothstep(vec2(0.2), vec2(0.55), fwidth(weave)));
		base *= 1.0 + 0.1 * (thread.x + thread.y) + 0.44 * pores.r;
		roughness = 0.94;
		relief = 0.33;
	} else if (finish == 9) {
		vec3 ray = reflect(-VIEW, NORMAL);
		float facet = abs(ray.y + ray.x * 0.37);
		base = COLOR.rgb * (0.56 + facet) + vec3(0.38, 0.46, 0.48) * smoothstep(0.72, 0.92, facet);
		base += vec3(0.18, 0.12, 0.07) * (1.0 - smoothstep(0.0, 0.12, abs(ray.x - ray.y - 0.17)));
		roughness = 0.14;
		relief = 0.012;
	} else if (finish == 11) {
		EMISSION = COLOR.rgb * 1.65;
	} else if (finish == 12) {
		float grain = texture(patina, UV * vec2(0.48, 3.2)).b;
		base *= 0.69 + grain * 0.74;
		roughness = 0.50;
		relief = 0.17;
	} else if (finish == 13) {
		roughness = 0.18;
		relief = 0.05;
	}
	if (soiled) {
		float clot = surface.b + 0.43 * stain + 0.25 * pores.r;
		float smear = smoothstep(0.58, 0.64, clot);
		base = mix(base, mix(vec3(0.26, 0.004, 0.007), vec3(0.043, 0.001, 0.002), smoothstep(0.60, 0.83, clot)), smear);
		METALLIC *= 1.0 - smear;
		roughness = mix(roughness, 0.17, smear);
		EMISSION *= 1.0 - smear;
	}
	ALBEDO = base;
	ROUGHNESS = clamp(roughness + 0.18 * stain + pores.r * 0.11, 0.1, 1.0);
	NORMAL = normalize(NORMAL + (TANGENT * pores.r + BINORMAL * pores.g) * relief);
}
