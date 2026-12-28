shader_type canvas_item;
render_mode unshaded;
#include "res://render/shaders/portrait_look.gdshaderinc"
uniform sampler2D flat_art : filter_linear, repeat_disable;
uniform float seed = 0.0;

void fragment() {
	vec4 a = texture(flat_art, UV);
	COLOR = vec4(lit(a.rgb + wall(UV, seed) * (1.0 - a.a), UV), 1.0);
}
