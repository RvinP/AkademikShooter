shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float presence;
varying vec3 p;

void vertex() {
	p = VERTEX;
	VERTEX.y += 1.8*sin(0.06*p.x-0.035*p.z+1.6*TIME);
}

void fragment() {
	vec2 uv = vec2(p.x+p.z*0.43,p.y+p.z*0.79);
	float stripes = texture(grain,uv*vec2(0.033,0.01)).r;
	float mist = texture(grain,uv*0.005+TIME*0.014).r;
	float rim = 1.0-abs(dot(NORMAL,VIEW));
	float veil = smoothstep(48.,490.,length(VERTEX));
	vec3 flesh = COLOR.rgb*(0.39+stripes*0.92+2.7*COLOR.a);
	ALBEDO = flesh + rim*rim*vec3(0.074,0.018,0.016) + veil*vec3(0.016,0.024,0.036);
	ALPHA = presence*(1.-veil*(0.42+mist*0.44));
}
