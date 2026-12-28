shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_test_disabled;

// The few marks that may float over a head. INSTANCE_CUSTOM.x = which one, y = size.
uniform sampler2D pips : source_color, filter_nearest, repeat_disable;
uniform float count = 4.0;
varying flat vec2 pick;

void vertex() {
	pick = INSTANCE_CUSTOM.xy;
	VERTEX = (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * INSTANCE_CUSTOM.y;
}

void fragment() {
	vec4 c = texture(pips, vec2((pick.x + clamp(UV.x, 0.01, 0.99)) / count, UV.y));
	if (c.a < 0.5) {
		discard;
	}
	ALBEDO = c.rgb;
}
