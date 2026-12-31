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
	vec2 q = (p - gaze - vec2(0.0, 0.10)) / (0.64 * (1.0 - small));          // the upper lid lies over the top of the iris: a whole ring showing is a stare
	float r = length(q * vec2(1.0, 0.94));
	vec3 c = white.rgb * mix(0.62, 0.93, smoothstep(0.34, 0.22, p.y));
	c = mix(c, white.rgb * vec3(0.78, 0.68, 0.66), smoothstep(0.70, 1.0, abs(p.x)) * 0.6);
	vec3 calm = mix(vec3(dot(iris.rgb, vec3(0.3, 0.59, 0.11))), iris.rgb, 0.62);
	vec3 i = mix(calm * 0.92, calm * 0.48, smoothstep(-0.10, 0.22, q.y));
	i = mix(i, i * 0.62, smoothstep(0.70, 1.0, r));
	c = mix(c, i, 1.0 - smoothstep(0.93, 1.05, r));
	c = mix(c, line.rgb, (1.0 - smoothstep(0.34, 0.48, r)) * 0.92);
	c = mix(c, vec3(0.94, 0.92, 0.90), (1.0 - smoothstep(0.06, 0.20, length(q - vec2(-0.26, 0.22)))) * 0.62);
	ALBEDO = c;
}
