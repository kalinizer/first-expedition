shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;

// The ink line. Always the same width on the screen.
#define COLOUR ring.rgb
#include "live_line.gdshaderinc"
