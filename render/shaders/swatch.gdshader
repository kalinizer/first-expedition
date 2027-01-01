shader_type canvas_item;
// A piece of a surface of the world as a flat picture, for choosing. See ui/parts/DressPicker.gd.
uniform sampler2DArray colors : source_color, filter_linear_mipmap, repeat_enable;
uniform float layer = 0.0;
uniform float shown = 1.0;                   // how much of the picture fits
uniform vec3 tint = vec3(1.0);
uniform bool picture = false;

void fragment() {
	vec3 c = texture(colors, vec3(UV * shown, layer)).rgb;
	COLOR = vec4(picture ? c : pow(pow(c, vec3(2.2)) * pow(tint, vec3(2.2)) * 4.0, vec3(1.0 / 2.2)), 1.0);      // mixed in light, as the world does
}
