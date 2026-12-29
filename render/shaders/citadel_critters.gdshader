shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;

// Animals and the sails of the mill, all in one draw call. Upright like the people.
// INSTANCE_CUSTOM: the picture in the sheet, x y w h in pixels. COLOR.rgb: the light it stands in.
// COLOR.a: 0 faces right, 1 faces left, 2 turns like a mill.
uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform vec2 sheet_size = vec2(512.0, 224.0);
uniform float pixels_per_meter = 34.0;
uniform float height_stretch = 1.47;
varying vec2 texel;
varying flat vec4 rect;
varying flat vec3 light;

void vertex() {
	rect = INSTANCE_CUSTOM;
	light = COLOR.rgb;
	vec2 q = UV;
	vec2 size = rect.zw / pixels_per_meter;
	vec2 at = vec2((q.x - 0.5) * size.x, (1.0 - q.y) * size.y - 4.0 / pixels_per_meter);
	if (COLOR.a > 1.5) {
		float a = -TIME * 0.55;
		at = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * ((vec2(q.x, 1.0 - q.y) - 0.5) * size);
	} else if (COLOR.a > 0.5) {
		q.x = 1.0 - q.x;
	}
	texel = rect.xy + q * rect.zw;
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	VERTEX = right * at.x + vec3(0.0, at.y * height_stretch, 0.0);
}

void fragment() {
	vec2 p = clamp(texel, rect.xy + 0.01, rect.xy + rect.zw - 0.01);
	vec4 c = texture(sheet, (floor(p) + 0.5) / sheet_size);
	if (c.a < 0.5) {
		discard;
	}
	ALBEDO = c.rgb * light;
}
