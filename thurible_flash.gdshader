shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;

uniform vec2 target;
uniform float kick;
uniform float turn;
varying vec2 point;

void vertex() {
	point = VERTEX.xy;
}

void fragment() {
	float travel = 1.0 - kick;
	vec2 axis = normalize(target);
	float along = dot(point, axis);
	float across = abs(dot(point, vec2(-axis.y, axis.x)));
	float progress = along / length(target);
	float dash = smoothstep(travel*1.6 - 0.19, travel*1.6 + 0.01, progress) * (1.0 - smoothstep(0.88, 1.0, progress));
	float width = max(fwidth(across), 0.005);
	float trace = 1.0 - smoothstep(0.0, width + 0.009*max(0.0, 1.0 - progress), across);
	trace += 0.25*(1.0 - smoothstep(0.0, 0.034, across));
	vec2 plume = point - target*(0.12 + travel*0.14);
	float radius = length(plume);
	float a = atan(plume.y, plume.x) + turn;
	float fingers = pow(max(0.0, cos(a*5.0 + 1.2*sin(3.0*a))), 5.0);
	float sparks = pow(max(0.0, sin(a*17.0 + cos(11.0*a))), 8.0);
	float flame = radius / (0.115 + 0.21*fingers + 0.061*sparks + 0.028*sin(13.0*a));
	float burn = smoothstep(0.54, 0.92, kick);
	vec3 fire = vec3(1.0, 0.4, 0.063) * (1.0 - smoothstep(0.14, 1.0, flame));
	fire += vec3(1.0, 0.89, 0.49) * (1.0 - smoothstep(0.13, 0.72, flame));
	fire += vec3(0.72, 0.16, 0.027) * exp(-6.3*radius);
	fire += vec3(0.85, 0.37, 0.078)*sparks * smoothstep(0.16, 0.29, radius) * (1.0 - smoothstep(0.29, 0.51, radius));
	ALBEDO = fire*burn + vec3(1.0, 0.77, 0.39)*trace*dash*smoothstep(0.32, 0.53, kick);
	ALPHA = 1.0;
}
