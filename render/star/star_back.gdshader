shader_type spatial;
render_mode unshaded, shadows_disabled;
// What stands behind: a dark hall lit by what they wear, tall slits of light, and dust drifting up.
uniform vec3 glow : source_color = vec3(0.35, 0.85, 1.0);
uniform vec3 cloth : source_color = vec3(0.17, 0.2, 0.3);

float rnd(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 p = (UV - 0.5) * vec2(22.0, 12.0);
	float halo = exp(-dot(p * vec2(0.30, 0.34), p * vec2(0.30, 0.34)));
	vec3 c = vec3(0.0035, 0.0038, 0.0065) + (cloth * 0.05 + vec3(0.012, 0.013, 0.022)) * halo;
	float x = abs(fract(p.x / 2.6 + 0.5) - 0.5) * 2.6;
	float slit = smoothstep(0.17, 0.0, x - 0.05) * smoothstep(5.0, -1.5, abs(p.y + 0.6)) * 0.022;
	c += mix(vec3(0.5, 0.55, 0.75), glow, 0.35) * slit;
	for (int i = 0; i < 2; i++) {
		vec2 q = p * (1.6 + float(i) * 1.1) + vec2(sin(TIME * 0.1 + float(i)) * 0.4, TIME * (0.10 + 0.05 * float(i)));
		vec2 cell = floor(q);
		vec2 f = fract(q) - 0.5 - (vec2(rnd(cell), rnd(cell + 7.0)) - 0.5) * 0.7;
		c += glow * smoothstep(0.045, 0.0, length(f)) * step(0.72, rnd(cell + 3.0)) * 0.45 * (0.5 + 0.5 * sin(TIME * 1.3 + rnd(cell) * 20.0));
	}
	ALBEDO = c;
}
