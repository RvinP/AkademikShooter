shader_type spatial;
render_mode unshaded;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform float t;
varying vec3 local;

void vertex() {
	local = VERTEX;
	float r = length(VERTEX.xy);
	VERTEX += NORMAL*(smoothstep(7.7,10.8,r)*0.36*sin(1.9*r + 0.82*sin(VERTEX.x)));
}

void fragment() {
	vec2 p = local.xy;
	vec3 scales = texture(patina,p*0.082).rgb;
	vec3 grit = texture(patina,p*0.57+scales.gb*0.19).rgb;
	float open = smoothstep(20.24,22.07,t);
	float lid = abs(p.y+0.34*sin(p.x*0.5)+0.13*scales.b) + 0.053*p.x*p.x-5.3*open;
	float crease = lid*2.9 + scales.r*3.1 + 1.65*sin(0.9*p.x+scales.g*3.0);
	float ridges = 0.5 + 0.5*sin(crease);
	vec3 hide = vec3(0.034,0.091,0.097)*(0.29+scales.b+grit.g*0.7)*(0.24+ridges);
	hide += vec3(0.32,0.42,0.44)*pow(ridges,7.0)*grit.b*scales.r;
	hide *= 0.45+smoothstep(-2.0,6.0,p.y);
	vec2 look = vec2(mix(-2.7,0.35,smoothstep(21.86,22.21,t))+0.14*sin(t*1.7),0.17*cos(t));
	vec2 eye = (p-look)/6.7;
	float r = length(eye);
	float a = atan(eye.y,eye.x);
	float rays = texture(patina,vec2(a*0.48,r*0.044)).r;
	float lines = texture(patina,vec2(a*1.6,r*0.14)).g;
	float fibers = 0.5+0.5*cos(187.0*a + 4.0*rays+3.0*sin(48.0*a-r*4.0));
	float ring = smoothstep(0.38,0.58,r)*(1.0-smoothstep(0.69,1.03,r));
	float halo = exp(-abs(r-0.48)*16.0)+exp(-abs(r-0.92)*24.0);
	vec3 iris = mix(vec3(0.08,0.28,0.3),vec3(0.64,0.9,0.78),rays*0.92);
	iris *= (ring+halo)*(.22+lines+fibers*0.27);
	iris += vec3(0.086,0.118,0.112) * (grit.r+scales.b);
	float pupil = length(eye*vec2(1.58-0.19*sin(t*2.5),0.94));
	iris *= smoothstep(0.45,0.49,pupil+0.04*rays);
	iris *= smoothstep(0.0,2.6,-lid);
	vec2 glint = eye-vec2(-0.15,0.26);
	iris += vec3(0.73,0.95,1.0)*exp(-length(glint*vec2(15.0,52.0)))*(0.5+grit.b);
	iris += vec3(0.31,0.48,0.57)*exp(-abs(r-0.62)*35.0)*smoothstep(0.37,0.64,eye.y)*scales.b;
	ALBEDO = mix(iris,hide,smoothstep(-0.26,0.04,lid));
}
