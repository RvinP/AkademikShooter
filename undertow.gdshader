shader_type canvas_item;
render_mode unshaded;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform float t;
uniform float depth;
uniform float spray;

void fragment() {
	vec2 p = vec2(UV.x*1.7778, UV.y);
	vec3 mist = texture(patina, p*0.74+vec2(-t*0.029,t*0.088)).rgb;
	float column = p.x + 0.31*p.y + 0.06*mist.g;
	float shafts = texture(patina,vec2(column*1.45,t*0.021)).r;
	float light = pow(1.0-UV.y,2.7)*smoothstep(0.27,0.65,shafts);
	float speck = 0.0;
	for(int i=1;i<=3;i++) {
		float f = float(i);
		vec2 q = p*(6.0+f*10.0)+vec2(0.6*sin(t*0.6+f+p.y*2.0), t*(0.51+0.12*f));
		vec2 s = fract(floor(q)*vec2(0.103,0.133));
		float h = fract(127.79*(s.x+0.11)*(s.y+0.19));
		float d = length(fract(q) - 0.17-0.65*vec2(h,fract(h*15.3)));
		speck += step(0.76,h)*(1.0-smoothstep(0.011,0.065,d))*0.49/f;
	}
	float foam = spray + smoothstep(18.5,18.79,t)*(1.0-smoothstep(18.8,20.7,t));
	float bubbles = texture(patina,p*2.4+vec2(mist.r,t*0.19)).r;
	float cover = foam * smoothstep(0.44,1.37,bubbles + mist.b);
	COLOR = vec4(mix(vec3(0.41,0.74,0.78),vec3(0.82,0.9,0.9),cover),depth*(speck+light*0.18)+cover*0.86);
}
