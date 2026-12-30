shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Ice on the floor of the Bastion: a frayed edge, cracks in white, and a hard sheen that lies still.
// UV runs over the patch, reach is its radius in metres.
uniform sampler2D noise : filter_linear, repeat_enable;
uniform vec3 deep : source_color = vec3(0.30, 0.48, 0.62);
uniform vec3 shine : source_color = vec3(0.86, 0.95, 1.0);
uniform float reach = 2.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 at = floor(world.xz * 25.0) / 25.0;
	float edge = texture(noise, at * 0.11).r - 0.5;
	float d = length(p) + edge * 0.34;
	float a = 1.0 - step(0.93, d);
	float rim = step(0.90, d) * a;
	float n = texture(noise, at * 0.05 + 0.37).a;
	float m = texture(noise, at * 0.13 + 0.71).r;
	float crack = 1.0 - smoothstep(0.0, 0.016, abs(n - 0.5)) ;
	crack = max(crack, (1.0 - smoothstep(0.0, 0.022, abs(m - 0.46))) * 0.7);
	float band = step(0.72, fract((at.x + at.y * 0.6) * 0.42 + edge * 0.25)) * step(0.42, m);
	vec3 c = mix(deep, shine, 0.18 + 0.30 * band);
	c = mix(c, shine, max(rim * 0.55, crack * 0.6));
	ALBEDO = c;
	ALPHA = a * (0.62 + 0.3 * max(rim, crack));
}
