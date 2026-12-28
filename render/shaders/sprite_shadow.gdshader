shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
stencil_mode read, write, compare_not_equal, 1;

// Lays every sprite of the crowd on the ground along the sunlight, from the same instances the crowd uses.
// The stencil lets each pixel darken once, or a head on a body on a sword would add up to black.
uniform sampler2D sprite_atlas : filter_nearest, repeat_disable;
uniform vec2 atlas_cells = vec2(42.0, 38.0);
uniform float frames_per_part = 48.0;
uniform vec2 lean = vec2(0.7, -0.45);       // where the tip of a one metre tall thing falls
uniform float strength = 0.42;
uniform vec3 color : source_color = vec3(0.04, 0.03, 0.09);

varying flat vec2 pick;
varying flat vec3 mods;

void vertex() {
	float h = max(0.0, VERTEX.y);
	vec3 side = vec3(1.0, 0.0, 0.0);
	VERTEX = side * VERTEX.x + vec3(lean.x, 0.0, lean.y) * h;
	VERTEX.y = 0.035;
	float cell = INSTANCE_CUSTOM.x * frames_per_part + INSTANCE_CUSTOM.y;
	pick = vec2(mod(cell, atlas_cells.x), floor(cell / atlas_cells.x));
	mods = COLOR.rgb;
}

void fragment() {
	vec2 uv = vec2(mods.g > 0.5 ? 1.0 - UV.x : UV.x, UV.y);
	if (texture(sprite_atlas, (pick + clamp(uv, 0.001, 0.999)) / atlas_cells).a < 0.5 || mods.b > 0.5) {
		discard;
	}
	ALBEDO = color;
	ALPHA = strength;
}
