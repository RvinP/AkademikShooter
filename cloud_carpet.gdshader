shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

#include "res://cloud_air.gdshaderinc"

varying vec3 world;

float billow(vec2 p) {
	float bank = textureLod(fleece, p, 0.0).r;
	float tuft = textureLod(fleece, p * 2.73, 0.0).r;
	return sqrt(smoothstep(0.26, 0.78, bank * 0.76 + tuft * 0.24));
}

void vertex() {
	vec2 edge = UV * 2.0 - 1.0;
	VERTEX.xz *= 0.15 + 0.85 * edge * edge;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	UV = (world.xz - TIME * vec2(0.87, 0.24)) * 0.0026;
	VERTEX.y = 11.0 * (billow(UV) - 0.63);
	world.y += VERTEX.y;
}

void fragment() {
	vec3 delta = world - CAMERA_POSITION_WORLD;
	vec3 ray = normalize(delta);
	float warm = smoothstep(-0.7, 0.94, dot(ray, STORM_LIGHT));
	float puff = billow(UV);
	float slope = puff - billow(UV + STORM_LIGHT.xz * 0.011);
	float wisp = texture(fleece, UV * 8.0).r - 0.5;
	float lit = smoothstep(0.13, 1.04, puff * 0.86 + slope * 0.92 + wisp * 0.33);
	vec3 valley = vec3(0.082, 0.009, 0.083);
	vec3 ridge = mix(vec3(0.77, 0.034, 0.108), vec3(1.0, 0.14, 0.11), warm);
	vec3 cloud = mix(valley, ridge, lit);
	float rim = smoothstep(0.11, 0.49, slope + wisp * 0.2);
	cloud += vec3(0.51, 0.42, 0.16) * rim;
	ALBEDO = mix(cloud, horizon(ray), smoothstep(108.0, 565.0, length(delta)));
}
