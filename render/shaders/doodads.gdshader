shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;

// Grass, reeds, bones and crows: small upright pictures, all in one draw call.
// INSTANCE_CUSTOM: x = cell, y = how much it bends in the wind, z = mirrored, w = seed.
uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform vec4 area;
uniform vec2 grid = vec2(8.0, 3.0);
uniform float flicker = 1.0;
uniform float height_stretch = 1.47;

uniform sampler2D seen_map : filter_linear, repeat_disable, hint_default_white;
uniform vec4 seen_area = vec4(0.0, 0.0, 1.0, 1.0);
varying flat float k;

varying flat vec4 info;
varying flat vec3 warm;

void vertex() {
	info = INSTANCE_CUSTOM;
	vec3 root = MODEL_MATRIX[3].xyz;
	float sway = sin(TIME * 1.9 + root.x * 0.7 + root.z * 0.4) + 0.4 * sin(TIME * 4.7 + info.w * 20.0);
	VERTEX = vec3(VERTEX.x + sway * 0.055 * info.y * UV.y * 0.0, VERTEX.y * height_stretch, 0.0);
	VERTEX.x += sway * 0.06 * info.y * (1.0 - UV.y);
	NORMAL = normalize(vec3(0.0, 1.0, 0.45));
	k = smoothstep(0.02, 0.85, textureLod(seen_map, (root.xz - seen_area.xy) / seen_area.zw, 0.0).r);
	warm = textureLod(light_map, (root.xz - area.xy) / area.zw, 0.0).rgb;
}

void fragment() {
	vec2 uv = vec2(info.z > 0.5 ? 1.0 - UV.x : UV.x, UV.y);
	vec4 t = texture(sheet, (vec2(mod(info.x, grid.x), floor(info.x / grid.x)) + clamp(uv, 0.001, 0.999)) / grid);
	if (t.a < 0.5) {
		discard;
	}
	ALBEDO = t.rgb * COLOR.rgb * k;
	ROUGHNESS = 1.0;
	EMISSION = t.rgb * warm * flicker * k;
}
