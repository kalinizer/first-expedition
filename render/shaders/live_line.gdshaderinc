// A line round a body: the same body, a little larger, seen from inside. Used by live_ink and live_edge: COLOUR is what it is drawn in.
#include "live_common.gdshaderinc"
uniform float wide = 0.9;                                // pixels at 720 lines
uniform float behind = 0.03;                             // metres away from the eye, so that it never lies on the body itself
instance uniform vec4 ring : instance_index(3) = vec4(0.055, 0.043, 0.08, 0.0);   // colour, and how much wider the line is

varying flat float ramp;

void vertex() {
	if (UV2.y > 0.001) {
		VERTEX = hang(VERTEX, NORMAL, UV2.y, mat3(MODEL_MATRIX));
		NORMAL = inverse(mat3(MODEL_MATRIX)) * (leaned * vec3(0.0, 0.5, 0.86));
	}
	float part = floor(COLOR.b * 16.0 + 0.5);
	ramp = floor(COLOR.r * 16.0 + 0.5);
	// Lids, eyes and brows are lines already; a line around them would make a mask of a small face
	bool none = part == 1.0 && ramp < 6.5 || (part > 9.5 && part < 13.5) || part == 5.0 || part == 6.0 || part == 8.0 || COLOR.r * 16.0 < 0.5 || (part == 7.0 && look.y < 0.5);
	vec3 n = normalize(upright * (mat3(MODEL_MATRIX) * NORMAL));
	vec4 at = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + vec4(0.0, 0.0, -behind, 0.0));
	at.xy += normalize(n.xy + vec2(1e-5)) * min(length(n.xy) * 1.6, 1.0) * (wide + ring.a) / 360.0 * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * at.w * vec2(1.0, sign(PROJECTION_MATRIX[1][1]));
	POSITION = none ? vec4(0.0, 0.0, -9.0, 1.0) : at;
}

void fragment() {
	if (mods.y > grain(FRAGCOORD.xy)) {
		discard;
	}
#ifdef OWN_INK
	if (ring.a > 0.0 || ramp < 0.5) {
		ALBEDO = ring.rgb;
	} else {                                              // a line in the darkest of its own colour, not black round everything
		float m = (ramp - 1.0) * 5.0 + 1.0;
		ALBEDO = texelFetch(palette_lut, ivec2(int(mod(m, 16.0)), int(row) * 3 + int(m / 16.0)), 0).rgb * 0.75;
	}
#else
	ALBEDO = COLOUR;
#endif
}
