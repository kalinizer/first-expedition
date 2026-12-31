shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The person from the little stage, cut out: colour that no longer carries its own alpha, and that runs on a little past the edge, so that
// a smaller copy of the picture has no dark seam.
uniform sampler2D person : filter_linear, repeat_disable;
uniform vec2 size;

void fragment() {
	vec4 a = texture(person, UV);
	vec4 sum = a * 4.0;
	for (int i = 0; i < 8; i++) {
		float t = float(i) * 0.7854;
		sum += texture(person, UV + vec2(cos(t), sin(t)) * 2.5 / size);
	}
	vec3 c = a.a > 0.5 ? a.rgb / a.a : sum.rgb / max(sum.a, 0.02);
	COLOR = vec4(c, a.a);
}
