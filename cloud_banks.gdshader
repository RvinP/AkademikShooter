shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never;

#include "res://cloud_air.gdshaderinc"

varying vec3 sight;
varying vec2 drift;
varying vec2 sunlight;
varying float altitude;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	sight = center - CAMERA_POSITION_WORLD;
	vec3 right = normalize(cross(sight, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(right, normalize(sight));
	vec3 offset = right * VERTEX.x * length(MODEL_MATRIX[0].xyz) + up * VERTEX.y * length(MODEL_MATRIX[1].xyz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(center + offset, 1.0);
	altitude = center.y + offset.y;
	drift = center.xz * 0.008 - TIME * vec2(0.0011, 0.00029);
	sunlight = vec2(dot(right, STORM_LIGHT), dot(up, STORM_LIGHT) + 0.52);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	vec2 uv = drift + p * vec2(0.205, 0.133);
	float curls = texture(fleece, uv).r - 0.5;
	float mist = texture(fleece, uv * 3.8).r - 0.5;
	float edge = length(p) - curls * 0.39 - mist * 0.13;
	float facing = dot(p, sunlight);
	float warm = smoothstep(-0.38, 0.95, dot(normalize(sight), STORM_LIGHT));
	float sunward = smoothstep(-0.54, 0.68, facing + 0.39 * p.y + curls * 0.82 + mist * 0.33);
	vec3 shade = mix(vec3(0.59, 0.031, 0.082), vec3(0.049, 0.019, 0.095), smoothstep(-13.0, 26.0, altitude));
	vec3 lit = mix(vec3(0.13, 0.109, 0.28), vec3(0.25, 0.35, 0.64), warm);
	vec3 body = mix(shade, lit, sunward);
	float rim = smoothstep(0.54, 0.79, edge) * smoothstep(-0.34, 0.37, facing);
	ALBEDO = mix(body, vec3(0.39, 0.62, 1.0), rim);
	float opacity = (1.0 - smoothstep(0.68, 0.872, edge)) * smoothstep(-0.78, -0.27, p.y);
	ALPHA = opacity * smoothstep(-17.0, -4.0, altitude) * (1.0 - smoothstep(0.94, 1.0, length(p)));
}
