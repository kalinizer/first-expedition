shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
// The pale line of live_edge round somebody of star_fight, whose vertex colours say other things.
#include "res://render/shaders/live_common.gdshaderinc"
uniform float wide = 2.7;
uniform float behind = 0.14;
instance uniform vec4 ring : instance_index(3) = vec4(0.055, 0.043, 0.08, 0.0);
instance uniform vec3 through : instance_index(7) = vec3(0.04, 0.51, 0.93);

void vertex() {
	float how = floor(COLOR.b * 16.0);
	bool none = how == 2.0 || how == 4.0 || how == 10.0 || how == 12.0 || how == 13.0 || how == 15.0;
	vec3 n = normalize(upright * (mat3(MODEL_MATRIX) * NORMAL));
	vec4 at = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + vec4(0.0, 0.0, -behind, 0.0));
	at.xy += normalize(n.xy + vec2(1e-5)) * min(length(n.xy) * 1.6, 1.0) * (wide + ring.a) / 360.0 * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * at.w * vec2(1.0, sign(PROJECTION_MATRIX[1][1]));
	POSITION = none ? vec4(0.0, 0.0, -9.0, 1.0) : at;
}

void fragment() {
	if (mods.y > grain(FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = mix(through, vec3(0.86, 0.80, 0.68), 0.65) * 0.72;
}
