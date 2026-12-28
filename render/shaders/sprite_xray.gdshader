shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, depth_test_inverted, blend_mix;
stencil_mode read, write, compare_not_equal, 7;

// Someone hidden behind somebody else still shows, as one flat shape. It draws only where something is in front of them, and the
// stencil lets each screen pixel through once, so overlapping layers do not add up.

uniform sampler2D sprite_atlas : filter_nearest, repeat_disable;
uniform sampler2D frame_table : filter_nearest, repeat_disable;
uniform vec2 cell_foot = vec2(80.0, 6.0);
uniform float pixels_per_meter = 28.0;
uniform float height_stretch = 1.0;
uniform float strength = 0.62;
uniform float reach = 0.30;       // metres toward the camera, so nobody is hidden by their own sword

#include "sprite_layers.gdshaderinc"

void vertex() {
	vec3 to_cam = normalize(vec3(INV_VIEW_MATRIX[2].x, 0.0, INV_VIEW_MATRIX[2].z));
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), to_cam));
	vec4 box;
	vec2 tex;
	vec2 at = place_corner(frame_table, INSTANCE_CUSTOM, COLOR, UV, cell_foot, pixels_per_meter, 0.0, box, tex);
	rect = box;
	texel = tex;
	mods = COLOR;
	pick = vec2(0.0);
	VERTEX = right * at.x + vec3(0.0, 1.0, 0.0) * at.y * height_stretch + INV_VIEW_MATRIX[2].xyz * reach;
}

void fragment() {
	if (fetch(sprite_atlas, texel).a < 0.5) {
		discard;
	}
	ALBEDO = mods.rgb;
	ALPHA = strength;
}
