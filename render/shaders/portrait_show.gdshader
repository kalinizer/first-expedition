shader_type canvas_item;
// A finished portrait on a screen: with its wall, cut out, on the page for the dead, or only a dark shape.
uniform float cut = 0.0;
uniform float paper = 0.0;
uniform float dim = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float edge = smoothstep(0.0, 0.10, UV.x) * smoothstep(0.0, 0.10, 1.0 - UV.x) * smoothstep(0.0, 0.08, UV.y) * smoothstep(0.0, 0.16, 1.0 - UV.y);
	float a = mix(mix(1.0, c.a, cut), edge, paper);
	vec3 shape = vec3(0.11, 0.09, 0.10) + vec3(0.05) * dot(c.rgb, vec3(0.333));
	COLOR = vec4(mix(c.rgb, shape, dim), a) * COLOR;
}
