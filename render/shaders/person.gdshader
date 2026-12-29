shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
// Painted light: a lit colour, a shadow colour, and an edge between them that a brush made. kind 0 cloth, 1 skin, 2 hair, 3 steel, 4 flat ink.
#include "res://render/shaders/person.gdshaderinc"
uniform int kind = 0;
uniform vec4 lit : source_color = vec4(1.0);
uniform vec4 dark : source_color = vec4(0.3, 0.3, 0.3, 1.0);
uniform vec4 glint : source_color = vec4(1.0);
uniform vec4 line : source_color = vec4(0.1, 0.05, 0.07, 1.0);
uniform vec4 blood : source_color = vec4(0.72, 0.25, 0.22, 1.0);
uniform float age = 0.0;
uniform float stubble = 0.0;
uniform vec4 beard : source_color = vec4(0.1, 0.1, 0.1, 1.0);
uniform int mark = 0;                 // 1 scar, 2 freckles, 3 paint, 4 burn, 5 ink
uniform vec4 mark_color : source_color = vec4(0.2, 0.3, 0.4, 1.0);
uniform float mark_side = 1.0;
uniform int scars = 0;
uniform float pale = 0.0;
uniform float tired = 0.0;
uniform float flush = 0.0;
uniform float seed = 0.0;
uniform float ahead = 0.0;                         // lashes, brows and lips are drawn in front of the skin they lie on
uniform int grown_beard = 0;                       // 1 moustache, 2 and the chin, 3 the whole jaw
uniform vec4 roots : source_color = vec4(0.1, 0.1, 0.1, 1.0);
uniform float scalp = 0.0;                         // how much of the hair's colour the skin under it has
uniform float scalp_up = 0.0;                      // how far back it starts, in degrees
uniform vec3 mouth = vec3(6.7, 0.0, 0.0);          // the line between the lips on the middle head: height, slope, bend
varying vec3 at;
varying vec3 color_lit;
varying vec3 color_dark;
varying float under_jaw;
varying float strand_light;

void vertex() {
	at = VERTEX;
	float h = on_head(VERTEX.y);
	VERTEX = swing(VERTEX - pivot, h) + pivot;
	VERTEX += normalize((inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz - VERTEX) * ahead;
	NORMAL = swing(NORMAL, h);
	if (kind == 2) {                                      // light falls on the whole head of hair, not on every lock by itself
		vec3 mass = VERTEX - pivot - swing(vec3(0.0, 1.15, -0.10), h);
		mass.y = max(mass.y, 0.0);
		NORMAL = normalize(mix(NORMAL, normalize(mass + vec3(0.0, 0.05, 0.0)), 0.66));
	}
}

float stroke(vec2 p, vec2 a, vec2 b, float w) {          // a line that thins at both ends
	vec2 d = b - a;
	float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	return 1.0 - smoothstep(w * 0.45, w, length(p - a - d * t) / max(0.15, sin(3.1416 * clamp(t * 0.9 + 0.05, 0.0, 1.0))));
}

void fragment() {
	vec3 a = lit.rgb, b = dark.rgb;
	under_jaw = 0.0;
	strand_light = 0.0;
	if (kind == 2 && parted(UV, UV2.x, at)) {
		discard;
	}
	if (kind != 2 && !FRONT_FACING) {
		NORMAL = -NORMAL;
		a = mix(a, b, 0.75);
	}
	if (kind == 1) {
		vec2 p = UV;                                     // where on the middle head
		vec2 q = vec2(abs(p.x), p.y);
		float side = p.x * mark_side;
		under_jaw = smoothstep(6.34, 6.24, p.y - 0.42 * smoothstep(0.25, 0.8, q.x)) * smoothstep(1.16, 1.02, UV2.y);
		vec3 red = mix(a * vec3(1.0, 0.66, 0.60), blood.rgb * (0.35 + 0.65 * a), 0.45);
		float low = p.y - (mouth.x + mouth.y * q.x + mouth.z * q.x * q.x);
		float arch = sqrt(max(0.0, 1.0 - pow(q.x / 0.25, 2.0)));
		float edge = low > 0.0 ? 0.078 * arch * (0.86 + 0.20 * smoothstep(0.0, 0.05, q.x)) - low : 0.095 * arch + low;
		float lips = smoothstep(-0.004, 0.016, edge) * step(0.8, UV2.y) * smoothstep(0.265, 0.235, q.x);
		float t = max(UV2.x * (0.55 + flush), lips * (low > 0.0 ? 0.66 : 0.46)) * (1.0 - 0.7 * pale);
		a = mix(a, red, clamp(t, 0.0, 0.9));
		b = mix(b, red * 0.55, clamp(t, 0.0, 0.9) * 0.6);
		a = mix(a, vec3(dot(a, vec3(0.3, 0.6, 0.1))) * vec3(0.98, 1.0, 1.03), pale * 0.42);
		float front = smoothstep(0.55, 0.95, UV2.y);
		// round the eyes
		float hollow = exp(-pow(length((q - vec2(0.29, 7.24)) / vec2(0.20, 0.085)), 2.0)) * front;
		a = mix(a, b * vec3(1.0, 0.92, 1.05), hollow * (0.18 + 0.45 * tired + 0.25 * age));
		// years
		float lines = stroke(q, vec2(0.20, 6.95), vec2(0.33, 6.66), 0.020) * smoothstep(0.35, 0.9, age);
		lines = max(lines, stroke(q, vec2(0.46, 7.40), vec2(0.60, 7.47), 0.013) * smoothstep(0.3, 0.7, age));
		lines = max(lines, stroke(q, vec2(0.46, 7.33), vec2(0.60, 7.31), 0.013) * smoothstep(0.35, 0.75, age));
		lines = max(lines, stroke(p, vec2(-0.34, 7.90 + 0.02 * sin(p.x * 9.0)), vec2(0.34, 7.91), 0.013) * smoothstep(0.6, 1.0, age));
		lines = max(lines, stroke(p, vec2(-0.27, 8.01), vec2(0.30, 8.00 + 0.02 * sin(p.x * 7.0)), 0.012) * smoothstep(0.75, 1.0, age));
		lines = max(lines, stroke(q, vec2(0.10, 7.17), vec2(0.34, 7.15), 0.014) * max(tired, smoothstep(0.3, 0.8, age)));
		a = mix(a, b, lines * 0.55 * front);
		b = mix(b, b * 0.7, lines * 0.6 * front);
		// a shaved jaw
		float jaw = smoothstep(0.12, -0.16, p.y - (6.80 + 0.55 * smoothstep(0.30, 0.75, q.x))) * smoothstep(6.15, 6.35, p.y) * (0.75 + 0.5 * mist(at * 26.0));
		jaw *= (1.0 - lips) * smoothstep(0.78, 0.60, q.x);
		a = mix(a, mix(a, beard.rgb, 0.45), jaw * stubble);
		b = mix(b, mix(b, beard.rgb, 0.55), jaw * stubble);
		if (grown_beard > 0) {                                // short hair painted on the skin, so its edge is soft
			float fuzz = (mist(vec3(at.x * 55.0, at.y * 16.0, at.z * 55.0)) - 0.5) * 0.03;
			float lip = p.y - (mouth.x + mouth.y * q.x + mouth.z * q.x * q.x);
			float hair = min(min(lip - 0.050 + 0.25 * max(0.0, q.x - 0.20), 0.205 - 0.36 * q.x - lip), 0.30 - q.x) - 0.012;
			if (grown_beard > 1) {
				hair = max(hair, min(min(-0.135 - lip, 0.17 - 0.25 * (6.60 - p.y) - q.x), min(p.y - 6.22, UV2.y - 0.95)));
			}
			if (grown_beard > 2) {
				float under_lip = q.x < 0.32 ? -0.125 - lip + 0.9 * max(0.0, q.x - 0.17) : 1.0;
				hair = max(hair, min(min(under_lip, 6.60 + 1.05 * pow(clamp((q.x - 0.30) / 0.45, 0.0, 1.0), 1.3) - p.y), p.y - 6.20 - 0.22 * clamp(q.x / 0.7, 0.0, 1.0)));
			}
			float much = smoothstep(-0.015, 0.045, hair + fuzz) * smoothstep(-0.2, 0.1, UV2.y);
			a = mix(a, mix(beard.rgb * 1.25, beard.rgb * 0.85, mist(vec3(at.x * 55.0, at.y * 14.0, at.z * 55.0))), much * 0.92);
			b = mix(b, beard.rgb * 0.6, much * 0.92);
		}
		if (mark == 1) {
			float s = max(stroke(vec2(side, p.y), vec2(0.40, 7.62), vec2(0.33, 7.46), 0.026), stroke(vec2(side, p.y), vec2(0.30, 7.24), vec2(0.23, 7.02), 0.026)) * front;
			a = mix(a, glint.rgb * vec3(1.0, 0.86, 0.84), s * 0.8);
			b = mix(b, a * 0.8, s * 0.8);
		} else if (mark == 2) {
			vec2 c = p * 17.0 + seed;
			vec2 o = vec2(hash3(vec3(floor(c), 1.0)), hash3(vec3(floor(c), 2.0))) * 0.6 + 0.2;
			float dot_ = (1.0 - smoothstep(0.10, 0.19, length(fract(c) - o))) * step(0.42, hash3(vec3(floor(c), 3.0)));
			a = mix(a, b, dot_ * 0.62 * front * exp(-pow((p.y - 7.08) / 0.17, 2.0)) * smoothstep(0.55, 0.42, q.x));
		} else if (mark == 3) {
			float s = max(stroke(vec2(side, p.y), vec2(0.22, 7.10), vec2(0.58, 7.02), 0.050), stroke(vec2(side, p.y), vec2(0.22, 6.98), vec2(0.52, 6.90), 0.050)) * step(0.25, mist(at * 14.0));
			a = mix(a, mark_color.rgb, s * 0.9);
			b = mix(b, mark_color.rgb * 0.5, s * 0.9);
		} else if (mark == 4) {
			float s = smoothstep(0.42, 0.52, mist(at * 4.5 + seed) * 0.5 + 0.62 * exp(-pow(length((vec2(side, p.y) - vec2(0.58, 6.85)) / vec2(0.30, 0.42)), 2.0)));
			a = mix(a, a * vec3(1.0, 0.70, 0.66) + 0.05 * mist(at * 18.0), s * 0.8);
			b = mix(b, b * vec3(1.0, 0.72, 0.72), s * 0.8);
		} else if (mark == 5) {
			float s = stroke(p, vec2(0.0, 6.60), vec2(0.0, 6.36), 0.030);
			for (int i = 0; i < 4; i++) {
				s = max(s, 1.0 - smoothstep(0.014, 0.022, length(vec2(side, p.y) - vec2(0.20 + 0.085 * float(i), 7.165 + 0.012 * float(i * i)))));
			}
			a = mix(a, mark_color.rgb * 0.45, s * 0.8 * front);
			b = mix(b, mark_color.rgb * 0.25, s * 0.8 * front);
		}
		for (int i = 0; i < min(scars, 4); i++) {          // wounds that closed badly, always in the same places for the same person
			vec3 k = vec3(float(i) * 7.0 + seed, 3.0, 5.0);
			vec2 c = vec2((hash3(k) - 0.5) * 1.0, 6.62 + 1.15 * hash3(k + 1.0));
			c.x += sign(c.x) * 0.12;
			float w = 0.6 + 1.2 * hash3(k + 2.0);
			float s = stroke(p, c, c + vec2(cos(w), -sin(w)) * (0.14 + 0.14 * hash3(k + 3.0)), 0.022) * front;
			a = mix(a, glint.rgb * vec3(1.0, 0.82, 0.80), s * 0.75);
			b = mix(b, a * 0.78, s * 0.75);
		}
		float grown = smoothstep(-4.0, 9.0, above_hairline(vec3(UV, UV2.y)) - scalp_up + (mist(vec3(at.x * 40.0, at.y * 16.0, at.z * 40.0)) - 0.5) * 7.0) * scalp;
		grown *= 1.0 - smoothstep(0.80, 0.84, abs(UV.x)) * smoothstep(7.75, 7.6, UV.y) * step(6.8, UV.y);          // not on the ears
		a = mix(a, roots.rgb, grown);
		b = mix(b, roots.rgb * 0.75, grown);
	} else if (kind == 2 && UV2.x < -600.0 && UV2.x > -900.0) {
		a = mix(a, b, 0.35);
	} else if (kind == 2) {
		float tone = UV.y - 0.5;
		a = mix(a, tone > 0.0 ? glint.rgb : b, abs(tone) * (tone > 0.0 ? 0.22 : 0.5));
		if (UV2.x < -900.0) {
			float hairs = mist(vec3(at.x * 60.0, at.y * 13.0, at.z * 60.0));
			a = mix(a, b, 0.55 * smoothstep(0.35, 0.75, hairs));
		} else if (UV2.x > -400.0) {
			float x = strand_of(UV, UV2.x);
			float own = hash1n(floor(x));
			float seen = clamp(1.4 - fwidth(x) * 2.2, 0.0, 1.0);          // strands too fine for the picture fade out instead of flickering
			float gap = 1.0 - smoothstep(0.0, 0.22, min(fract(x), 1.0 - fract(x)));
			a = mix(a, b, (gap * 0.42 + own * 0.20) * seen);
			b = mix(b, b * 0.72, gap * 0.6 * seen);
			strand_light = (own - 0.5) * seen;
			a = mix(b, a, UV2.x >= 0.0 ? smoothstep(-0.05, 0.30, UV.x) * 0.45 + 0.55 : 0.62);
		}
	} else if (kind == 0) {
		a = mix(a, UV.y > 0.5 ? glint.rgb : b, abs(UV.y - 0.5) * 0.9);
		a *= 0.94 + 0.12 * mist(vec3(at.x * 5.0, at.y * 2.0, at.z * 5.0) + seed);
		a = mix(b, a, smoothstep(3.6, 5.2, at.y) * 0.55 + 0.45);          // clothes go dark toward the bottom: the face is what counts
	} else if (kind == 3) {
		a = mix(b, a, smoothstep(3.6, 5.4, at.y) * 0.4 + 0.4);
		a = mix(a, UV.y > 0.5 ? glint.rgb : b, abs(UV.y - 0.5) * 0.9);
		if (UV.y < 0.4) {                                  // rings
			vec2 r = vec2(atan(at.x, at.z - 0.12) * 22.0, at.y * 24.0);
			r.x += 0.5 * mod(floor(r.y), 2.0);
			a = mix(a, b * 0.7, smoothstep(0.28, 0.42, length(fract(r) - 0.5)) * 0.8);
		} else {
			vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);          // polished metal shows the room: sky, a dark horizon, the ground
			float sees = dot(reflect(-VIEW, NORMAL), up) + (mist(at * vec3(3.0, 9.0, 3.0) + seed) - 0.5) * 0.10;
			a = mix(a, b, 0.55 * smoothstep(0.30, 0.18, sees) * smoothstep(-0.45, -0.20, sees));
			a = mix(a * 0.80, glint.rgb, 0.22 * smoothstep(0.62, 0.95, sees));
			float worn = smoothstep(0.80, 0.86, mist(vec3(at.x * 30.0, at.y * 6.0, at.z * 30.0) + seed));
			a = mix(a, b, 0.30 * worn);
		}
	}
	color_lit = a;
	color_dark = b;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (kind == 4) {
		EMISSION = lit.rgb;
	} else {
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * smoothstep(0.35, 0.8, NORMAL.x);
		EMISSION = vec3(0.30, 0.36, 0.46) * rim * (kind == 1 ? 0.35 : kind == 2 ? 0.10 : 0.30);
	}
}

void light() {
	if (kind != 4) {
		float n = dot(NORMAL, LIGHT) + (mist(at * 7.0) - 0.5) * 0.14;
		float edge = kind == 1 ? 0.10 : kind == 3 ? 0.05 : kind == 2 ? 0.16 : 0.15;
		float ends = kind == 0 || kind == 3 ? 0.20 : 0.06;          // on wide smooth cloth the dark begins before the shadow map starts to streak
		float on = smoothstep(ends - edge, ends + edge, n) * (kind == 2 ? mix(0.45, 1.0, ATTENUATION) : kind != 1 ? mix(0.40, 1.0, ATTENUATION) : smoothstep(0.25, 0.75, ATTENUATION)) * (1.0 - under_jaw);
		vec3 c = mix(color_dark, color_lit, on);
		if (kind == 1) {
			c = mix(c, c * vec3(1.10, 0.80, 0.74), 4.0 * on * (1.0 - on) * 0.55);          // blood shows where light runs out
			c = mix(c, glint.rgb, smoothstep(0.78, 0.98, n) * on * 0.40);
		} else if (kind == 2) {
			vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
			float band = dot(normalize(LIGHT + VIEW + up * 0.35), NORMAL);
			c = mix(c, glint.rgb, exp(-pow((band + strand_light * 0.10 - 0.93) / 0.045, 2.0)) * on * (UV2.x < 0.0 ? 0.10 : 0.42) * smoothstep(0.22, 0.45, UV.x));          // one soft ring of light, ragged where strands end
		} else if (kind == 3) {
			c = mix(c, glint.rgb, smoothstep(0.90, 0.95, dot(normalize(LIGHT + VIEW), NORMAL)) * on * (UV.y < 0.4 ? 0.25 : 0.38));
		} else {
			c = mix(c, glint.rgb, smoothstep(0.80, 1.0, n) * on * 0.30);
		}
		DIFFUSE_LIGHT += c;
	}
}
