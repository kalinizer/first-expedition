// How light falls on the finely made people (see tools/hero): a bright side, a coloured shadow with a soft warm seam between, and a lit edge.
// With STAGE the light is a real one, with shadows that hair and arms throw. Without it, for fights, the sun is only a direction.
uniform vec3 sun = vec3(-0.45, 0.55, 0.70);             // as the camera sees it, when there is no STAGE
uniform vec3 sun_color : source_color = vec3(1.0);
uniform vec3 shade_color : source_color = vec3(0.60, 0.60, 0.78);
uniform vec3 edge_color : source_color = vec3(1.0, 0.90, 0.78);
uniform float edge = 0.9;
uniform vec3 edge_from = vec3(0.75, 0.35, -0.45);
instance uniform vec4 mods = vec4(0.0, 0.0, 0.0, 1.0);   // flash, fade, glow, light

float ramp_of(float d, float soft) { return smoothstep(0.5 - soft, 0.5 + soft, d * 0.5 + 0.5); }

// The colour of something between its shadow and its lit side.
vec3 fall(vec3 lit, vec3 dark, vec3 seam, float f) {
	float s = 4.0 * f * (1.0 - f);
	return mix(dark, lit, f) + seam * s;
}

vec3 rim_of(vec3 n, vec3 v, vec3 base, float much) {
	float r = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	float side = clamp(dot(n, normalize(edge_from)) * 1.2 + 0.15, 0.0, 1.0);
	return edge_color * (0.25 + base) * smoothstep(0.52, 0.86, r) * side * edge * much;
}
