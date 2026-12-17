shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float heat;
uniform float blast;
uniform vec3 muzzle;
uniform bool has_vessel = true;
uniform mat4 dial_inverse;
uniform vec2 pointer;
varying vec3 point;

void vertex() {
	if (abs(UV2.x - 7.0) < 0.5) {
		float fold = sin(18.84956*UV.x + 5.0*UV.y) + 0.52*sin(31.41593*UV.x - 8.0*UV.y);
		VERTEX += NORMAL*fold*smoothstep(0.58, 0.9, UV.y)*5.5;
	}
	point = VERTEX;
}

void fragment() {
	int finish = int(UV2.x + 0.5);
	vec3 base = sqrt(COLOR.rgb);
	vec2 uv = vec2(point.x + 0.73*point.z, point.y - 0.48*point.z) / 410.0;
	float tarnish = texture(grain, uv).r - 0.5;
	float pit = texture(grain, uv*6.8).r - 0.5;
	float file = texture(grain, vec2(point.z*0.0016, (point.y + point.x + 0.027*point.z)*0.024)).r - 0.5;
	float grime = 0.82*tarnish + 0.42*pit;
	vec3 n = normalize(NORMAL + vec3(pit, file, 0.0)*0.19);
	vec3 ray = reflect(-VIEW, n);
	float facing = clamp(dot(VIEW, n), 0.0, 1.0);
	float edge = pow(1.0 - facing, 3.0);
	float light = max(0.0, dot(n, vec3(-0.65, 0.72, 0.24)));
	float sky = ray.y + 0.21*ray.x;
	vec3 color;
	if (finish == 9) {
		vec2 face = (dial_inverse*vec4(point, 1.0)).xy;
		float r = length(face);
		vec2 shifted = face - vec2(1.3, -1.7);
		float shadow = length(shifted - pointer*clamp(dot(shifted, pointer), -11.0, 32.0));
		float bevel = smoothstep(26.0, 38.0, length(face - vec2(1.2, -2.0)));
		float red = smoothstep(27.5, 29.5, face.x)*smoothstep(-18.0, -16.0, face.y);
		red *= 1.0 - smoothstep(0.65, 1.55, abs(r - 35.0));
		base = mix(base, vec3(0.53, 0.084, 0.04), red);
		color = base * (0.90 + grime*0.39 - 0.44*bevel - 0.29*(1.0 - smoothstep(0.2, 2.5, shadow)));
		float pane = (face.y - 0.56*face.x - 0.012*r*r)/38.0 + sky*0.4;
		float gleam = smoothstep(0.31, 0.36, pane) - smoothstep(0.38, 0.68, pane);
		float lip = 1.0 - smoothstep(0.1, 1.0, abs(r - 35.9));
		color += vec3(0.68, 0.83, 0.91)*(0.16*gleam + 0.28*lip*smoothstep(-0.4, 0.7, pane));
	} else if (finish == 10) {
		color = base*(0.66 + 0.33*light + 0.18*grime);
	} else if (finish == 11) {
		color = base*(0.82 + 0.30*facing + 0.23*grime + 0.25*heat) + vec3(0.32, 0.23, 0.14)*facing*facing;
	} else if (finish == 8 || finish == 12) {
		float core = facing*facing;
		float reflected = 1.0 - smoothstep(0.01, 0.13, abs(sky - 0.72));
		color = base*(0.20 + core*(0.78 + 0.53*heat) + 0.29*grime);
		color += vec3(0.61, 0.76, 0.84)*(0.48*reflected + 0.53*edge);
		if (finish == 12) {
			color += vec3(0.46, 0.19, 0.025)*core*(0.62 + heat);
			color *= 1.0 - 0.54*smoothstep(36.0, 47.0, abs(point.z + 120.0));
		}
	} else if (finish == 6 || finish == 7) {
		float leather = finish == 6 ? 1.0 : 0.0;
		vec2 weave = uv*952.0;
		vec2 thread = cos(weave)*(1.0 - smoothstep(vec2(0.7), vec2(3.0), fwidth(weave)));
		float scuff = smoothstep(0.14, 0.37, grime + 0.28*file);
		color = base*(0.33 + 0.75*light + 0.83*grime + 0.13*(thread.x + thread.y));
		color += vec3(0.46, 0.37, 0.31)*(edge*0.41 + leather*(scuff*0.30 + pow(light, 9.0)*0.22));
		float grip = 1.0 - smoothstep(48.0, 88.0, length(point.xy));
		color *= 1.0 - 0.52*grip;
	} else {
		bool brass = finish == 3;
		vec3 bare = brass ? vec3(0.95, 0.74, 0.48) : vec3(0.78, 0.83, 0.88);
		vec3 oxide = brass ? vec3(0.095, 0.18, 0.15) : vec3(0.27, 0.13, 0.073);
		float pitting = smoothstep(0.11, 0.35, grime + 0.31*pit);
		float wear = smoothstep(0.19, 0.33, file - 0.53*grime);
		float rough = clamp((finish == 1 ? 0.57 : 0.34) + 0.61*grime + 0.35*pitting - 0.19*wear, 0.15, 0.86);
		base = mix(base, oxide, 0.74*pitting);
		base = mix(base, bare, 0.62*wear);
		float horizon = sky + 0.17*tarnish;
		float cloud = smoothstep(0.28 - 0.36*rough, 0.38 + rough, horizon);
		float streak = 1.0 - smoothstep(0.01, rough*0.46, abs(horizon - 0.72));
		float bounce = 1.0 - smoothstep(0.02, rough*0.62, abs(horizon + 0.24));
		float sun = max(dot(ray, vec3(-0.68, 0.70, 0.21)), 0.0);
		float gloss = 1.0 - rough;
		color = base*(0.22 + 0.45*light + 0.32*grime + 0.27*file);
		color += bare*gloss*(0.34*cloud + 0.48*edge + gloss*0.74*streak);
		color += vec3(1.0, 0.59, 0.28)*gloss*(0.32*bounce + 1.12*pow(sun, 12.0 + 74.0*gloss));
		if (finish == 4) {
			vec2 knurl = vec2(37.699*UV.x + 65.0*UV.y, 37.699*UV.x - 65.0*UV.y);
			color *= 0.83 + 0.23*(sin(knurl.x) + sin(knurl.y));
		}
		float seam = min(abs(point.z + 206.0), abs(point.z + 244.0));
		float joint = 1.0 - smoothstep(0.0, 11.0, seam);
		float rail = 1.0 - smoothstep(1.0, 8.0, abs(abs(point.x) - 18.0));
		rail *= smoothstep(-208.0, -197.0, point.z)*(1.0 - smoothstep(1.0, 8.0, abs(point.y - 54.0)));
		color *= 1.0 - 0.39*max(joint, rail);
	}
	float flare = 1.0 - smoothstep(20.0, 660.0, length(point - muzzle));
	color += vec3(1.0, 0.46, 0.13)*blast*(0.031 + flare*(0.18 + 0.55*light));
	if (has_vessel && finish != 12) {
		float distance_to_glass = length(vec3(point.xy - vec2(-79.0, 3.0), max(0.0, abs(point.z + 120.0) - 48.0)));
		float amber = 1.0 - smoothstep(17.0, 59.0, distance_to_glass);
		color += vec3(1.0, 0.39, 0.074)*amber*amber*(0.12 + 0.23*heat);
	}
	ALBEDO = color;
}
