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
	float warm = smoothstep(-0.7, 0.94, dot(ray, DAWN));
	float puff = billow(UV);
	float slope = puff - billow(UV + DAWN.xz * 0.011);
	float wisp = texture(fleece, UV * 8.0).r - 0.5;
	float lit = smoothstep(-0.06, 1.04, puff * 0.86 + slope * 0.78 + wisp * 0.33);
	vec3 valley = mix(vec3(0.355, 0.56, 0.82), vec3(0.625, 0.593, 0.803), warm);
	vec3 ridge = mix(vec3(0.94, 0.98, 1.0), vec3(1.0, 0.942, 0.814), warm);
	vec3 cloud = mix(valley, ridge, lit);
	float rim = smoothstep(0.09, 0.46, slope + wisp * 0.2);
	cloud = mix(cloud, vec3(1.0, 0.986, 0.894), rim * 0.7);
	ALBEDO = mix(cloud, horizon(ray), smoothstep(54.0, 565.0, length(delta)));
}
