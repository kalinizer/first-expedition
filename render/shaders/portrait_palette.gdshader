shader_type canvas_item;
// The same palette lookup for faces in the interface. Nine samples a screen pixel, so the art stays crisp at any size, not only at whole ones.
uniform sampler2D palette_lut : source_color, filter_nearest, repeat_disable;
uniform float palette_row = 0.0;
uniform float palette_rows = 64.0;
uniform float dim : hint_range(0.0, 1.0) = 0.0;

const vec3 LINE = vec3(0.102, 0.078, 0.125);

vec3 paint(vec4 m) {
	float slot = floor(m.r * 255.0 / 16.0);
	float shade = floor(m.g * 255.0 / 16.0);
	if (slot < 0.5) {
		if (shade > 10.5) {
			return shade < 11.5 ? vec3(0.42, 0.05, 0.08) : shade < 12.5 ? vec3(0.72, 0.09, 0.12) : shade < 14.5 ? vec3(0.30, 0.22, 0.15) : vec3(0.96, 0.95, 0.92);
		}
		if (shade > 3.5) {
			return LINE * exp2((shade - 8.0) * 0.17);
		}
		return min(texture(palette_lut, vec2(0.5 / 16.0, (palette_row + 0.5) / palette_rows)).rgb * (shade < 1.5 ? 0.56 : shade < 2.5 ? 1.0 : 1.4) + (shade > 2.5 ? 0.06 : 0.0), vec3(1.0));
	}
	vec3 c = texture(palette_lut, vec2((slot + 0.5) / 16.0, (palette_row + 0.5) / palette_rows)).rgb;
	float dark = clamp((8.0 - shade) / 8.0, 0.0, 1.0);
	return min(c * exp2((shade - 8.0) * 0.17) * (1.0 - dark * vec3(0.10, 0.04, -0.16)), vec3(1.0));
}

void fragment() {
	vec2 step_ = fwidth(UV) / 3.0;
	vec3 c = vec3(0.0);
	float n = 0.0;
	for (int i = 0; i < 9; i++) {
		vec4 m = textureLod(TEXTURE, UV + vec2(float(i % 3 - 1), float(i / 3 - 1)) * step_, 0.0);
		if (m.a > 0.5) {
			c += paint(m);
			n += 1.0;
		}
	}
	if (n < 0.5) {
		discard;
	}
	c /= n;
	COLOR = vec4(mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))) * 0.6, dim), n / 9.0 * COLOR.a);
}
