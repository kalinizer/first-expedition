shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
stencil_mode read, write, compare_not_equal, 1;

// Lays every sprite of the crowd on the ground along the sunlight, from the same instances the crowd uses.
// The stencil lets each pixel darken once, or a head on a body on a sword would add up to black.
uniform sampler2D sprite_atlas : filter_nearest, repeat_disable;
uniform sampler2D frame_table : filter_nearest, repeat_disable;
uniform vec2 cell_foot = vec2(80.0, 6.0);
uniform float pixels_per_meter = 28.0;
uniform vec2 lean = vec2(0.7, -0.45);       // where the tip of a one metre tall thing falls
uniform float strength = 0.42;
uniform vec3 shade_color : source_color = vec3(0.04, 0.03, 0.09);

#include "sprite_layers.gdshaderinc"

void vertex() {
	vec4 box;
	vec2 tex;
	vec2 at = place_corner(frame_table, INSTANCE_CUSTOM, COLOR, UV, cell_foot, pixels_per_meter, 0.0, box, tex);
	rect = box;
	texel = tex;
	mods = COLOR;
	pick = vec2(0.0, INSTANCE_CUSTOM.w > 50.0 ? 1.0 : 0.0);
	at.y = max(0.0, at.y);
	VERTEX = vec3(at.x + lean.x * at.y, 0.035, lean.y * at.y);
}

void fragment() {
	if (pick.y > 0.5 || mod(mods.b, 8.0) > 3.5 || fetch(sprite_atlas, texel).a < 0.5) {
		discard;
	}
	ALBEDO = shade_color;
	ALPHA = strength;
}
