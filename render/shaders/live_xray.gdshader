shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never, depth_test_inverted, blend_mix;
stencil_mode read, write, compare_not_equal, 7;

// Someone hidden behind somebody else still shows, as one flat shape. It draws only where something is in front of them. The whole body
// is given the depth of its foremost part, so nobody is hidden by their own arm.
#include "live_common.gdshaderinc"
instance uniform vec3 through : instance_index(7) = vec3(0.04, 0.51, 0.93);
uniform float strength = 0.62;
uniform float reach = 2.0;                               // a step or a lunge carries the chest far out of the middle: with less it would hide itself

void vertex() {
	if (UV2.y > 0.001) {
		VERTEX = hang(VERTEX, NORMAL, UV2.y, mat3(MODEL_MATRIX));
		NORMAL = inverse(mat3(MODEL_MATRIX)) * (leaned * vec3(0.0, 0.5, 0.86));
	}
	vec3 at = mat3(MODEL_MATRIX) * face_of(VERTEX, floor(COLOR.b * 16.0 + 0.5), UV, CUSTOM0.xyz);
	vec4 seen = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + at, 1.0));
	vec3 flat_at = unleaned * at;
	flat_at.z = reach;
	vec4 front = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + leaned * flat_at, 1.0));
	seen.z = front.z / front.w * seen.w;
	POSITION = seen;
}

void fragment() {
	ALBEDO = through;
	ALPHA = strength;
}
