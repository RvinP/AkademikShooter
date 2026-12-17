shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float heat = 0.0;
varying vec3 skin;

void vertex() {
	skin = VERTEX;
	VERTEX.xy *= 1.0 + 0.32 * heat * COLOR.a;
}

void fragment() {
	vec2 uv = vec2(skin.x + 0.49 * skin.y, skin.z - 0.73 * skin.y);
	float blotch = texture(grain, uv * 0.24).r;
	float tendon = texture(grain, uv * vec2(0.7, 0.26) + blotch * 0.05).r;
	float pores = texture(grain, uv * 4.8).r;
	float veins = 1.0 - smoothstep(0.005, 0.032, abs(tendon - 0.41));
	float pleat = sin(127.0 * skin.z + 11.0 * blotch + 3.0 * tendon);
	float relief = 0.004 * pores + 0.002 * pleat - 0.002 * veins;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	vec3 slope = (dFdx(relief) * a + dFdy(relief) * b) * sign(det) / max(abs(det), 0.0000001);
	NORMAL = normalize(NORMAL - 0.63 * slope);
	vec3 tint = COLOR.rgb * (0.32 + 0.91 * blotch + 0.48 * pores + 0.08 * pleat);
	ALBEDO = tint * (vec3(1.0) - veins * vec3(0.16, 0.41, 0.34));
	ROUGHNESS = clamp(0.22 + 0.4 * pores - 0.08 * pleat, 0.22, 0.64);
	SPECULAR = 0.31;
	EMISSION = tint * COLOR.a * 0.45 + vec3(1.5, 0.41, 0.05) * heat * COLOR.a;
}
