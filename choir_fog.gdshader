shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

void fragment() {
	vec2 p = UV*2.0-1.0;
	float wave = 0.05*sin(11.0*p.x+TIME*0.67)+0.03*cos(22.0*p.x-TIME*0.4);
	float mist = (1.0-smoothstep(0.16,0.91,abs(p.x)))*(1.0-smoothstep(0.19,0.85,abs(p.y+wave)));
	ALBEDO = vec3(1.4,0.051,0.011);
	ALPHA = mist*0.74;
}
