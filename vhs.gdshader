shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float shock = 0.0;
uniform float trance = 0.0;

float noise(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031,0.1099,0.1187));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 center = uv - 0.5;
	float edge = dot(center,center);
	float field = floor(TIME * 25.0);
	float line = floor(uv.y * 288.0);
	float sync = smoothstep(0.94,1.0,uv.y) * noise(vec2(field,line));
	float track = abs(fract(uv.y + TIME * 0.16) - 0.5);
	float flutter = (1.0-smoothstep(0.001,0.019,track)) * smoothstep(0.48,0.93,noise(vec2(floor(TIME*1.9),9.0)));
	float jitter = noise(vec2(line,field)) - 0.5;
	flutter += shock*shock*(1.0+3.0*noise(vec2(floor(line*0.057),field)));
	uv.x += jitter * (0.00076 + flutter * 0.006 + sync * 0.018) + sin(uv.y*40.0+field)*0.00024;
	vec2 bleed = vec2(0.0011 + edge*0.003 + flutter*0.004,0.0);
	vec3 rgb = texture(screen,uv).rgb;
	vec3 early = texture(screen,uv-bleed).rgb;
	vec3 late = texture(screen,uv+bleed).rgb;
	rgb = mix(rgb, vec3(early.r,(early.g+late.g)*0.5,late.b),vec3(0.55,0.15,0.61));
	float luma = dot(rgb,vec3(0.299,0.587,0.114));
	vec3 film = mix(vec3(luma),rgb,0.89);
	float gain = 0.62 + 0.31*smoothstep(0.47,1.0,luma);
	film *= mix(vec3(0.84,0.99,1.08),vec3(1.06,0.98,0.89),smoothstep(0.15,0.82,luma));
	film *= gain * (1.0 - 0.62*smoothstep(0.07,0.55,edge));
	if (trance > 0.0) {
		vec3 silver = mix(vec3(luma),rgb,0.44) * vec3(1.0,1.0,0.98);
		float vignette = 1.0 - 0.94 * smoothstep(0.018,0.25,edge);
		film = mix(film, max(silver*1.04-0.085,vec3(0.0))*vignette, trance);
	}
	float grain = noise(floor(uv*vec2(690.0,480.0))+field*11.3)-0.5;
	film += vec3(0.004,0.008,0.011) + grain*(0.055 + 0.19*flutter + 0.095*trance) + jitter*0.011;
	film += sync * vec3(0.07,0.063,0.061);
	film *= 0.952 + 0.048 * sin(uv.y*1809.557 + mod(field,2.0)*PI);
	film = mix(film,vec3(0.14,0.008,0.006),smoothstep(0.07,0.97,shock)*smoothstep(0.01,0.38,edge));
	COLOR = vec4(film,1.0);
}
