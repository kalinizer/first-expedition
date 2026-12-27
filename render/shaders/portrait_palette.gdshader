shader_type canvas_item;
// The same palette lookup for faces in the interface.
uniform sampler2D palette_lut : source_color, filter_nearest, repeat_disable;
uniform float palette_row = 0.0;
uniform float palette_rows = 64.0;
uniform float dim : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 mask = texture(TEXTURE, UV);
	if (mask.a < 0.5) {
		discard;
	}
	float slot = floor(mask.r * 255.0 / 16.0);
	vec3 c = texture(palette_lut, vec2((slot + 0.5) / 16.0, (palette_row + 0.5) / palette_rows)).rgb;
	COLOR = vec4(mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))) * 0.6, dim), 1.0);
}
