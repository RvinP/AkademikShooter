shader_type spatial;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;

void fragment() {
	vec2 uv = UV.yx * vec2(0.13, 1.0);
	vec3 warp = texture(patina, uv).rgb;
	vec3 rind = texture(patina, uv * vec2(1.7, 2.0) + warp.rb * 0.036).rgb;
	vec3 fiber = texture(patina, uv * vec2(4.0, 7.0) + rind.gb * 0.019).rgb;
	float ridge = smoothstep(0.34, 0.57, rind.r * 0.61 + warp.r * 0.39 + (fiber.g - 0.36) * 0.4);
	float lichen = smoothstep(0.49, 0.64, rind.b * 0.64 + fiber.r * 0.36);
	float moss = 1.0 - smoothstep(0.19, 1.6, UV.y + 2.7 * (warp.r - 0.45) + rind.g);
	vec3 wood = mix(vec3(0.083, 0.067, 0.059), vec3(0.297, 0.248, 0.219), ridge);
	wood = mix(wood, vec3(0.395, 0.4, 0.36), lichen * ridge);
	wood = mix(wood, vec3(0.126, 0.165, 0.078), moss);
	ALBEDO = wood * (0.46 + fiber.r) * (0.35 + 0.65 * smoothstep(0.0, 0.64, UV.y));
	ROUGHNESS = 0.61 + ridge * 0.27;
	float height = ridge * 0.017 + fiber.r * 0.006;
	vec3 r = cross(dFdy(VERTEX), NORMAL);
	vec3 s = cross(NORMAL, dFdx(VERTEX));
	float det = dot(dFdx(VERTEX), r);
	NORMAL = normalize(NORMAL - (dFdx(height) * r + dFdy(height) * s) * sign(det) / max(0.000001, abs(det)));
}
