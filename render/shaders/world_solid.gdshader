shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

// Every wall, roof, tree and flag of the world. One material, so each terrace is one draw call. See Surfaces and SurfacePreset.
// UV in metres (0 to 1 for a picture). COLOR: r = occlusion, g = rounded edge, b = glow, a = how freely it sways.
// UV2.x = preset, plus 100 for parts that open up when somebody stands behind them. UV2.y = percent of ruin, and behind the point a number of its own.
// This one never discards, see world.gdshader.
#include "world_surface.gdshaderinc"
