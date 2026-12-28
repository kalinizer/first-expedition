shader_type canvas_item;
// A finished portrait on a screen: with its wall, cut out, on the page for the dead, or only a dark shape.
uniform float cut = 0.0;
uniform float paper = 0.0;
uniform float dim = 0.0;
uniform float forgotten = 0.0;

void fragment() {
	// A forgotten face goes coarse, pales into the page, and loses whole patches.
	vec2 at = forgotten > 0.0 ? (floor(UV / (0.02 * forgotten)) + 0.5) * (0.02 * forgotten) : UV;
	vec4 c = texture(TEXTURE, at);
	c.rgb = mix(c.rgb, vec3(0.86, 0.80, 0.69), forgotten * 0.55);
	float patch = fract(sin(dot(floor(UV * 22.0), vec2(12.9898, 78.233))) * 43758.5453);
	float edge = smoothstep(0.0, 0.10, UV.x) * smoothstep(0.0, 0.10, 1.0 - UV.x) * smoothstep(0.0, 0.08, UV.y) * smoothstep(0.0, 0.16, 1.0 - UV.y);
	float a = mix(mix(1.0, c.a, cut), edge, paper);
	vec3 shape = vec3(0.11, 0.09, 0.10) + vec3(0.05) * dot(c.rgb, vec3(0.333));
	if (patch < forgotten * 0.6) {
		a *= 0.12;
	}
	COLOR = vec4(mix(c.rgb, shape, dim), a) * COLOR;
}
