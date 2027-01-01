shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Banks of mist around the field. COLOR.a says how thick it is at that corner; it always thins to nothing at the edges.
uniform sampler2D noise : filter_linear, repeat_enable;
uniform vec3 tint : source_color = vec3(0.6, 0.65, 0.7);
uniform float density = 0.5;

varying vec3 world;

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec2 p = floor(world.xz * 12.5) / 12.5;
	float a = texture(noise, p * 0.022 + vec2(TIME * 0.006, TIME * 0.002)).a;
	float b = texture(noise, p * 0.048 - vec2(TIME * 0.009, TIME * 0.004)).r;
	float v = clamp(a * 0.75 + b * 0.5 - 0.35, 0.0, 1.0);
	v = floor(v * 6.0 + 0.5) / 6.0;
	ALBEDO = tint;
	ALPHA = clamp(v * COLOR.a * density * 0.62, 0.0, 0.46);      // it lies over people: they may never drown in it
}
