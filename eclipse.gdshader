shader_type sky;

uniform sampler2D harbor : source_color, repeat_enable, filter_linear;
uniform float azimuth;

void sky() {
    float longitude = atan(EYEDIR.x, -EYEDIR.z) - azimuth;
    float latitude = clamp(SKY_COORDS.y * (16.0 / 9.0), 0.001, 0.999);
    COLOR = texture(harbor, vec2(0.5 + longitude / TAU, latitude)).rgb;
}
