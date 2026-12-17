shader_type spatial;
render_mode unshaded;

uniform float age;
uniform vec3 across;
varying vec3 rock;
varying float heat;

void vertex() {
	float t = clamp((age - INSTANCE_CUSTOM.x) * 1.17, 0.0, 1.0);
	float side = INSTANCE_CUSTOM.y;
	float seed = INSTANCE_CUSTOM.w;
	float twist = side * (0.25 + 4.0 * t) * (0.5 + seed);
	float c = cos(twist);
	float s = sin(twist);
	rock = VERTEX + seed * 47.0;
	VERTEX.xz *= 0.87 + 0.15 * sin(dot(rock, vec3(3.1, 1.5, 6.7)));
	VERTEX.xy = mat2(vec2(c,s),vec2(-s,c)) * VERTEX.xy;
	vec3 toss = across * side * (4.0 + seed * 7.0) * t;
	toss.y = 4.0 * t * (1.0 - t) * INSTANCE_CUSTOM.z - 4.0 * t * t;
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + VIEW_MATRIX * vec4(toss, 0.0));
	heat = 1.0 - smoothstep(0.1,0.93,t);
}

void fragment() {
	float grain = fract(sin(dot(floor(rock * 60.0), vec3(25.1, 38.9, 18.5))) * 730.51);
	float seam = abs(sin(rock.y * 8.0 + sin(rock.z * 6.0) + rock.x * 2.0 + grain * 0.45));
	float fracture = exp(-12.0 * seam);
	vec3 coal = vec3(0.026,0.016,0.018) + grain * vec3(0.091,0.058,0.035);
	ALBEDO = coal + vec3(1.0,0.29,0.045) * heat * (0.19 + 1.6 * fracture + pow(1.0 - abs(dot(VIEW,NORMAL)),4.0));
}
