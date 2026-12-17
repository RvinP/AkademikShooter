shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color;
uniform vec2 target;
uniform float kick;
uniform float turn;
varying vec2 point;

void vertex() {
	point = VERTEX.xy;
}

void fragment() {
	vec2 axis = normalize(target);
	vec2 p = point - target*(0.12 + (1.0 - kick)*0.46);
	float radius = length(p);
	float angle = atan(p.y, p.x) + turn;
	vec2 field = p*0.49 + vec2(turn*0.023, kick);
	float mist = texture(grain, field).r;
	float ember = texture(grain, field*3.4).r;
	float rays = pow(abs(cos(5.0*angle + sin(3.0*angle))), 12.0);
	float plume = 1.0 - smoothstep(0.0, 0.07 + 0.24*mist + 0.17*ember + 0.26*rays*mist, radius);
	float along = dot(point, axis);
	float across = abs(dot(point, vec2(axis.y, -axis.x)));
	float streak = (1.0 - smoothstep(0.0, 0.024, across)) * smoothstep(-0.15, 0.0, along);
	streak *= 1.0 - smoothstep(0.36, 1.0, along / length(target));
	ALBEDO = tint.rgb*(plume + (0.24 + 0.56*mist)*exp(-7.0*radius) + streak) + vec3(1.0 - smoothstep(0.0, 0.07 + 0.10*ember, radius));
	ALPHA = smoothstep(0.32, 0.88, kick);
}
