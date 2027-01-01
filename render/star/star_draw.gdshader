shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
// What is drawn onto a face: lashes, the line of the lid, brows.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 color : source_color = vec3(0.05, 0.04, 0.06);
uniform float near = 0.0;
instance uniform vec4 mods = vec4(0.0, 0.0, 0.0, 1.0);
void fragment() {
	vec4 p = texture(paint, UV);
	ALBEDO = color * mix(0.7, 1.5, p.r) + vec3(mods.x);
	ALPHA = p.a;
}
