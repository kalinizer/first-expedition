shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

// The parts that open up when somebody stands behind them. Anything that never does is drawn by world_solid.gdshader:
// a shader that can discard makes the card shade every hidden pixel too, which is most of what trees and walls cost.
#define OPENS_ROUND_PEOPLE
#include "world_surface.gdshaderinc"
