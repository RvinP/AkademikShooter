shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float heat;
uniform float blast;
varying vec3 point;

void vertex() {
	point = VERTEX;
}

void fragment() {
	int finish = int(UV2.x + 0.5);
	vec3 base = sqrt(COLOR.rgb);
	vec2 uv = vec2(point.x + 0.73*point.z, point.y - 0.48*point.z) / 179.0;
	float oxide = texture(grain, uv).r;
	float tooth = texture(grain, uv*4.73).r - 0.5;
	float file = texture(grain, vec2(point.z*0.0014, (point.y - point.x)*0.041)).r;
	float grime = oxide - 0.5 + tooth*0.38;
	vec3 n = normalize(NORMAL + vec3(tooth, file - 0.5, 0.0)*0.093);
	vec3 ray = reflect(-VIEW, n);
	float edge = pow(1.0 - clamp(dot(VIEW, n), 0.0, 1.0), 3.0);
	float light = max(0.0, dot(n, vec3(-0.59, 0.76, 0.26)));
	vec3 color;
	if (finish == 11) {
		float wick = 1.0 - abs(dot(VIEW, n));
		color = base * vec3(1.25, 0.85, 0.56) * (1.0 + grime*0.54 + heat*0.48);
		color += vec3(0.54, 0.38, 0.23) * (1.0 - smoothstep(0.1, 0.58, wick));
		color += vec3(0.64, 0.56, 0.32) * smoothstep(0.72, 0.85, wick);
	} else if (finish == 8) {
		float glass = 1.0 - smoothstep(0.0, 0.083, abs(ray.y - ray.x*0.6 - 0.25));
		color = base * (0.91 + 0.21*grime) + vec3(0.12, 0.12, 0.1)*glass;
	} else if (finish == 6 || finish == 7) {
		float seam = smoothstep(0.16, 0.43, grime);
		vec2 weave = uv*347.0;
		vec2 thread = cos(weave)*(1.0 - smoothstep(vec2(0.7), vec2(3.0), fwidth(weave)));
		color = base * (0.57 + 0.78*light + 0.55*grime + 0.09*(thread.x + thread.y));
		color += vec3(0.42, 0.35, 0.31)*(edge*0.65 + seam*0.28 + pow(light, 9.0)*0.27);
	} else {
		bool gilded = finish == 3;
		float worn = smoothstep(0.68, 0.87, file - 0.47*grime);
		vec3 bare = gilded ? vec3(1.0, 0.8, 0.42) : vec3(0.76, 0.79, 0.83);
		vec3 decay = gilded ? vec3(0.12, 0.29, 0.26) : vec3(0.32, 0.15, 0.09);
		base = mix(base, decay, smoothstep(0.24, 0.48, grime)*0.79);
		base = mix(base, bare, worn*0.57);
		float horizon = ray.y + 0.31*ray.x + 0.17*grime;
		float strip = 1.0 - smoothstep(0.016, 0.12, abs(horizon - 0.68));
		float hot = 1.0 - smoothstep(0.02, 0.21, abs(horizon + 0.29));
		float sky = smoothstep(0.32, 0.87, horizon);
		float polish = (finish == 1 ? 0.51 : 0.86) * (1.0 - 0.66*grime);
		color = base * (0.39 + 0.62*light + 0.57*grime);
		color += polish * (bare*(strip*0.57 + 0.37*edge + 0.23*sky) + hot*vec3(0.37, 0.16, 0.044));
	}
	float distance_to_glass = length(vec3(point.xy - vec2(-79.0, 3.0), max(0.0, abs(point.z + 120.0) - 48.0)));
	float amber = 1.0 - smoothstep(17.0, 65.0, distance_to_glass);
	float flare = 1.0 - smoothstep(20.0, 660.0, length(point - vec3(0.0, 0.0, -664.0)));
	color += vec3(1.0, 0.39, 0.074)*(amber*amber*(0.23 + 0.19*heat) + blast*(0.043 + flare*(0.22 + 0.5*light)));
	ALBEDO = color;
}
