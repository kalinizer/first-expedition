shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
// Clothes, leather and metal. paint: R light and shade as painted, G where the second dye goes, B gloss, A what does not glow.
// Vertex colour: R first dye, G second dye (number + a half, over 16), A how open to the sky.
// Dyes: 0 main cloth, 1 second cloth, 2 lining, 3 leather, 4 metal, 5 what is worn under it, 6 glow, 7 steel.
#include "star_light.gdshaderinc"
uniform sampler2D paint : filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 dye[8] : source_color;
uniform vec3 dye_dark[8] : source_color;                   // what each turns to in shadow
uniform float wool = 0.0;                                  // 1: woven cloth, which has folds and no shine
uniform float sheen[8];                                    // 0 dull wool, 1 silk; metal and leather have their own
uniform float awake = 0.0;
varying flat vec2 which;
varying float open;
varying float straw;
varying vec3 to_dark;
varying vec3 shiny;                                        // how metallic, how glossy, sheen

void vertex() {
	which = floor(COLOR.rg * 16.0);
	open = COLOR.a;
	straw = step(2.0, COLOR.b * 16.0) * step(COLOR.b * 16.0, 3.0);          // plaited straw: no dye changes it, see tools/figures/worn.py
}

// What metal sees around it: a bright sky, a dark land, and a low warm light.
vec3 around(vec3 r, float rough) {
	float h = r.y;
	float sky = smoothstep(-0.10 - rough * 0.5, 0.35 + rough * 0.5, h);
	float land = smoothstep(-0.25, -0.9, h);
	float lamp = pow(max(dot(r, normalize(vec3(-0.5, 0.55, 0.65))), 0.0), mix(40.0, 7.0, rough));
	float low = pow(max(dot(r, normalize(vec3(0.85, -0.05, 0.35))), 0.0), 9.0);
	return mix(vec3(0.16, 0.15, 0.20), vec3(0.86, 0.90, 1.0), sky) + vec3(0.18, 0.14, 0.12) * land + vec3(1.25, 1.2, 1.1) * lamp + vec3(0.55, 0.42, 0.32) * low;
}

void fragment() {
	vec4 p = texture(paint, UV);
	int a = int(which.x);
	int b = int(which.y);
	float m = smoothstep(0.35, 0.65, p.g);
	vec3 base = mix(dye[a], dye[b], m);
	vec3 dark = mix(dye_dark[a], dye_dark[b], m);
	base = mix(base, vec3(0.50, 0.33, 0.15), straw);
	dark = mix(dark, vec3(0.17, 0.09, 0.07), straw);
	float pale = dot(base, vec3(0.3, 0.5, 0.2));           // white cloth needs room above it, or its folds are lost
	base *= 1.0 - 0.30 * pale;
	float metal = mix(a == 4 || a == 7 ? 1.0 : 0.0, b == 4 || b == 7 ? 1.0 : 0.0, m);
	float hide = mix(a == 3 ? 1.0 : 0.0, b == 3 ? 1.0 : 0.0, m);
	float silk = mix(sheen[a], sheen[b], m);
	vec3 n = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 t = texture(bumps, UV).xyz;
	vec3 tn = vec3(t.xy * 2.0 - 1.0, 0.0);
	tn.z = sqrt(max(0.0, 1.0 - dot(tn.xy, tn.xy)));
	n = normalize(mat3(TANGENT, BINORMAL, n) * vec3(tn.xy, tn.z));
	NORMAL = n;
	float v = p.r * 2.0;
	vec3 c = base * mix(0.38, 1.0, clamp(v, 0.0, 1.0)) + base * max(v - 1.0, 0.0) * mix(1.1 - 0.8 * pale, 0.34 - 0.2 * pale, wool * (1.0 - max(metal, hide))) + vec3(max(v - 1.15, 0.0)) * 0.05;
	c *= mix(0.55, 1.0, open);
	vec3 see = reflect(-VIEW, n);
	if (metal > 0.01) {
		vec3 k = base * around(see, 0.22) * mix(0.45, 1.25, clamp(v * 0.75, 0.0, 1.0)) * mix(0.5, 1.0, open);
		c = mix(c, k, metal);
	}
	to_dark = mix(dark / max(base, vec3(0.02)), vec3(0.55, 0.55, 0.68), metal);
	shiny = vec3(metal, hide, silk);
	ALBEDO = c;
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 velvet = base * pow(1.0 - facing, 3.0) * (0.25 + silk * 0.5) * (1.0 - metal) * (1.0 - hide);
	EMISSION = rim_of(n, VIEW, c, mix(0.55, 1.0, max(metal, silk))) + velvet + dye[6] * (1.0 - p.a) * (0.35 + 2.2 * awake) + vec3(mods.x);
	ROUGHNESS = 1.0;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float s = smoothstep(0.1, 0.9, ATTENUATION);
	float f = min(mix(ramp_of(d + 0.02, 0.17), 0.35 + 0.65 * ramp_of(d + 0.1, 0.45), shiny.x), mix(s, 0.3 + 0.7 * s, shiny.x));
	DIFFUSE_LIGHT += fall(vec3(1.05), to_dark, vec3(0.04, 0.01, 0.02), f) * LIGHT_COLOR * 0.318;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = max(dot(NORMAL, h), 0.0);
	float g = shiny.y * (pow(nh, 30.0) * 0.07 + pow(nh, 6.0) * 0.012) + shiny.z * (1.0 - shiny.x) * pow(nh, 12.0) * 0.14;
	SPECULAR_LIGHT += vec3(g) * f * LIGHT_COLOR;
}
