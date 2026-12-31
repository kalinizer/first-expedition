shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;

// A figure with a real body, coloured like the drawn ones: every surface is a ramp of the person's palette, in two hard steps of light.
uniform sampler2D palette_lut : source_color, filter_nearest, repeat_disable;
#include "live_common.gdshaderinc"
uniform vec3 sun = vec3(-0.42, 0.62, 0.66);
// What sets people off from the ground they stand on: one hard line of light along the side the sun is on, and a little lift for the dark steps.
uniform float edge = 0.55;
uniform vec3 edge_color : source_color = vec3(1.0, 0.90, 0.74);
uniform float lift = 0.9;
instance uniform float row : instance_index(0) = 0.0;
instance uniform vec3 tint : instance_index(2) = vec3(1.0);
instance uniform vec3 lamp : instance_index(5) = vec3(0.0);       // what the lamps of the base throw on them
instance uniform vec2 lampside : instance_index(6) = vec2(0.0);  // and from where, as the picture sees it
varying vec3 turned;
varying flat vec3 what;
varying flat vec3 front;
varying vec3 rest;

void vertex() {
	turned = upright * (mat3(MODEL_MATRIX) * NORMAL);
	what = floor(COLOR.rgb * 16.0 + 0.5);
	rest = vec3(UV, UV2.x);
	VERTEX = face_of(VERTEX, what.b, UV);
	front = mat3(VIEW_MATRIX) * normalize(vec3(INV_VIEW_MATRIX[2].x, 0.8, INV_VIEW_MATRIX[2].z));
}

void fragment() {
	if (mods.y > grain(FRAGCOORD.xy)) {
		discard;
	}
	vec3 n = normalize(turned) * (FRONT_FACING ? 1.0 : -1.0);
	float lit = dot(n, normalize(sun));
	float ramp = what.r;
	float step_of = what.g - 1.0;
	if (step_of < 0.0) {
		vec2 cut = what.b == 2.0 ? vec2(0.30, 0.86) : vec2(0.12, 0.80);
		step_of = 1.0 + step(cut.x, lit) + step(cut.y, lit);
		if (what.b == 1.0) {
			step_of += step(0.45, lit);
		}
		if (what.b == 4.0) {
			step_of -= 1.0;
		}
		if (what.b == 3.0 && !FRONT_FACING) {
			ramp = 5.0;
			step_of = min(step_of, 2.0);
		}
		step_of = min(step_of, 4.0);
		if (look.w > 0.5 && ramp == 7.0) {
			// Kept badly: the shine is gone and the edge is nicked, always in the same places
			step_of = min(step_of, 2.0) - step(0.80, grain(rest.xy * 55.0 + rest.z * 31.0 + 7.0));
		}
	}
	float m = ramp < 0.5 ? 0.0 : (ramp - 1.0) * 5.0 + step_of + 1.0;
	vec3 c = texelFetch(palette_lut, ivec2(int(mod(m, 16.0)), int(row) * 3 + int(m / 16.0)), 0).rgb * tint;
	float dark = 1.0 - smoothstep(0.02, 0.22, dot(c, vec3(0.3, 0.55, 0.15)));
	c = c * (1.0 + lift * dark) + vec3(0.010, 0.009, 0.016) * lift * dark;
	float line = edge * step(length(n.xy), 1.01) * step(0.80, length(n.xy)) * step(0.30, dot(normalize(n.xy + vec2(1e-4)), normalize(sun.xy)));
	NORMAL = normalize(front);
	ALBEDO = mix(c, vec3(1.0), mods.x);
	EMISSION = (c * 1.1 + vec3(0.05)) * edge_color * line + c * mods.w * (ramp > 8.5 ? 1.7 : 0.10) + vec3(mods.x * 0.5) + c * mods.z
		+ c * lamp * (1.0 + clamp(dot(n.xy, lampside), 0.0, 1.0) * 1.4 * step(0.35, dot(n.xy, normalize(lampside + vec2(1e-4)))));
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT) * 0.75 + 0.25, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
}
