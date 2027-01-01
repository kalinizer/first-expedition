shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
stencil_mode read, write, compare_not_equal, 1;

// Lays the body on the ground along the sunlight. The stencil lets each pixel darken once, or an arm before a chest would add up to black.
#include "live_common.gdshaderinc"
uniform vec2 lean = vec2(0.7, -0.45);                    // where the tip of a one metre tall thing falls
uniform float strength = 0.42;
uniform vec3 shade_color : source_color = vec3(0.04, 0.03, 0.09);

void vertex() {
	if (UV2.y > 0.001) {
		VERTEX = hang(VERTEX, NORMAL, UV2.y, mat3(MODEL_MATRIX));
		NORMAL = inverse(mat3(MODEL_MATRIX)) * (leaned * vec3(0.0, 0.5, 0.86));
	}
	vec3 p = unleaned * (mat3(MODEL_MATRIX) * face_of(VERTEX, floor(COLOR.b * 16.0 + 0.5), UV, CUSTOM0.xyz));
	p.y = max(p.y, 0.0);
	vec4 ground = vec4(MODEL_MATRIX[3].xyz + vec3(p.x + lean.x * p.y, 0.035, p.z + lean.y * p.y), 1.0);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * ground);
}

void fragment() {
	if (mods.y > 0.5) {
		discard;
	}
	ALBEDO = shade_color;
	ALPHA = strength;
}
