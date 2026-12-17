shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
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
	vec2 field = plume*0.49 + vec2(turn*0.023, travel);
	float billow = texture(grain, field).r;
	float fleck = texture(grain, field*3.4).r;
	float angle = atan(plume.y, plume.x) + turn;
	float sparks = pow(abs(sin(angle*9.0 + 0.72*cos(angle*7.0))), 16.0);
	float flame = radius / (0.064 + 0.27*billow*billow + 0.13*fleck + 0.15*max(along, 0.0));
	float burn = smoothstep(0.54, 0.92, kick);
	vec3 fire = vec3(1.0, 0.4, 0.063) * (1.0 - smoothstep(0.14, 1.0, flame));
	fire += vec3(1.0, 0.89, 0.49) * (1.0 - smoothstep(0.13, 0.72, flame));
	fire += vec3(0.72, 0.16, 0.027) * exp(-6.3*radius);
	fire += vec3(1.0, 0.43, 0.09)*sparks*smoothstep(0.13, 0.2, radius)*(1.0 - smoothstep(0.24, 0.49, radius))*smoothstep(0.48, 0.72, fleck);
	float smoke = smoothstep(0.38, 0.78, billow + 0.19*fleck)*(1.0 - smoothstep(0.07, 0.35, radius));
	ALBEDO = fire*burn + (vec3(1.0, 0.77, 0.39)*trace*dash + vec3(0.21, 0.18, 0.14)*smoke)*smoothstep(0.32, 0.53, kick);
	ALPHA = 1.0;
}
