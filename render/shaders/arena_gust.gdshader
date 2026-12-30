shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// Snow in the air of the white road. Between gusts it comes down; in one it goes past, long and level.
// Every flake lives its looping life in here. INSTANCE_CUSTOM: x phase, y how fast, z size, w how high.
uniform float blow : hint_range(0.0, 1.0) = 0.0;
uniform float gone = 0.0;            // how far the wind has carried everything so far, in metres
uniform vec2 room = vec2(60.0, 34.0);
uniform vec3 sky_light : source_color = vec3(1.0);

varying flat float seen;

void vertex() {
	vec4 i = INSTANCE_CUSTOM;
	vec3 at = MODEL_MATRIX[3].xyz;
	float down = fract(TIME * 0.10 * i.y + i.x);
	at.x = mod(at.x - gone * (0.7 + 0.6 * i.y) + sin(TIME + i.x * 40.0) * 0.4 * (1.0 - blow), room.x) - 14.0;
	at.y = mix((1.0 - down) * 10.0, i.w * 5.0 + 0.2 + sin(TIME * 5.0 + i.x * 30.0) * 0.25, blow);
	float wide = mix(1.0, 13.0 * i.y, blow);
	seen = step(i.x * 0.999, mix(0.45, 1.0, blow)) * mix(0.9, 0.62, blow);
	vec2 q = VERTEX.xy * i.z * vec2(wide, 1.0);
	q.y += q.x * -0.10 * blow;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at + INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	ALBEDO = sky_light;
	ALPHA = seen * smoothstep(1.0, 0.45, length(p));
}
