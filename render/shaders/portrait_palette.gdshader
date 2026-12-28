shader_type canvas_item;
// The same palette lookup for faces in the interface. One byte a pixel: 0 is empty, else the material number + 1.
uniform sampler2D palette_lut : source_color, filter_nearest, repeat_disable;
uniform float palette_row = 0.0;
uniform float dim : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float n = floor(texture(TEXTURE, UV).r * 255.0 + 0.5) - 1.0;
	if (n < 0.0) {
		discard;
	}
	vec3 c = texelFetch(palette_lut, ivec2(int(mod(n, 16.0)), int(palette_row) * 3 + int(n / 16.0)), 0).rgb;
	COLOR = vec4(mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))) * 0.6, dim), 1.0);
}
