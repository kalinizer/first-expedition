// What every solid thing of the world shares: the presets, the lamps, and how a surface ages.
const int LAMPS = 28;
uniform sampler2DArray colors : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray shapes : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec4 s_tint[100];                    // linear colour, dirt
uniform vec4 s_form[100];                    // picture, pictures a metre, relief, shown once
uniform vec4 s_feel[100];                    // rough, metal, wear, moss
uniform vec4 s_more[100];                    // variety, glow, cloth, how much it turns with the year
uniform vec4 lamp_at[LAMPS];                 // xyz, reach
uniform vec4 lamp_color[LAMPS];              // linear rgb times strength
uniform int lamp_count = 0;
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform vec3 season = vec3(0.0);              // how much it is spring, autumn and winter, see Year
uniform vec3 wash = vec3(1.0);               // what the home dimension does to colours
uniform float saturation = 1.0;
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform float snowed : hint_range(0.0, 1.0) = 0.0;
uniform vec3 snow_color = vec3(0.80, 0.85, 0.93);    // linear. Ash and dust lie the same way
uniform float flicker = 1.0;                  // all fires of a place breathe together
uniform float mossy : hint_range(0.0, 1.0) = 0.5;
uniform vec3 moss_color : source_color = vec3(0.33, 0.42, 0.17);
uniform vec3 floors = vec3(0.0, 5.0, 10.0);  // heights of the wards, for dirt that gathers near the ground

// What nobody has laid eyes on yet, see Unseen: white where there is no such thing
uniform sampler2D seen_map : filter_linear, repeat_disable, hint_default_white;
uniform vec4 seen_area = vec4(0.0, 0.0, 1.0, 1.0);
// A green thing in another season. how: how much of it turns, lot: a number of its own, so that not all trees turn on one day
vec3 turned(vec3 c, float how, float lot) {
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	float fall = how * smoothstep(lot * 0.55, lot * 0.55 + 0.45, season.y);
	float bare = how * smoothstep(lot * 0.4, lot * 0.4 + 0.6, season.z);
	c = mix(c, c * vec3(1.02, 1.10, 0.82), how * season.x);
	c = mix(c, mix(vec3(2.5, 0.62, 0.10), vec3(2.0, 1.02, 0.14), fract(lot * 5.7)) * l, fall * 0.88);
	return mix(c, vec3(1.16, 0.96, 0.78) * l * 0.95, bare * 0.85);
}

const vec3 DARK = vec3(0.0035, 0.0042, 0.0070);

float known(vec2 at) {
	return smoothstep(0.02, 0.85, textureLod(seen_map, (at - seen_area.xy) / seen_area.zw, 0.0).r);
}

// The light of torches and forges at a point, and the way it comes from.
void lamps(vec3 world, vec3 n, out vec3 lit, out vec3 way) {
	lit = vec3(0.0);
	way = vec3(0.0);
	for (int i = 0; i < lamp_count; i++) {
		vec3 d = lamp_at[i].xyz - world;
		float r = lamp_at[i].w;
		float q = dot(d, d) / (r * r);
		if (q < 1.0) {
			float fall = (1.0 - q) * (1.0 - q);
			vec3 u = normalize(d);
			vec3 c = lamp_color[i].rgb * flicker * fall * (0.35 + 0.65 * max(0.0, dot(n, u)));
			lit += c;
			way += u * (c.r + c.g + c.b);
		}
	}
}

// Tangent frame out of the picture itself, so that no mesh has to carry one.
vec3 bend(vec3 n, vec3 pos, vec2 uv, vec2 xy, float relief) {
	vec3 px = dFdx(pos);
	vec3 py = dFdy(pos);
	vec2 ux = dFdx(uv);
	vec2 uy = dFdy(uv);
	vec3 a = cross(py, n);
	vec3 b = cross(n, px);
	vec3 t = a * ux.x + b * uy.x;
	vec3 s = a * ux.y + b * uy.y;
	float big = max(dot(t, t), dot(s, s));
	if (big < 1e-12) {
		return n;
	}
	float k = inversesqrt(big);
	vec2 m = (xy * 2.0 - 1.0) * relief;
	return normalize(t * k * m.x - s * k * m.y + n * sqrt(max(0.05, 1.0 - dot(m, m))));
}

float above_ground(float y) {
	float a = y - floors.x;
	float b = y - floors.y;
	float c = y - floors.z;
	float out_y = a > -0.2 ? a : 9.0;
	out_y = b > -0.2 ? min(out_y, b) : out_y;
	return c > -0.2 ? min(out_y, c) : out_y;
}

vec3 washed(vec3 c) {
	return mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, saturation) * wash;
}
