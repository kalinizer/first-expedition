shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

// Soft light around flames and windows. Cheaper than screen glow and it never touches the interface.
// INSTANCE_CUSTOM: x = flicker phase, y = 1 when it also shows by day, z = size.
uniform float night : hint_range(0.0, 1.0) = 0.0;
varying flat vec3 tint;

void vertex() {
	float flicker = 0.92 + 0.08 * sin(TIME * 11.0 + INSTANCE_CUSTOM.x * 40.0) * sin(TIME * 7.3 + INSTANCE_CUSTOM.x * 13.0);
	tint = pow(COLOR.rgb, vec3(2.2)) * flicker * mix(INSTANCE_CUSTOM.y * 0.35, 1.0, night);
	vec3 p = INV_VIEW_MATRIX[2].xyz * 0.8;
	VERTEX = p + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * INSTANCE_CUSTOM.z;
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	// Stepped, so it belongs with the pixels
	float a = floor(clamp(1.0 - d, 0.0, 1.0) * 14.0) / 14.0;
	ALBEDO = tint * a * a * a * 0.9;
}
