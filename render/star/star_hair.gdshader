shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
// Hair made of strands: darker at the root and towards the nape, a second colour towards the tips, and a broken band of light.
#include "star_light.gdshaderinc"
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 color : source_color = vec3(0.16, 0.17, 0.23);
uniform vec3 tips : source_color = vec3(0.35, 0.42, 0.62);
uniform vec3 gloss : source_color = vec3(0.75, 0.82, 1.0);
uniform float tip_from = 0.55;
varying float down;
varying vec3 ring;

void vertex() {
	down = UV.y;
}

void fragment() {
	float p = texture(paint, UV).r;
	float s = texture(paint, UV * vec2(1.7, 0.35)).r;
	vec3 n = normalize(NORMAL);
	NORMAL_MAP = texture(bumps, UV).xyz;
	NORMAL_MAP_DEPTH = 0.9;
	vec3 c = mix(color, tips, smoothstep(tip_from, 1.0, down));
	c *= mix(0.50, 1.18, smoothstep(0.15, 0.95, p));
	ALBEDO = c;
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float h = dot(n, up) + (s - 0.6) * 0.35;
	float band = exp(-pow((h - 0.42) / 0.13, 2.0)) * smoothstep(0.1, 0.7, n.z);
	EMISSION = gloss * band * 0.34 * (0.25 + p) + rim_of(n, VIEW, c, 0.35) + vec3(mods.x);
	ROUGHNESS = 1.0;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float f = min(ramp_of(d + 0.05, 0.16), smoothstep(0.1, 0.9, ATTENUATION));
	DIFFUSE_LIGHT += fall(vec3(1.06), shade_color * 0.72, vec3(0.03, 0.02, 0.06), f) * LIGHT_COLOR * 0.318;
}
