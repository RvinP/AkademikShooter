shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform float t;
uniform float dive;
uniform float shock;

float noise(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(0.1031,0.103,0.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 center = uv-0.5;
	float edge = smoothstep(0.045,0.49,dot(center,center));
	float field = floor(t*25.0);
	float jitter = noise(vec2(floor(uv.y*288.0),field))-0.5;
	uv.x += jitter*(0.0007+0.012*shock*shock);
	float foam = 0.0;
	if (dive > 0.0) {
		vec2 p = vec2(UV.x*1.7778,UV.y);
		vec3 mist = texture(patina,p*0.74+vec2(-t*0.029,t*0.29)).rgb;
		float bubbles = texture(patina,p*2.4+vec2(mist.r,t*0.57)).r;
		foam = smoothstep(0.43,1.31,bubbles+mist.b)*dive;
		uv += (mist.rg-vec2(0.5,0.33))*dive*0.17;
	}
	float fringe = 0.0007+edge*0.0016+shock*0.003;
	vec3 film = texture(screen,uv).rgb;
	film.r = mix(film.r,texture(screen,uv-vec2(fringe,0.0)).r,0.61);
	film.b = mix(film.b,texture(screen,uv+vec2(fringe,0.0)).b,0.61);
	film *= 0.96-0.49*edge;
	film = mix(film,vec3(0.37,0.023,0.012),shock*sqrt(edge));
	film = mix(film,vec3(0.013,0.074,0.106),smoothstep(0.22,0.95,dive));
	film = mix(film,vec3(0.61,0.84,0.86),foam*(1.0-0.70*dive));
	float grain = noise(floor(uv*vec2(790.0,480.0))+field*11.3)-0.5;
	film += grain*0.046+jitter*0.01;
	film *= 0.979+0.021*sin(uv.y*1809.557+mod(field,2.0)*3.14159);
	COLOR = vec4(film,1.0);
}
