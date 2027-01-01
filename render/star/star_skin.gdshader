shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled;
// Skin: painted once for everybody, toned for each. The face is lit as one smooth egg, so that no shadow breaks up on it.
#include "star_light.gdshaderinc"
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 tone : source_color = vec3(1.0);
uniform vec3 blush : source_color = vec3(0.95, 0.45, 0.38);
uniform vec3 hair : source_color = vec3(0.1);            // the colour of what grows on the scalp, where the face is see-through
uniform float is_face = 0.0;
uniform float bump = 0.6;
varying vec3 egg;
varying vec3 rest;

void vertex() {
	rest = VERTEX;
	egg = CUSTOM0.xyz;
}

void fragment() {
	vec4 p = texture(paint, UV);
	vec3 n = normalize(NORMAL);
	NORMAL_MAP = texture(bumps, UV).xyz;
	NORMAL_MAP_DEPTH = bump;
	float grown = is_face * clamp((1.0 - p.a) * 1.1, 0.0, 1.0);
	ALBEDO = mix(p.rgb * tone, hair * 0.55, grown);
	EMISSION = rim_of(n, VIEW, ALBEDO, 0.55 * (1.0 - grown)) + vec3(mods.x);
	ROUGHNESS = 1.0;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float f = min(ramp_of(d + 0.12, 0.10), mix(0.52 * is_face, 1.0, smoothstep(0.15, 0.85, ATTENUATION)));          // what hair throws on a face stays light
	vec3 dark = vec3(0.86, 0.66, 0.66) * shade_color * 1.25;
	DIFFUSE_LIGHT += fall(vec3(1.04, 1.01, 0.99), dark, vec3(0.16, 0.02, 0.0), f) * LIGHT_COLOR * 0.318;
}
