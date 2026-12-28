shader_type canvas_item;
render_mode unshaded;
// Oil paint: every instance is one brush stroke. It reads the flat drawing under it, lies along the form there, and stays away
// if it is a small stroke with nothing small to say. No compute shader, because phones cannot be relied on to have them.
#include "res://render/shaders/portrait_look.gdshaderinc"
uniform sampler2D flat_art : filter_linear, repeat_disable;
uniform vec2 size;
uniform int columns = 1;
uniform float radius = 10.0;
uniform float need = 0.0;
uniform float seed = 0.0;
varying vec3 colour;
varying float tone;

vec3 art(vec2 p) {
	vec4 a = textureLod(flat_art, p / size, 0.0);        // premultiplied, as a clear viewport leaves it
	return lit(a.rgb + wall(p / size, seed) * (1.0 - a.a), p / size);
}

float grey(vec2 p) { return dot(art(p), vec3(0.3, 0.59, 0.11)); }

void vertex() {
	vec2 cell = vec2(float(INSTANCE_ID % columns), float(INSTANCE_ID / columns));
	vec2 k = cell + seed;
	vec2 p = (cell + vec2(hash1(k), hash1(k + 7.3))) * radius * 0.85;
	vec2 e = vec2(radius * 0.7 + 0.6, 0.0);
	float xx = 0.0;
	float xy = 0.0;
	float yy = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 q = p + (vec2(float(i % 2), float(i / 2)) - 0.5) * radius * 1.8;
		vec2 g = vec2(grey(q + e) - grey(q - e), grey(q + e.yx) - grey(q - e.yx));
		xx += g.x * g.x;
		xy += g.x * g.y;
		yy += g.y * g.y;
	}
	float edge = sqrt(xx + yy);
	float a = 0.5 * atan(2.0 * xy, xx - yy) + 1.5708;
	a = mix(0.9 + (hash1(k + 2.2) - 0.5) * 1.6, a, step(0.012, edge));      // where nothing leads it, the hand does
	float on = step(need, edge);
	float half_long = radius * mix(3.0, 1.7, clamp(edge * 2.0, 0.0, 1.0));
	vec2 v = (UV - 0.5) * vec2(half_long * 2.0, radius * 1.7) * on;
	v.y += radius * 0.5 * (hash1(k + 3.1) - 0.5) * (1.0 - 4.0 * (UV.x - 0.5) * (UV.x - 0.5)) * on;
	VERTEX = p + vec2(cos(a) * v.x - sin(a) * v.y, sin(a) * v.x + cos(a) * v.y);
	colour = art(p) + (hash1(k + 1.7) - 0.5) * 0.045;
	tone = hash1(k + 5.9);
}

void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	float hair = hash1(vec2(floor(UV.y * 9.0), tone)) - 0.5;
	float cover = (1.0 - smoothstep(0.75, 1.0, abs(u.y))) * (1.0 - smoothstep(0.72 + hair * 0.4, 0.95 + hair * 0.1, abs(u.x)));
	COLOR = vec4(colour + hair * 0.05 + (u.y < -0.55 ? 0.022 : 0.0) - (u.y > 0.6 ? 0.028 : 0.0), cover);
}
