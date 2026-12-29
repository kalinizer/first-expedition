shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;

// Upright billboards for a whole crowd in one draw call. One instance = one layer of one person.
// What the instance numbers mean is written at the top of sprite_layers.gdshaderinc.

// The atlas holds palette numbers, not colours, so it must NOT be marked source_color: the engine
// would convert it from sRGB to linear and every number would point at the wrong colour.
uniform sampler2D sprite_atlas : filter_nearest, repeat_disable;
uniform sampler2D palette_lut : source_color, filter_nearest, repeat_disable;
uniform sampler2D frame_table : filter_nearest, repeat_disable;
uniform vec2 cell_foot = vec2(80.0, 6.0);
uniform float pixels_per_meter = 28.0;
uniform float palette_rows = 64.0;
uniform float backward_tilt_rad = 0.0;
// An upright sprite seen from 50 degrees up is squashed to cos(50) = 64% of its height.
// Drawing it taller by the inverse puts the proportions back while the feet and depth stay honest.
uniform float height_stretch = 1.0;
uniform float relief : hint_range(0.0, 1.5) = 0.75;      // how much the painted shapes catch real light

// The base sends the lamps its stone is lit with. In the arena, which has real lights, the count stays 0.
const int LAMPS = 28;
uniform vec4 lamp_at[LAMPS];
uniform vec4 lamp_color[LAMPS];
uniform int lamp_count = 0;
varying flat vec3 lamplight;
varying flat vec2 lampside;      // from where most of it comes, as the picture sees it
varying flat float worn;

#include "sprite_layers.gdshaderinc"

varying flat vec3 view_right;
varying flat vec3 view_up;
varying flat vec3 view_front;

void vertex() {
	vec3 to_cam = normalize(vec3(INV_VIEW_MATRIX[2].x, 0.0, INV_VIEW_MATRIX[2].z));
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), to_cam));
	vec3 up = vec3(0.0, cos(backward_tilt_rad), 0.0) - to_cam * sin(backward_tilt_rad);
	bool outline = INSTANCE_CUSTOM.w > 50.0;
	vec4 box;
	vec2 tex;
	vec2 at = place_corner(frame_table, INSTANCE_CUSTOM, COLOR, UV, cell_foot, pixels_per_meter, outline ? 1.0 : 0.0, box, tex);
	rect = box;
	texel = tex;
	mods = COLOR;
	worn = step(255.5, INSTANCE_CUSTOM.z);
	pick = vec2(INSTANCE_CUSTOM.z - worn * 256.0, outline ? 1.0 : 0.0);
	float order = outline ? INSTANCE_CUSTOM.w - 100.0 : INSTANCE_CUSTOM.w;
	VERTEX = right * at.x + up * at.y * height_stretch + INV_VIEW_MATRIX[2].xyz * order * 0.012;
	view_right = mat3(VIEW_MATRIX) * right * (mod(floor(COLOR.g + 0.5), 2.0) > 0.5 ? -1.0 : 1.0);
	view_up = mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0);
	view_front = mat3(VIEW_MATRIX) * normalize(to_cam + vec3(0.0, 0.8, 0.0));
	NORMAL = normalize(to_cam + vec3(0.0, 0.8, 0.0));
	lamplight = vec3(0.0);
	lampside = vec2(0.0);
	if (!IN_SHADOW_PASS) {
		vec3 chest = MODEL_MATRIX[3].xyz + vec3(0.0, 1.2, 0.0);
		for (int i = 0; i < lamp_count; i++) {
			vec3 d = lamp_at[i].xyz - chest;
			float q = dot(d, d) / (lamp_at[i].w * lamp_at[i].w);
			if (q < 1.0) {
				float near = (1.0 - q) * (1.0 - q);
				lamplight += lamp_color[i].rgb * near;
				lampside += vec2(dot(d, right) * (mod(floor(COLOR.g + 0.5), 2.0) > 0.5 ? -1.0 : 1.0), d.y) / max(length(d), 0.1) * near;
			}
		}
		lamplight = min(lamplight * 0.75, vec3(1.3));      // a face beside a forge is lit, not burnt out
	}
}

void fragment() {
	if (pick.y > 0.5) {
		float near = fetch(sprite_atlas, texel).a + fetch(sprite_atlas, texel + vec2(1.0, 0.0)).a + fetch(sprite_atlas, texel - vec2(1.0, 0.0)).a
			+ fetch(sprite_atlas, texel + vec2(0.0, 1.0)).a + fetch(sprite_atlas, texel - vec2(0.0, 1.0)).a;
		if (near < 0.5) {
			discard;
		}
		ALBEDO = vec3(0.0);
		EMISSION = mods.rgb;
	} else {
		float glow = mods.a;
		float light = floor(mods.b / 8.0) / 8.0;
		float fade = mod(mods.b, 8.0) / 7.0;
		if (fade > grain(FRAGCOORD.xy)) {      // fading with a dither keeps everything opaque, so nothing needs sorting
			discard;
		}
		vec4 m = fetch(sprite_atlas, texel);
		vec3 c;
		vec2 wide = fwidth(texel);
		if (max(wide.x, wide.y) > 1.25) {
			// Smaller than one screen pixel per sprite pixel: average four, or faces turn to grit
			c = vec3(0.0);
			float n = 0.0;
			vec4 keep = m;
			for (int i = 0; i < 4; i++) {
				vec2 off = vec2(i == 0 || i == 2 ? -0.25 : 0.25, i < 2 ? -0.25 : 0.25) * wide;
				vec4 s = fetch(sprite_atlas, texel + off);
				if (s.a > 0.5) {
					c += paint(palette_lut, s, pick.x, palette_rows);
					n += 1.0;
					keep = s;
				}
			}
			if (n < 1.5) {
				discard;
			}
			c /= n;
			m = keep;
		} else {
			if (m.a < 0.5) {
				discard;
			}
			c = paint(palette_lut, m, pick.x, palette_rows);
		}
		float packed = floor(mods.g / 2.0 + 0.25);
		c *= vec3(mod(packed, 8.0), mod(floor(packed / 8.0), 8.0), floor(packed / 64.0)) / 7.0;
		float bump = floor(m.b * 255.0 + 0.5);
		vec2 slope = (vec2(floor(bump / 16.0), mod(bump, 16.0)) - 7.5) / 7.5 * relief;
		bool shines = floor(m.r * 255.0 / 16.0) > 14.5;
		if (one_byte) {
			// The form is painted in already; near the edge the surface turns away, so real light still finds a rim
			slope = vec2(fetch(sprite_atlas, texel - vec2(3.0, 0.0)).a - fetch(sprite_atlas, texel + vec2(3.0, 0.0)).a,
				fetch(sprite_atlas, texel + vec2(0.0, 3.0)).a - fetch(sprite_atlas, texel - vec2(0.0, 3.0)).a) * -0.8 * relief;
			float n = material_of(m);
			shines = n > 40.5 && n < 45.5;
		}
		if (worn > 0.5 && one_byte && steel(material_of(m))) {
			// Kept badly: the shine is gone and the edge is nicked, in the same places on every drawing of the part
			float nick = grain((texel - rect.xy) * 1.3 + 7.0);
			c = mix(c * 0.72, vec3(dot(c, vec3(0.33))) * vec3(0.78, 0.60, 0.46), nick > 0.80 ? 0.75 : 0.25);
		}
		// The side toward the nearest lamps catches a thin line of their colour
		float rim = one_byte ? clamp(dot(slope, lampside) * 1.6, 0.0, 1.0) : 0.0;
		NORMAL = normalize(view_right * slope.x + view_up * slope.y + view_front);
		ALBEDO = mix(c, vec3(1.0), mods.r);
		EMISSION = c * light * (shines ? 1.7 : 0.10) + vec3(mods.r * 0.5) + c * glow + c * lamplight * (1.0 + rim * 1.4);
	}
	ROUGHNESS = 1.0;
}

void light() {
	// Soft wrap so a torch on one side still leaves a readable face, plus a rim when the light is behind
	float facing = dot(NORMAL, LIGHT);
	float soft = clamp(facing * 0.75 + 0.25, 0.0, 1.0);
	float edge = 1.0 - clamp(dot(NORMAL, normalize(view_front)), 0.0, 1.0);
	float rim = smoothstep(0.08, 0.45, edge) * clamp(facing, 0.0, 1.0) * 0.9;
	DIFFUSE_LIGHT += (soft + rim) * ATTENUATION * LIGHT_COLOR / PI;
}
