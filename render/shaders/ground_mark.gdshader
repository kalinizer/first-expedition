shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Flat marks on the ground: blob shadows, attack warnings, the flare ring, the portal.
// COLOR = tint. INSTANCE_CUSTOM: x = kind (0 shadow, 1 disc warning, 2 bar warning, 3 ring, 4 portal), y = fill 0..1 (for a ring, where the line starts), z = aspect.
varying flat vec4 info;

void vertex() {
	info = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float a = 0.0;
	// Instance colours arrive as written, in sRGB; the renderer works in linear light
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	if (info.x < 0.5) {
		a = d < 0.92 ? 0.36 : 0.0;
	} else if (info.x < 1.5) {
		a = d > 1.0 ? 0.0 : d > 0.955 ? 0.95 : d < info.y ? 0.42 : 0.16;
	} else if (info.x < 2.5) {
		vec2 e = vec2(1.0 - abs(p.x) , (1.0 - abs(p.y)) / info.z);
		a = min(e.x, e.y) < 0.02 ? 0.95 : UV.x < info.y ? 0.42 : 0.16;
	} else if (info.x < 3.5) {
		a = d > 1.0 ? 0.0 : d > info.y ? 0.9 : 0.03 + 0.10 * smoothstep(0.5, 1.0, d);
	} else {
		float ang = atan(p.y, p.x);
		float swirl = 0.5 + 0.5 * sin(ang * 5.0 + d * 9.0 - TIME * 7.0);
		a = d > 1.0 ? 0.0 : d > 0.9 ? 0.95 : 0.35 + 0.45 * step(0.55, swirl);
	}
	ALBEDO = c;
	ALPHA = a * COLOR.a;
}
