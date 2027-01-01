shader_type spatial;
render_mode unshaded, cull_back, depth_prepass_alpha;
// Eyes: 0 the white, 1 the iris, 2 the light in it, 3 the inside of a mouth.
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 color : source_color = vec3(0.45, 0.62, 0.85);
uniform int part = 0;
uniform float dim = 1.0;
instance uniform vec4 mods = vec4(0.0, 0.0, 0.0, 1.0);
void fragment() {
	vec4 p = texture(paint, UV);
	if (part == 1) {
		float v = max(p.r, max(p.g, p.b));
		ALBEDO = color * (0.18 + v * 1.25) + vec3(pow(v, 6.0)) * 0.25;
		ALPHA = p.a;
	} else if (part == 2) {
		ALBEDO = vec3(1.0) * 1.3;
		ALPHA = p.a;
	} else {
		ALBEDO = p.rgb * (part == 0 ? vec3(0.93, 0.93, 0.97) : vec3(1.0)) * dim;
	}
	ALBEDO += vec3(mods.x);
}
