shader_type spatial;
render_mode cull_disabled;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform vec3 bloom : source_color;
uniform float age;
uniform float daylight;
varying vec3 rock;

void vertex() {
	rock = VERTEX;
}

void fragment() {
	vec2 uv = rock.xz + rock.y * vec2(0.35, -0.81);
	vec3 silt = texture(patina, uv * 0.045).rgb;
	vec3 flakes = texture(patina, uv * 0.39 + 0.16 * silt.rb).rgb;
	float layer = rock.y * 0.77 + silt.g * 6.1 + 0.41 * flakes.b;
	float plane = 0.5 + 0.5 * sin(layer + cos(2.2 * layer));
	float seam = exp(-12.0 * abs(plane - 0.72));
	vec2 ray = rock.xz - rock.y * vec2(0.41, -0.2);
	vec2 flow = vec2(age * 0.013, -age * 0.016);
	vec2 ripple = texture(patina, ray * 0.071 + flow).rb;
	float wave = texture(patina, ray * 0.044 + ripple * 0.22 - flow).r;
	float caustic = daylight * (0.25 + 0.75 * smoothstep(-85.0, 10.0, rock.y)) * exp(-27.0 * abs(wave - 0.54));
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	float mineral = 0.17 + 0.34 * silt.b + 0.61 * flakes.r + 0.37 * plane;
	vec3 rock_color = COLOR.rgb * mineral;
	ALBEDO = rock_color * (0.63 + caustic);
	ROUGHNESS = 0.46 + 0.4 * flakes.g;
	float pulse = sin(rock.y * 0.18 + silt.r * 3.0 - age) * 0.22 + 0.78;
	EMISSION = rock_color * (0.08 + COLOR.a * pulse * (0.32 + seam + rim)) + bloom * (0.057 * rim + 0.14 * caustic) * mineral;
}
