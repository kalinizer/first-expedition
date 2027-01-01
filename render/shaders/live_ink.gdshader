shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;

// The ink line. Always the same width on the screen.
uniform sampler2D palette_lut : source_color, filter_nearest, repeat_disable;
instance uniform float row : instance_index(0) = 0.0;
#define OWN_INK
#include "live_line.gdshaderinc"
