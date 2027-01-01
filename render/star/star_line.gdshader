shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// A thin line around everything, in a darker tone of what it goes round.
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform vec3 color : source_color = vec3(0.18, 0.10, 0.10);
uniform float wide = 1.0;
void vertex() {
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODELVIEW_MATRIX) * NORMAL);
	float far = PROJECTION_MATRIX[3][3] > 0.5 ? 1.0 / PROJECTION_MATRIX[1][1] * 1.8 : -v.z;
	v.xy += n.xy * 0.00075 * wide * clamp(far, 0.5, 6.0) * COLOR.a;
	v.z -= 0.0008;
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}
void fragment() { ALBEDO = color; }
