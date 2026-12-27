shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;

// Upright billboards for a whole crowd in one draw call. One instance = one layer of one person.
// INSTANCE_CUSTOM: x = part (row group in the atlas), y = frame, z = palette row, w = layer order.
// COLOR:           r = white flash, g = mirrored (0 or 1), b = fade-out 0..1, a = glow 0..1.

// The atlas holds palette numbers, not colours, so it must NOT be marked source_color: the engine
// would convert it from sRGB to linear and every number would point at the wrong colour.
uniform sampler2D sprite_atlas : filter_nearest, repeat_disable;
uniform sampler2D palette_lut : source_color, filter_nearest, repeat_disable;
uniform vec2 atlas_cells = vec2(42.0, 38.0);
uniform float frames_per_part = 48.0;
uniform float palette_rows = 64.0;
uniform float backward_tilt_rad = 0.0;
// An upright sprite seen from 50 degrees up is squashed to cos(50) = 64% of its height.
// Drawing it taller by the inverse puts the proportions back while the feet and depth stay honest.
uniform float height_stretch = 1.0;

varying flat vec3 pick;      // cell column, cell row, palette row
varying flat vec4 mods;

void vertex() {
	vec3 to_cam = normalize(vec3(INV_VIEW_MATRIX[2].x, 0.0, INV_VIEW_MATRIX[2].z));
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), to_cam));
	vec3 up = vec3(0.0, cos(backward_tilt_rad), 0.0) - to_cam * sin(backward_tilt_rad);
	VERTEX = right * VERTEX.x + up * VERTEX.y * height_stretch + INV_VIEW_MATRIX[2].xyz * INSTANCE_CUSTOM.w * 0.012;
	NORMAL = normalize(to_cam + vec3(0.0, 1.2, 0.0));
	float cell = INSTANCE_CUSTOM.x * frames_per_part + INSTANCE_CUSTOM.y;
	pick = vec3(mod(cell, atlas_cells.x), floor(cell / atlas_cells.x), INSTANCE_CUSTOM.z);
	mods = COLOR;
}

void fragment() {
	vec2 uv = vec2(mods.g > 0.5 ? 1.0 - UV.x : UV.x, UV.y);
	vec4 mask = texture(sprite_atlas, (pick.xy + clamp(uv, 0.001, 0.999)) / atlas_cells);
	// Fading with a dither keeps everything opaque, so nothing needs sorting
	float dither = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy * 0.5), vec2(0.06711056, 0.00583715))));
	if (mask.a < 0.5 || mods.b > dither) {
		discard;
	}
	float slot = floor(mask.r * 255.0 / 16.0);
	vec3 c = texture(palette_lut, vec2((slot + 0.5) / 16.0, (pick.z + 0.5) / palette_rows)).rgb;
	ALBEDO = mix(c, vec3(1.0), mods.r);
	ROUGHNESS = 1.0;
	EMISSION = c * (slot > 14.5 ? 1.6 : 0.10) + vec3(mods.r * 0.5) + c * mods.a;
}
