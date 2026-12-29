shader_type spatial;
render_mode unshaded;
// An eye, drawn on the front of a ball: white in shadow of the lid, iris dark above and light below, pupil, one light.
#include "res://render/shaders/person.gdshaderinc"
uniform vec4 iris : source_color = vec4(0.4, 0.25, 0.12, 1.0);
uniform vec4 line : source_color = vec4(0.08, 0.04, 0.06, 1.0);
uniform vec4 white : source_color = vec4(0.90, 0.87, 0.84, 1.0);
uniform vec2 gaze = vec2(0.0);
uniform float small = 0.0;
uniform vec3 middle;
uniform float radius = 0.14;
varying vec3 on_ball;

void vertex() {
	on_ball = VERTEX;
	VERTEX = swing(middle + VERTEX * radius - pivot, 1.0) + pivot;
}

void fragment() {
	vec2 p = on_ball.xy;
	vec2 q = (p - gaze) / (0.66 * (1.0 - small));
	float r = length(q * vec2(1.0, 0.94));
	vec3 c = white.rgb * mix(0.66, 1.0, smoothstep(0.55, 0.05, p.y));
	c = mix(c, white.rgb * vec3(0.86, 0.72, 0.70), smoothstep(0.75, 1.0, abs(p.x)) * 0.6);
	vec3 i = mix(iris.rgb * 1.55, iris.rgb * 0.40, smoothstep(-0.55, 0.45, q.y));
	i *= 0.86 + 0.28 * step(0.5, fract(atan(q.y, q.x) * 3.5)) * smoothstep(0.35, 0.6, r);
	c = mix(c, i, 1.0 - smoothstep(0.94, 1.02, r));
	c = mix(c, line.rgb, smoothstep(0.78, 0.92, r) * (1.0 - smoothstep(0.98, 1.05, r)) * 0.9);
	c = mix(c, line.rgb, 1.0 - smoothstep(0.38, 0.45, r));
	c = mix(c, vec3(1.0, 0.98, 0.95), 1.0 - smoothstep(0.13, 0.18, length(q - vec2(-0.32, 0.16))));
	c = mix(c, vec3(1.0, 0.98, 0.95), (1.0 - smoothstep(0.07, 0.11, length(q - vec2(0.36, -0.42)))) * 0.6);
	ALBEDO = c;
}
