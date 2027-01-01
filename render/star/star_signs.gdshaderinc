// What the years, the razor and bad luck leave on a face: see tools/hero/signs.py for the masks and StarLook.signs for who has what.
uniform sampler2D signs : filter_linear_mipmap_anisotropic;
uniform sampler2D signs2 : filter_linear_mipmap_anisotropic;
uniform vec3 beard = vec3(0.0);                          // how much of the whole beard, of what is over the lip, of the chin
uniform vec3 years = vec3(0.0);                          // lines, freckles, a burn
uniform vec3 beard_color : source_color = vec3(0.1, 0.08, 0.08);

vec3 signs_on(vec3 p, vec3 tone_of_skin, vec2 uv) {
	vec3 b = texture(signs, uv).rgb * beard;
	vec3 y = texture(signs2, uv).rgb * years;
	p *= mix(vec3(1.0), vec3(0.58, 0.36, 0.32), y.r);
	p *= mix(vec3(1.0), vec3(0.72, 0.48, 0.34), y.g);
	p *= mix(vec3(1.0), vec3(0.86, 0.50, 0.46), y.b);
	float much = 1.0 - pow(1.0 - clamp(max(b.r, max(b.g, b.b)), 0.0, 1.0), 2.2);          // a dark colour over a light one looks weaker than it is
	return mix(p * tone_of_skin, beard_color, much * 0.96);
}
