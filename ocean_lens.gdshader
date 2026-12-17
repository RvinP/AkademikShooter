shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform float t;
uniform float dive;
uniform float shock;
uniform float dread;

float noise(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.103, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 center = (uv - 0.5) * vec2(1.7778, 1.0);
	float radius = length(center);
	float edge = smoothstep(0.24, 1.01, radius);
	float outer = smoothstep(0.09, 0.34, radius);
	float stress = dread * outer;
	float field = floor(t * 25.0);
	float line = floor(uv.y * 288.0);
	float jitter = noise(vec2(line, field)) - 0.5;
	float splice = floor(field / 4.0);
	float slip = noise(vec2(splice, 3.0));
	float track = abs(fract(uv.y + noise(vec2(splice, 17.0)) + mod(field, 4.0) * 0.019) - 0.5);
	float tear = 1.0 - smoothstep(0.002, 0.016 + 0.018 * stress, track);
	tear *= smoothstep(0.98 - 0.36 * dread, 1.0, slip) * outer * (0.24 + 0.76 * dread);
	float crawl = noise(vec2(floor(line * 0.14 - field * 0.42), field));
	float sync = smoothstep(0.962, 1.0, uv.y) * crawl;
	uv.x += jitter * (0.00055 + stress * 0.0021 + shock * shock * outer * 0.011 + sync * 0.013);
	uv.x += tear * (0.027 * jitter + 0.021 * (crawl - 0.5));
	float foam = 0.0;
	if (dive > 0.0) {
		vec2 p = vec2(UV.x * 1.7778, UV.y);
		vec3 mist = texture(patina, p * 0.74 + vec2(-t * 0.029, t * 0.29)).rgb;
		float bubbles = texture(patina, p * 2.4 + vec2(mist.r, t * 0.57)).r;
		foam = smoothstep(0.43, 1.31, bubbles + mist.b) * dive;
		uv += (mist.rg - vec2(0.5, 0.33)) * dive * 0.17;
	}
	vec2 fringe = vec2(0.00045 + edge * 0.0016 + stress * 0.0034 + tear * 0.007 + outer * shock * 0.003, 0.0);
	vec3 film = texture(screen, uv).rgb;
	film.r = mix(film.r, texture(screen, uv - fringe).r, 0.61);
	film.b = mix(film.b, texture(screen, uv + fringe).b, 0.61);
	float luma = dot(film, vec3(0.299, 0.587, 0.114));
	film = mix(film, vec3(luma), 0.18 * stress + 0.6 * tear);
	film *= 1.0 + stress * (0.29 * smoothstep(0.08, 0.47, luma) - 0.085);
	film *= 0.98 - edge * (0.48 + 0.16 * dread);
	film = mix(film, vec3(0.37, 0.023, 0.012), shock * sqrt(edge));
	film = mix(film, vec3(0.013, 0.074, 0.106), smoothstep(0.22, 0.95, dive));
	film = mix(film, vec3(0.61, 0.84, 0.86), foam * (1.0 - 0.70 * dive));
	float grain = noise(floor(uv * vec2(790.0, 480.0)) + field * 11.3) - 0.5;
	float static_line = noise(vec2(floor(uv.x * 178.0 - field * 3.2), line + field));
	film += grain * (0.039 + 0.056 * stress) + jitter * (0.009 + 0.018 * stress);
	film += (0.42 * tear + 0.085 * sync) * (static_line * static_line - 0.095);
	film *= 0.975 + 0.025 * sin(uv.y * 1809.557 + mod(field, 2.0) * PI);
	COLOR = vec4(film, 1.0);
}
