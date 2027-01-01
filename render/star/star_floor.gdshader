shader_type spatial;
render_mode blend_mix, specular_disabled, shadows_disabled;
// The floor of the room: dark stone with the ring of the expedition cut into it.
uniform vec3 glow : source_color = vec3(0.35, 0.85, 1.0);

float line(float d, float w) { return 1.0 - smoothstep(w, w + fwidth(d) * 1.5, abs(d)); }

void fragment() {
	vec2 p = (UV - 0.5) * 5.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float seg = abs(fract(a / TAU * 4.0) - 0.5);
	float cut = line(r - 0.92, 0.012) * step(seg, 0.44) + line(r - 1.02, 0.005) + line(r - 0.62, 0.004);
	float tick = line(fract(a / TAU * 48.0) - 0.5, 0.05) * step(0.94, r) * step(r, 1.0);
	float shade = smoothstep(0.55, 0.05, length(p * vec2(1.0, 1.25)));
	vec3 stone = mix(vec3(0.004, 0.0045, 0.007), vec3(0.016, 0.017, 0.026), smoothstep(2.3, 0.2, r));
	ALBEDO = vec3(0.0);
	EMISSION = stone * (1.0 - 0.75 * shade) + glow * (cut * 0.38 + tick * 0.2) + glow * 0.05 * exp(-abs(r - 0.92) * 9.0);
	ALPHA = smoothstep(2.45, 1.1, r);
}
