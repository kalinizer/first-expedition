shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// The line round a shape: the shape again, a little larger, seen from inside.
#include "res://render/shaders/person.gdshaderinc"
uniform vec4 color : source_color = vec4(0.08, 0.05, 0.07, 1.0);
uniform float wide = 0.012;

void vertex() {
	float h = on_head(VERTEX.y);
	float press = 0.55 + 0.9 * mist(VERTEX * 3.1);          // a pen is not pressed evenly
	VERTEX = swing(VERTEX + NORMAL * wide * press - pivot, h) + pivot;
}

void fragment() {
	ALBEDO = color.rgb;
}
