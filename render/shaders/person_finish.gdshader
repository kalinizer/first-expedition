shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The person from the little stage, in front of the wall for the living, in pencil on paper for the dead.
// Alpha is the person without the wall, for screens that put them somewhere else.
#include "res://render/shaders/portrait_look.gdshaderinc"
uniform sampler2D person : filter_linear, repeat_disable;
uniform vec2 size;
uniform float seed = 0.0;
uniform float paper = 0.0;
uniform float solid = 0.0;                 // 1: shown as it is, wall and all

vec4 at(vec2 uv) {
	vec4 c = texture(person, uv);
	return vec4(c.rgb / max(c.a, 0.02), c.a);
}

float grey(vec2 uv) {
	vec4 c = texture(person, uv);
	return dot(c.rgb, vec3(0.3, 0.59, 0.11)) + (1.0 - c.a) * 0.9;
}

float edge(vec2 uv, float w) {
	vec2 p = w / size;
	float x = grey(uv + vec2(p.x, 0.0)) - grey(uv - vec2(p.x, 0.0)), y = grey(uv + vec2(0.0, p.y)) - grey(uv - vec2(0.0, p.y));
	return smoothstep(0.07, 0.34, length(vec2(x, y)));
}

void fragment() {
	vec4 a = at(UV);
	vec2 q = UV * size;
	if (paper > 0.5) {
		float n = smooth_noise(UV * 9.0 + seed) * 0.6 + smooth_noise(UV * 30.0 + seed) * 0.4;
		vec3 page = vec3(0.914, 0.863, 0.761) * (1.0 - 0.05 * hash1(q)) * (1.0 - 0.10 * n);
		float ink = 0.0;
		for (int i = 0; i < 3; i++) {                      // the same line looked for three times
			vec2 off = (vec2(smooth_noise(UV * 19.0 + seed + float(i) * 9.0), smooth_noise(UV * 19.0 + seed + float(i) * 9.0 + 40.0)) - 0.5) * (i == 0 ? 0.004 : 0.013);
			ink = 1.0 - (1.0 - ink) * (1.0 - edge(UV + off, 1.0) * clamp(1.25 * smooth_noise(q * 0.9 + float(i) * 13.0) + 0.30, 0.0, 1.0) * (i == 0 ? 0.90 : 0.28));
		}
		float g = grey(UV);
		float h1 = step(fract((q.x + q.y * 1.25 + 4.0 * smooth_noise(q / 22.0)) / 5.6), 0.34) * step(0.25, smooth_noise(q * 0.7));
		float h2 = step(fract((q.x - q.y * 1.1 + 4.0 * smooth_noise(q / 20.0 + 7.0)) / 5.6), 0.30) * step(0.30, smooth_noise(q * 0.7 + 5.0));
		float fade = 1.0 - smoothstep(0.66, 0.98, UV.y + (n - 0.5) * 0.3);
		float tone = (h1 * smoothstep(0.52, 0.30, g) * 0.42 + h2 * smoothstep(0.26, 0.10, g) * 0.38) * a.a;
		vec3 wash = page * mix(vec3(1.0), mix(vec3(g), a.rgb, 0.40) * 0.55 + 0.45, a.a * fade * (0.5 + 0.5 * n));
		vec3 done = mix(wash, vec3(0.228, 0.165, 0.173), max(ink * (0.45 + 0.5 * fade), tone * fade));
		COLOR = vec4(done, a.a);
	} else {
		vec3 c = a.rgb;
		float l = lamp(UV);
		c *= 0.90 + 0.18 * l;
		c = mix(c, c * vec3(0.80, 0.82, 0.92), smoothstep(0.62, 1.0, UV.y) * 0.45);          // it goes dark toward the bottom, where the names are
		c *= 0.985 + 0.03 * hash1(q);
		vec3 behind = lit(wall(UV, seed), UV);
		COLOR = vec4(mix(behind, c, a.a), max(a.a, solid));
	}
}
