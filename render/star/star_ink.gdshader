shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
// The ink line of star_fight, as live_ink draws it for everybody else.
#include "res://render/shaders/live_common.gdshaderinc"
#include "star_feel.gdshaderinc"
#include "star_lining.gdshaderinc"
uniform float wide = 0.9;
uniform vec3 dye_dark[8] : source_color;
uniform vec3 hair : source_color = vec3(0.16, 0.15, 0.2);
instance uniform vec4 ring : instance_index(3) = vec4(0.055, 0.043, 0.08, 0.0);
varying flat vec3 line;

void vertex() {
	vec3 what = floor(COLOR.rgb * 16.0);
	bool none = what.b == 2.0 || what.b == 4.0 || what.b == 10.0 || what.b == 12.0 || what.b == 13.0 || what.b == 15.0 || what.b == 3.0;
	line = what.b == 0.0 ? dye_dark[int(what.r)] * 0.35 : what.b == 14.0 ? hair * 0.28 : vec3(0.10, 0.03, 0.035);
	VERTEX = felt(VERTEX, vec3(0.0), 0.0, CUSTOM1.x, what.b);          // the chin goes down with the jaw, and its line with it
	VERTEX = lined(VERTEX, NORMAL, what);
	vec3 n = normalize(upright * (mat3(MODEL_MATRIX) * NORMAL));
	vec4 at = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + vec4(0.0, 0.0, -0.03, 0.0));
	at.xy += normalize(n.xy + vec2(1e-5)) * min(length(n.xy) * 1.6, 1.0) * (wide + ring.a) / 360.0 * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * at.w * vec2(1.0, sign(PROJECTION_MATRIX[1][1]));
	POSITION = none ? vec4(0.0, 0.0, -9.0, 1.0) : at;
}

void fragment() {
	if (mods.y > grain(FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = ring.a > 0.0 ? ring.rgb : line;
}
