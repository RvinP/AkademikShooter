shader_type spatial;
render_mode unshaded, cull_back;
uniform float breath;
varying vec3 surface;
varying float strand;
varying float cry;

float hash(float n) {
	return fract(sin(n * 119.31 + 2.23) * 15713.55);
}

void vertex() {
	float seed = float(INSTANCE_ID)*4.39;
	float pulse = breath*1.45 + seed;
	cry = pow(0.5+0.5*sin(pulse),2.0);
	surface = VERTEX;
	float fall = smoothstep(-0.12,0.94,-VERTEX.y);
	float curl = sin(breath*2.7 + seed + VERTEX.y*6.0);
	strand = hash(floor(UV.x*96.0) + seed);
	float mane = (1.0-smoothstep(0.2,0.81,VERTEX.z))*(0.1+fall*0.49);
	VERTEX.xz *= 1.0 + mane*(0.34+strand+curl*0.23);
	VERTEX.x += fall*(0.14*curl + 0.17*sin(breath + seed));
	VERTEX.y -= fall*(0.43+strand*1.21+0.25*curl);
	VERTEX.z += 0.13*fall*curl;
}

void fragment() {
	vec2 p = surface.xy*vec2(1.0,1.23);
	float az = atan(surface.x,surface.z);
	float silk = az*91.0 + 1.7*sin(az*9.0 + p.y*3.0) + 2.0*p.y;
	float fur = (0.32 + 0.13*sin(silk) + 0.16*cos(2.6*silk))*(0.65+strand);
	float rim = pow(1.0-abs(dot(NORMAL,VIEW)),3.0);
	vec3 color = vec3(0.013,0.012,0.019) + fur*(vec3(0.056,0.081,0.141)*max(p.y,0.0)+vec3(0.48,0.036,0.027)*rim + vec3(0.16,0.018,0.015)*max(0.0,-p.y));
	if (surface.z > 0.2) {
		float mark = length((p-vec2(0.0,0.16))*vec2(1.32,0.91));
		float mask = 1.0-smoothstep(0.52,0.81,mark + 0.096*sin(silk));
		vec2 side = vec2(abs(p.x),p.y);
		vec2 socket = side-vec2(0.204,0.34+side.x*0.18);
		float eye = length(socket*vec2(0.72,1.36));
		float brow = smoothstep(0.12,0.24,eye)*smoothstep(0.02,0.51,p.y+0.3);
		float bridge = exp(-156.0*p.x*p.x-22.0*(p.y-0.22)*(p.y-0.22));
		float bone = exp(-62.0*pow(abs(side.x-0.33),2.0)-93.0*pow(abs(p.y-0.17),2.0));
		float grooves = 0.91 + 0.09*sin(140.0*eye+0.8*sin(64.0*p.y));
		vec3 skin = vec3(0.026,0.022,0.033)+vec3(0.31,0.46,0.69)*(0.72*brow+bridge+bone)*grooves;
		skin *= 1.0-0.96*(1.0-smoothstep(0.012,0.049,length(side-vec2(0.06,0.145))));
		skin += vec3(1.18,1.35,1.6)*(1.0-smoothstep(0.017,0.035,eye));
		color = mix(color,skin,mask);
		vec2 m = vec2(p.x*2.96,(p.y+0.119+cry*0.047+0.55*p.x*p.x)/(0.20+0.125*cry));
		float d = length(m);
		float lip = 1.0-smoothstep(1.03,1.35,d);
		vec3 gums = vec3(0.89,0.088,0.063)*(0.68+0.36*sin(16.0*d)+0.13*sin(118.0*m.x));
		vec3 throat = vec3(0.021,0.002,0.009)+vec3(0.39,0.032,0.045)*smoothstep(0.16,0.77,-m.y);
		float row = m.x*5.2+step(0.0,m.y)*0.47;
		float width = abs(fract(row)-0.5);
		float tip = 0.56 + 0.14*hash(floor(row)) + width*width*0.8 - 0.35*abs(m.x);
		float teeth = smoothstep(tip-0.042,tip+0.023,abs(m.y)) * (1.0-smoothstep(0.83,0.98,d));
		vec3 enamel = vec3(1.39,1.13,0.92)*(1.0-width*0.91);
		vec3 jaw = mix(throat,gums,smoothstep(0.73,0.96,d));
		color = mix(color,mix(jaw,enamel,teeth),lip);
	}
	ALBEDO = color;
}
