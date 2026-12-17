shader_type spatial;
render_mode cull_disabled;

#include "res://hunter_skin.gdshaderinc"

uniform float clan;
varying vec3 skin;
varying flat vec4 state;

void vertex() {
	skin = VERTEX;
	state = INSTANCE_CUSTOM;
	VERTEX *= 1.0 - state.g;
}

void fragment() {
	float seed = state.x * 17.0;
	vec3 tint = OUTPUT_IS_SRGB ? sqrt(COLOR.rgb) : COLOR.rgb;
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	if (UV.x > 9.5) {
		float relief;
		ALBEDO = face(UV, tint, seed, clan, 0.0, relief);
		NORMAL = grain_normal(NORMAL, VERTEX, relief);
		EMISSION = ALBEDO * (0.25 + 0.38 * rim);
		ROUGHNESS = 0.63;
	} else if (UV.x > 7.0) {
		vec3 glint;
		ALBEDO = eye(UV, seed, glint);
		EMISSION = ALBEDO * 0.25 + glint;
		ROUGHNESS = 0.16;
	} else if (UV.x > 5.2) {
		ALBEDO = hair(UV, tint, seed);
		EMISSION = ALBEDO * (0.19 + 0.44 * rim);
		ROUGHNESS = 0.8;
	} else {
		vec2 uv = vec2(skin.x+skin.z*0.62,skin.y-skin.z*0.7);
		float ash = texture(mottling,uv*1.37).r;
		float grit = texture(mottling,uv*vec2(12.,4.7)).r;
		float pits = texture(mottling,uv*35.).r;
		NORMAL = grain_normal(NORMAL, VERTEX, grit * 0.002 + pits * 0.0007);
		vec3 hide = COLOR.rgb * (0.32 + 0.63*ash + 0.63*grit + 0.29*pits);
		hide *= 0.9 + 0.22*cos(6.283*state.x + vec3(0.,2.1,4.2));
		float wound = floor(round(state.b*1024.)/4.);
		float blood = 0.;
		if (wound > 0. && wound < 256.) {
			vec2 center = (vec2(mod(wound-1.,16.),floor((wound-1.)/16.))+0.5)/vec2(16.,8.);
			vec2 delta = vec2(0.5+atan(skin.x,skin.z)/6.283185,1.-(skin.y-0.56)/1.07)-center;
			delta.x -= round(delta.x);
			blood = 1.-smoothstep(0.045,0.15,length(delta)+0.085*(grit-0.5));
		}
		float paint = step(0.11, COLOR.r-COLOR.g);
		ALBEDO = mix(hide,vec3(0.24,0.003,0.002),blood);
		ROUGHNESS = 0.86-0.15*grit-0.46*blood;
		EMISSION = hide*(0.28+0.21*paint+0.6*rim);
	}
}
