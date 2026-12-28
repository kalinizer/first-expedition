shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The last step: pencil over paint for the living, pencil and what is left of the colour on paper for the dead.
// Alpha is the person without the wall, for screens that put them somewhere else.
#include "res://render/shaders/portrait_look.gdshaderinc"
uniform sampler2D flat_art : filter_linear, repeat_disable;
uniform sampler2D painted : filter_linear, repeat_disable;
uniform sampler2D lines : filter_linear, repeat_disable;
uniform vec2 size;
uniform float seed = 0.0;
uniform float paper = 0.0;

// The same line found three times by a hand that is looking for it.
float drawn(vec2 uv) {
	float ink = 0.0;
	for (int i = 0; i < 3; i++) {
		float cell = i == 0 ? 0.045 : i == 1 ? 0.075 : 0.06;
		float far = i == 0 ? 0.0022 : i == 1 ? 0.0062 : 0.0048;
		vec2 off = (vec2(smooth_noise(uv / cell + seed + float(i) * 9.0), smooth_noise(uv / cell + seed + float(i) * 9.0 + 40.0)) - 0.5) * 2.0 * far;
		float grit = clamp(1.25 * smooth_noise(uv * size * 0.9 + float(i) * 13.0) + 0.38, 0.0, 1.0);
		ink = 1.0 - (1.0 - ink) * (1.0 - texture(lines, uv + off).r * grit * (i == 0 ? 0.92 : 0.30));
	}
	return ink;
}

void fragment() {
	vec4 a = texture(flat_art, UV);
	vec2 px = 1.0 / size;
	float ink = drawn(UV);
	vec2 q = UV * size;
	float hatch = step(fract((q.x + q.y * 1.25 + 4.0 * smooth_noise(q / 22.0)) / 6.4), 0.25) * step(0.30, smooth_noise(q * 0.7));
	if (paper > 0.5) {
		float n = smooth_noise(UV * 9.0 + seed) * 0.6 + smooth_noise(UV * 30.0 + seed) * 0.4;
		vec3 page = vec3(0.914, 0.863, 0.761) * (1.0 - 0.05 * hash1(q)) * (1.0 - 0.10 * n);
		vec4 soft = vec4(0.0);
		for (int i = 0; i < 8; i++) {
			soft += texture(flat_art, UV + vec2(cos(float(i) * 0.7854), sin(float(i) * 0.7854)) * px * 3.0) / 8.0;
		}
		vec3 c = soft.rgb + vec3(0.85, 0.8, 0.82) * (1.0 - soft.a);
		float grey = dot(c, vec3(0.3, 0.59, 0.11));
		float left = soft.a * (0.28 + 0.55 * n) * (1.0 - smoothstep(0.62, 0.95, UV.y + (n - 0.5) * 0.3));
		vec3 wash = page * pow(mix(vec3(grey), c, 0.45), vec3(0.75));
		vec3 done = mix(page, wash, left);
		done *= 1.0 - 0.26 * hatch * step(grey, 0.44) * a.a;
		COLOR = vec4(mix(done, vec3(0.228, 0.165, 0.173), ink * 0.95), a.a);
	} else {
		vec3 c = texture(painted, UV).rgb;
		// the eyes and mouth keep the drawing's edge: that is where people look
		vec3 sharp = lit(a.rgb + wall(UV, seed) * (1.0 - a.a), UV);
		float face = exp(-pow((UV.x - 0.50) / 0.17, 4.0)) * exp(-pow((UV.y - 0.50) / 0.17, 4.0));
		c = mix(c, sharp, 0.62 * face * a.a);
		// big strokes that ran past the edge are wiped off the wall, a little looseness is left
		float near = 0.0;
		for (int i = 0; i < 8; i++) {
			near = max(near, texture(flat_art, UV + vec2(cos(float(i) * 0.7854), sin(float(i) * 0.7854)) * px * 3.0).a);
		}
		vec3 clean = lit(wall(UV, seed), UV);
		c = mix(c, clean, (1.0 - near) * smoothstep(0.05, 0.11, distance(c, clean)));
		float bump = dot(texture(painted, UV + px).rgb - texture(painted, UV - px).rgb, vec3(0.333));
		c -= clamp(bump, -0.12, 0.12) * 0.32 * (1.0 - 0.6 * face);
		c += (hash1(q) - 0.5) * 0.022;
		float grey = dot(c, vec3(0.3, 0.59, 0.11));
		c *= 1.0 - 0.28 * hatch * (1.0 - smoothstep(0.20, 0.32, grey)) * a.a;
		COLOR = vec4(mix(c, vec3(0.078, 0.051, 0.071), ink * 0.82), a.a);
	}
}
