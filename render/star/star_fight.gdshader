shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled, alpha_to_coverage;
// The finely made people as they are seen in a fight: one mesh, one draw, two small pictures. The detailed ones are star_cloth, star_skin and so on.
// Vertex colour: R and G the two dyes, B what it is (0 clothes, 1 skin, 3 the scalp, 4 mouth, 9 face, 10 lashes and lids, 12 iris, 13 white of the
// eye, 14 hair, 15 brows, 2 what a life has left on them (R: 0 linen, 1 the colour of whoever had it, 2 a scar), see LiveMarks), A how open it is to the sky. UV -1: no picture, only the dye.
#include "res://render/shaders/live_common.gdshaderinc"
uniform sampler2D clothes : filter_linear_mipmap, repeat_disable;
uniform sampler2D clothes_home : filter_linear_mipmap, repeat_disable;      // of what is worn where they come from: UV.x from 1 on, and from 2 on with a back in the colour of the lining, see tools/hero/folk.py
uniform sampler2D face_art : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 dye[8] : source_color;
uniform vec3 dye_dark[8] : source_color;
uniform float sheen[8];
uniform vec3 hair : source_color = vec3(0.16, 0.15, 0.2);
uniform vec3 tips : source_color = vec3(0.3, 0.4, 0.7);
uniform vec3 skin : source_color = vec3(1.0);
uniform vec3 eye : source_color = vec3(0.35, 0.6, 0.9);
uniform vec3 sun = vec3(-0.42, 0.62, 0.66);
uniform float keep = 0.20;
#include "star_signs.gdshaderinc"
#include "star_feel.gdshaderinc"
#include "star_lining.gdshaderinc"
uniform float lift = 1.22;                               // their dyes are deeper than the ramps of the others, so they get a little more light
uniform float edge = 0.55;
uniform vec3 edge_color : source_color = vec3(1.0, 0.92, 0.80);
instance uniform vec3 tint : instance_index(2) = vec3(1.0);
instance uniform vec3 lamp : instance_index(5) = vec3(0.0);
instance uniform vec2 lampside : instance_index(6) = vec2(0.0);
instance uniform vec3 kept : instance_index(8) = vec3(0.5, 0.1, 0.1);
varying vec3 turned;
varying flat vec3 what;
varying float open;
varying flat vec3 front;
varying flat float mirrored;                              // 1 for a left-hander
varying float above;                                     // how high over the ground the corner is
instance uniform float snow : instance_index(13) = 0.0;          // what has fallen on head and shoulders and not melted yet
instance uniform vec4 boots : instance_index(12) = vec4(0.0);   // mud, blood or snow on them, and how much

void vertex() {
	mirrored = determinant(mat3(MODEL_MATRIX)) < 0.0 ? 1.0 : 0.0;
	if (UV2.y > 0.001) {                                   // the loose ends of a ribbon hang
		VERTEX = hang(VERTEX, NORMAL, UV2.y, mat3(MODEL_MATRIX));
		NORMAL = inverse(mat3(MODEL_MATRIX)) * (leaned * vec3(0.0, 0.5, 0.86));
	}
	turned = upright * (mat3(MODEL_MATRIX) * NORMAL);
	what = floor(COLOR.rgb * 16.0);
	open = COLOR.a;
	VERTEX = lined(VERTEX, NORMAL, what);
	VERTEX = closed(CUSTOM1.x) ? vec3(0.0, 1.0, 0.0) : felt(VERTEX, CUSTOM0.xyz, look.x, CUSTOM1.x, what.b);
	above = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - MODEL_MATRIX[3].y;
	front = mat3(VIEW_MATRIX) * normalize(vec3(INV_VIEW_MATRIX[2].x, 0.8, INV_VIEW_MATRIX[2].z));
}

float fall(float t, float from, float to) { return smoothstep(from, to, t); }

// 26. What got on their clothes: drops in the cloth over the front and the arms, thickest at the chest. much: boots.a over 1
float stained(vec3 at, float much_of) {
	vec3 q = at * 15.0;
	float n = sin(q.x * 1.7 + sin(q.y * 1.3) * 1.6) * sin(q.y * 1.9 + sin(q.z * 1.7 + q.x) * 1.4) * 0.5 + 0.5;
	float fine = sin(q.x * 5.3 + q.z * 2.0) * sin(q.y * 4.7 - q.x) * 0.5 + 0.5;
	return smoothstep(0.0, 0.10, n * 0.7 + fine * 0.3 - (1.0 - 0.34 * much_of)) * 0.85;
}

void fragment() {
	if (mods.y > grain(FRAGCOORD.xy)) {
		discard;
	}
	vec3 n = normalize(turned) * (FRONT_FACING != (mirrored > 0.5) ? 1.0 : -1.0);
	vec3 s = normalize(sun);
	float t = dot(n, s) * 0.5 + 0.5;
	float shut_out = mix(0.55, 1.0, open);
	float how = what.b;
	vec3 c;
	vec3 own = vec3(0.0);
	float a = 1.0;
	float much = 0.7;
	if (how == 0.0) {
		vec4 p = UV.x < 0.0 ? vec4(0.52, 0.0, 0.5, 1.0) : UV.x >= 1.0 ? textureGrad(clothes_home, UV - vec2(floor(UV.x), 0.0), dFdx(UV), dFdy(UV)) : textureGrad(clothes, UV, dFdx(UV), dFdy(UV));
		int i = int(what.r);
		int j = int(what.g);
		float m = smoothstep(0.35, 0.65, p.g);
		if (UV.x >= 2.0 && FRONT_FACING == (mirrored > 0.5)) {
			i = 2;
			m = 0.0;
			p.a = 1.0;
		}
		vec3 base = mix(dye[i], dye[j], m);
		vec3 dark = mix(dye_dark[i], dye_dark[j], m);
		base *= 1.0 - 0.28 * dot(base, vec3(0.3, 0.5, 0.2));
		float metal = mix(i == 4 || i == 7 ? 1.0 : 0.0, j == 4 || j == 7 ? 1.0 : 0.0, m);
		float v = p.r * 2.0;
		float lit = fall(t, 0.44, 0.60);
		vec3 k = mix(dark, base * 1.08, lit) * mix(0.42, 1.0, clamp(v, 0.0, 1.0)) + base * max(v - 1.0, 0.0) * (UV.x >= 1.0 && metal < 0.5 && i != 3 ? 0.34 : 1.1);
		float h = reflect(vec3(0.0, 0.0, -1.0), n).y;
		vec3 shine = base * (0.22 + 1.05 * smoothstep(-0.05, 0.40, h) + 0.25 * smoothstep(-0.3, -0.9, h)) * mix(0.55, 1.15, clamp(v * 0.75, 0.0, 1.0)) * mix(0.7, 1.0, lit);
		shine += vec3(0.9) * pow(max(dot(n, normalize(s + vec3(0.0, 0.0, 1.0))), 0.0), 40.0) * (look.w > 0.5 ? 0.15 : 1.0) * base;
		c = mix(k, shine, metal) * shut_out;
		c += base * pow(1.0 - clamp(n.z, 0.0, 1.0), 3.0) * mix(sheen[i], sheen[j], m) * 0.5 * (1.0 - metal);
		own = dye[6] * (1.0 - p.a) * (0.6 + 1.6 * mods.w * 0.0) + (i == 6 ? base * 0.6 : vec3(0.0));
		much = mix(0.7, 1.0, metal);
	} else if (how == 2.0) {
		vec3 base = what.r < 0.5 ? vec3(0.52, 0.45, 0.34) : what.r < 1.5 ? kept : vec3(0.30, 0.09, 0.09);
		c = base * (0.55 + 0.55 * fall(t, 0.44, 0.60)) * shut_out;
	} else if (how == 9.0 || how == 1.0) {
		vec3 p = how == 9.0 ? texture(face_art, UV).rgb : vec3(1.0, 0.87, 0.79);
		float lit = fall(t, 0.47, 0.57);
		p = how == 9.0 ? signs_on(p, skin, UV * vec2(2.0, 1.0)) : p * skin;          // the face is the left half of the picture
		c = p * mix(vec3(0.72, 0.56, 0.62), vec3(1.0), lit) * mix(0.72, 1.0, open);
		c += c * vec3(0.20, 0.02, 0.0) * 4.0 * lit * (1.0 - lit);
	} else if (how == 14.0 || how == 3.0) {
		float lit = fall(t, 0.42, 0.60);
		vec3 base = how == 3.0 ? hair * 0.8 : mix(hair, tips, smoothstep(0.5, 1.0, UV.y));
		float strand = 0.5 + 0.5 * sin(UV.x * 60.0);
		c = base * mix(0.45, 1.05, lit) * mix(0.86, 1.1, strand);
		float band = exp(-pow((n.y - 0.42) / 0.14, 2.0)) * smoothstep(0.1, 0.7, n.z);
		c += (base + vec3(0.12)) * band * 0.55 * (0.4 + 0.6 * strand);
	} else {
		vec4 p = texture(face_art, UV, -2.5);          // sharper than it should be: in the small copies of the picture a narrow iris and thin brows fade below what is drawn at all, and the eyes are blank
		a = how == 4.0 ? 1.0 : p.a;
		c = how == 12.0 ? mix(eye * (0.06 + p.r * 1.7), vec3(1.15), p.g) : how == 10.0 ? vec3(0.03, 0.022, 0.035) : how == 15.0 ? mix(hair, vec3(0.03), 0.45) : p.rgb;
		much = 0.0;
	}
	c *= tint * lift;
	float rim = pow(1.0 - clamp(n.z, 0.0, 1.0), 2.6) * smoothstep(0.0, 0.6, dot(normalize(n.xy + vec2(1e-4)), normalize(s.xy))) * much;
	NORMAL = normalize(front);
	c = mix(c, boots.rgb, min(boots.a, 0.9) * (1.0 - smoothstep(0.45, 0.68, above)));
	if (how == 0.0 && UV.x >= 0.0 && boots.a > 1.0) {
		c = mix(c, boots.rgb, stained(vec3(UV * 2.4, how), boots.a - 1.0) * smoothstep(0.45, 0.6, above) * (1.0 - smoothstep(1.35, 1.5, above)));
	}
	if (snow > 0.0) {                                       // it lies on what looks up, and goes in flakes, not in a line
		float flakes = 0.5 + 0.25 * sin(UV.x * 91.0 + UV.y * 37.0) + 0.25 * sin(UV.y * 113.0 - UV.x * 53.0);
		float lies = smoothstep(0.0, 0.18, n.y - 0.34 - 0.45 * (1.0 - snow) - 0.22 * flakes) * smoothstep(1.05, 1.3, above);
		c = mix(c, vec3(0.80, 0.86, 0.94) * mix(0.72, 1.0, open), lies * min(1.0, snow * 1.6) * (how == 9.0 || how == 1.0 ? 0.0 : 1.0));
	}
	ALBEDO = mix(c, vec3(1.0), mods.x);
	EMISSION = c * keep + (c * 1.1 + vec3(0.05)) * edge_color * rim * edge * open + own * (1.0 + mods.z) + c * mods.w * 0.10 + vec3(mods.x * 0.5) + c * mods.z
		+ c * lamp * (1.0 + clamp(dot(n.xy, lampside), 0.0, 1.0) * 1.4);
	ROUGHNESS = 1.0;
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(1024.0, 512.0);
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT) * 0.75 + 0.25, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
}
