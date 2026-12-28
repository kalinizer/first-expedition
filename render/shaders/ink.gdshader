shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// Pen lines round everything solid, drawn once over the finished picture.
// Raw depth runs evenly across any flat surface on the screen, so its second difference is zero on a floor or a wall
// and only stands out where one thing ends in front of another, or where two surfaces meet.
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 pen : source_color = vec3(0.016, 0.012, 0.022);
uniform float strength : hint_range(0.0, 1.0) = 0.85;
uniform float lines = 640.0;          // a line is one part in this many of the picture's height

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float at(vec2 uv) {
	return textureLod(depth, uv, 0.0).r;
}

void fragment() {
	vec2 w = max(vec2(1.0), round(VIEWPORT_SIZE.yy / lines)) / VIEWPORT_SIZE;
	float here = at(SCREEN_UV);
	float across = at(SCREEN_UV + vec2(w.x, 0.0)) + at(SCREEN_UV - vec2(w.x, 0.0)) - 2.0 * here;
	float down = at(SCREEN_UV + vec2(0.0, w.y)) + at(SCREEN_UV - vec2(0.0, w.y)) - 2.0 * here;
	// Negative means the neighbours are further away: this is the near side, where a pen would put the line
	float bend = max(-min(across, down), 0.35 * max(across, down)) / max(here, 0.0001);
	ALBEDO = pen;
	ALPHA = smoothstep(0.004, 0.016, bend) * strength;
}
