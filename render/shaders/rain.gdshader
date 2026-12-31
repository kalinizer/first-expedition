shader_type spatial;
// Rain over a floor: thin streaks that fall and slant with the wind. One draw call. See render/arena/FloorWeather.gd.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

uniform float fall = 11.0;
uniform float high = 8.0;
uniform float slant = 0.16;
uniform vec4 tone : source_color = vec4(0.78, 0.85, 0.92, 0.55);

void vertex() {
	float at = fract(INSTANCE_CUSTOM.x + TIME * fall / high * (0.85 + 0.3 * INSTANCE_CUSTOM.y));
	vec3 base = MODEL_MATRIX[3].xyz + vec3(slant * high * (1.0 - at), high * (1.0 - at), 0.0);
	vec3 along = normalize(vec3(slant, 1.0, 0.0));
	vec3 side = normalize(cross(along, base - CAMERA_POSITION_WORLD));
	vec3 p = base + side * VERTEX.x * 0.034 + along * VERTEX.y * (0.55 + 0.3 * INSTANCE_CUSTOM.y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	ALBEDO = tone.rgb;
	ALPHA = tone.a * smoothstep(0.0, 0.4, UV.y) * smoothstep(1.0, 0.6, UV.y);
}
