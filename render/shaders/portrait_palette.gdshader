shader_type canvas_item;
// The same palette lookup for faces in the interface.
uniform sampler2D palette_lut : source_color, filter_nearest, repeat_disable;
uniform float palette_row = 0.0;
uniform float palette_rows = 64.0;
uniform float dim : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 m = texture(TEXTURE, UV);
	if (m.a < 0.5) {
		discard;
	}
	float slot = floor(m.r * 255.0 / 16.0);
	float shade = floor(m.g * 255.0 / 16.0);
	vec3 c;
	if (slot < 0.5 && shade > 10.5) {
		c = shade < 11.5 ? vec3(0.42, 0.05, 0.08) : shade < 12.5 ? vec3(0.72, 0.09, 0.12) : shade < 14.5 ? vec3(0.30, 0.22, 0.15) : vec3(0.96, 0.95, 0.92);
	} else {
		c = texture(palette_lut, vec2((slot + 0.5) / 16.0, (palette_row + 0.5) / palette_rows)).rgb;
		float dark = clamp((8.0 - shade) / 8.0, 0.0, 1.0);
		c *= exp2((shade - 8.0) * 0.17) * (1.0 - dark * vec3(0.10, 0.04, -0.16));
	}
	COLOR = vec4(mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))) * 0.6, dim), 1.0);
}
