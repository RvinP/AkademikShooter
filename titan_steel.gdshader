shader_type spatial;

uniform float charge = 1.0;
varying vec3 millimeters;

void vertex() {
	millimeters = VERTEX;
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.11369, 0.13787));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}

float noise_at(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}

void fragment() {
	vec2 p = millimeters.xy + millimeters.z * vec2(0.41,0.65);
	vec3 dye = COLOR.rgb;
	float rim = 1.0 - clamp(dot(NORMAL,VIEW),0.0,1.0);
	float curvature = length(fwidth(NORMAL));
	float grain = noise_at(p * 0.84);
	if (COLOR.a > 0.75) {
		float hot = pow(1.0-rim,3.0) * (0.25 + 0.4*charge);
		EMISSION = mix(dye,vec3(1.0),hot) * (0.85 + charge*0.47);
		ALBEDO = dye * 0.18;
	} else if (COLOR.a < 0.25) {
		float rib = sin(p.x*3.1)*sin(p.y*3.1);
		vec3 hide = dye*(0.62+grain*0.5+rib*0.07+rim*0.25);
		ALBEDO = hide;
		EMISSION = hide*0.2;
		ROUGHNESS = 0.7 + 0.24*grain;
	} else {
		float oil = noise_at(p/24.0)*0.55 + noise_at(p/5.5)*0.45;
		float cut = noise_at(vec2(p.x*0.057,(p.y-0.38*p.x)*1.5));
		float score = smoothstep(0.84,0.98,cut);
		float bare = smoothstep(0.022,0.19,curvature) * smoothstep(0.36,0.7,grain+oil*0.22);
		float rust = smoothstep(0.68,0.9,oil*0.75 + grain*0.25);
		vec3 coat = mix(dye,vec3(0.48,0.24,0.105),rust);
		coat *= 1.16-0.52*oil + 0.16*(grain+cut-1.0);
		coat = mix(coat,vec3(0.76,0.78,0.77),max(0.65*bare,0.38*score));
		ALBEDO = coat;
		METALLIC = 0.68 - 0.49*rust;
		ROUGHNESS = 0.26+oil*0.28+rust*0.28-bare*0.12;
		EMISSION = coat*(0.22 + 0.35*rim*rim + 0.25*bare);
	}
}
