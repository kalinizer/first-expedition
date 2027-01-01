shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;

// A pale line outside the ink, for the squad in a fight. Dark clothes on dark ground are told apart by it and not by lighter clothes: they are
// already darker than most floors, so lighter ones would come closer to the ground.
instance uniform vec3 through : instance_index(7) = vec3(0.04, 0.51, 0.93);
#define COLOUR mix(through, vec3(0.86, 0.80, 0.68), 0.65) * 0.72
#include "live_line.gdshaderinc"
