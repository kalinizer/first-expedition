shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled, alpha_to_coverage;

// A figure with a real body. Every surface is a ramp of the person's palette, from its deepest shadow to its glint, and light runs along the
// ramp: soft on cloth and skin, with a sky in it on steel. Faces and hair bring pictures (assets/figures/skin, made by tools/figures/heads).
uniform sampler2D palette_lut : source_color, filter_nearest, repeat_disable;
uniform sampler2D face_art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D detail_art : filter_linear_mipmap, repeat_enable;           // R hair, G cloth, B leather, A steel
#include "live_common.gdshaderinc"
uniform vec3 sun = vec3(-0.42, 0.62, 0.66);
uniform float keep = 0.20;                               // how much of their own color people keep however dark the place is
uniform float edge = 0.40;                               // the light along the side the sun is on, which sets people off from the ground
uniform vec3 edge_color : source_color = vec3(1.0, 0.92, 0.80);
instance uniform float row : instance_index(0) = 0.0;
instance uniform vec3 tint : instance_index(2) = vec3(1.0);
instance uniform vec3 lamp : instance_index(5) = vec3(0.0);       // what the lamps of the base throw on them
instance uniform vec2 lampside : instance_index(6) = vec2(0.0);  // and from where, as the picture sees it
instance uniform vec3 kept : instance_index(8) = vec3(0.5, 0.1, 0.1);      // the colour of whoever had this before
instance uniform vec3 iris : instance_index(9) = vec3(0.20, 0.09, 0.03);
varying vec3 turned;
varying flat vec3 what;
varying float open;                                      // how little of the sky is hidden by the figure itself
varying flat vec3 front;
varying float above;                                     // how high over the ground the corner is
instance uniform vec4 boots : instance_index(12) = vec4(0.0);   // mud, blood or snow on them, and how much
varying vec3 rest;
varying flat float mirrored;                              // 1 for a left-hander, whose figure is drawn in a mirror

void vertex() {
	mirrored = determinant(mat3(MODEL_MATRIX)) < 0.0 ? 1.0 : 0.0;
	if (UV2.y > 0.001) {
		VERTEX = hang(VERTEX, NORMAL, UV2.y, mat3(MODEL_MATRIX));
		NORMAL = inverse(mat3(MODEL_MATRIX)) * (leaned * vec3(0.0, 0.5, 0.86));
	}
	turned = upright * (mat3(MODEL_MATRIX) * NORMAL);
	what = floor(COLOR.rgb * 16.0 + 0.5);
	open = COLOR.a;
	rest = vec3(UV, UV2.x);
	VERTEX = face_of(VERTEX, what.b, UV, CUSTOM0.xyz);
	above = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - MODEL_MATRIX[3].y;
	front = mat3(VIEW_MATRIX) * normalize(vec3(INV_VIEW_MATRIX[2].x, 0.8, INV_VIEW_MATRIX[2].z));
}

// 26. What got on their clothes: drops in the cloth over the front and the arms, thickest at the chest. much: boots.a over 1
float stained(vec3 at, float much_of) {
	vec3 q = at * 15.0;
	float n = sin(q.x * 1.7 + sin(q.y * 1.3) * 1.6) * sin(q.y * 1.9 + sin(q.z * 1.7 + q.x) * 1.4) * 0.5 + 0.5;
	float fine = sin(q.x * 5.3 + q.z * 2.0) * sin(q.y * 4.7 - q.x) * 0.5 + 0.5;
	return smoothstep(0.0, 0.10, n * 0.7 + fine * 0.3 - (1.0 - 0.34 * much_of)) * 0.85;
}

// 294. A monster's own: a few cuts that run down, and drops beside them. much_of: 0 to 1.
float runs(vec3 at, float much_of) {
	vec3 q = at * 15.0;
	float down = sin(q.x * 1.9 + 1.3 * sin(q.y * 0.35)) * sin(q.z * 1.6 + q.x * 0.7) * 0.5 + 0.5;
	float where = sin(q.y * 0.55 + q.x * 0.8 + 1.0) * 0.5 + 0.5;
	float fine = sin(q.x * 5.3 + q.z * 2.0) * sin(q.y * 4.7 - q.x) * 0.5 + 0.5;
	float n = down * 0.55 + where * 0.33 + fine * 0.12;
	return smoothstep(0.0, 0.03, n - (1.0 - 0.32 * much_of));
}

vec3 step_color(float ramp, float s) {
	float m = ramp < 0.5 ? 0.0 : (ramp - 1.0) * 5.0 + clamp(s, 0.0, 4.0) + 1.0;
	return texelFetch(palette_lut, ivec2(int(mod(m, 16.0)), int(row) * 3 + int(m / 16.0)), 0).rgb;
}

// Anywhere along a ramp: 0 the deepest shadow, 4 the glint.
vec3 along(float ramp, float s) {
	float a = clamp(floor(s), 0.0, 3.0);
	return mix(step_color(ramp, a), step_color(ramp, a + 1.0), clamp(s - a, 0.0, 1.0));
}

// How lit a face or a bare neck is: one soft shadow on the side away from the sun, which gives it its form.
float skin_light(vec3 n, float sky) {
	float t = dot(n, normalize(vec3(-0.60, 0.46, 0.52))) * 0.5 + 0.5;
	return smoothstep(0.44, 0.70, t) * mix(0.45, 1.0, smoothstep(0.05, 0.50, sky));
}

void fragment() {
	if (mods.y > grain(FRAGCOORD.xy)) {
		discard;
	}
	float ramp = what.r;
	float how = what.b;
	bool facing = FRONT_FACING != (mirrored > 0.5);          // a mirror turns every face's winding round
	vec3 n = normalize(turned) * (facing || how == 14.0 || how == 1.0 ? 1.0 : -1.0);
	vec3 s = normalize(sun);
	float lit = dot(n, s);
	float shut_out = mix(0.35, 1.0, open);
	float t = clamp(lit * 0.5 + 0.5, 0.0, 1.0);
	vec3 half_way = normalize(s + vec3(0.0, 0.0, 1.0));
	float shine = max(dot(n, half_way), 0.0);
	float near = 1.0 - smoothstep(0.004, 0.02, length(fwidth(rest)));      // from afar only the large forms count
	vec3 c;
	vec3 own = vec3(0.0);                                 // light of its own
	float a = 1.0;
	if (how >= 9.0 && how <= 13.0) {
		vec4 p = texture(face_art, rest.xy);
		if (how == 9.0) {
			float soft = skin_light(n, open);
			vec3 light = mix(step_color(1.0, 3.0), step_color(1.0, 4.0), 0.30 * soft);
			vec3 dark = mix(step_color(1.0, 2.0), step_color(1.0, 1.0), 0.18);
			c = mix(dark, light, soft) * p.rgb * 1.25;
			c += c * vec3(0.22, 0.02, -0.02) * (1.0 - abs(soft * 2.0 - 1.0));
		} else if (how == 10.0) {
			c = step_color(2.0, 0.0) * 0.55;
			a = p.a;
		} else if (how == 11.0) {
			c = along(2.0, 0.7 + p.r);
			a = p.a;
		} else if (how == 12.0) {
			c = iris * p.r * 2.4 + vec3(p.g) * 0.95;
			a = p.a;
		} else {
			c = p.rgb * vec3(1.0, 0.96, 0.90) * mix(mix(0.10, 1.0, open), 0.80, smoothstep(0.45, 0.70, p.b) * smoothstep(0.0, 0.05, open));       // a closed mouth is dark inside
		}
	} else if (how == 14.0) {
		float hair = texture(detail_art, rest.xy * vec2(0.5, 0.16)).r - 0.5;
		float tone = (what.g - 7.0) * 0.10;
		float k = 0.75 + 1.75 * smoothstep(0.30, 0.90, t) * mix(0.45, 1.0, open) + tone + hair * 0.95;
		float band = smoothstep(0.80, 0.97, shine + hair * 0.16) * open;
		c = along(2.0, k * mix(0.55, 1.0, open)) + step_color(2.0, 4.0) * band * 0.42;
	} else {
		vec2 at = vec2(rest.x + rest.z * 0.8, rest.y);
		vec4 d = (texture(detail_art, at * 2.6) - 0.5) * near;
		float fixed_step = what.g - 1.0;
		bool ice = how == 3.0 && ramp == 2.0;
		if (how == 3.0 && !ice && !facing) {
			ramp = 5.0;
			shut_out *= 0.75;
		}
		if ((ramp == 7.0 || ramp == 8.0) && how != 2.0) {
			// Steel and gold: a bright sky, a dark band where the land begins, and a little light from below
			vec3 r = reflect(vec3(0.0, 0.0, -1.0), n);
			float h = r.y + d.a * 0.30;
			float sky = 1.55 + 1.35 * smoothstep(0.0, 0.65, h) - 0.7 * smoothstep(0.62, 0.95, h) - 1.25 * exp(-pow((h + 0.24) / 0.17, 2.0)) - 0.35 * smoothstep(-0.45, -0.95, h);
			float k = (how == 4.0 ? 0.66 : 1.0) * sky * (0.62 + 0.55 * t) * shut_out;
			if (fixed_step >= 0.0) {
				k = mix(k, fixed_step, 0.6);
			}
			if (look.w > 0.5) {
				k = min(k, 2.0) - step(0.80, grain(rest.xy * 55.0 + rest.z * 31.0 + 7.0));       // kept badly: dull, and nicked always in the same places
			}
			c = along(ramp, k);
			own = step_color(ramp, 4.0) * pow(shine, 60.0) * 0.8 * open * (look.w > 0.5 ? 0.2 : 1.0);
		} else if (ice) {
			// Ice: it bends the light behind it, is brightest at its edges, holds white veins and wears snow where it looks up
			vec3 r = refract(vec3(0.0, 0.0, -1.0), n, 0.76);
			float deep = 0.5 + 0.5 * sin(rest.y * 23.0 + r.x * 6.0 + d.a * 5.0 + rest.x * 9.0);
			float vein = smoothstep(0.22, 0.40, d.a + d.g * 0.5) * 0.9;
			float rim_ = pow(1.0 - clamp(n.z, 0.0, 1.0), 2.0);
			float k = fixed_step >= 0.0 ? fixed_step : 0.75 + 1.35 * t * shut_out + deep * 0.55 + rim_ * 1.25 + vein;
			c = along(2.0, k);
			c = mix(c, step_color(4.0, 3.6), smoothstep(0.62, 0.92, n.y + d.g * 0.5) * 0.75 * open);
			own = step_color(2.0, 4.0) * pow(shine, 38.0) * 1.1 * open + along(2.0, 2.0) * 0.10;
		} else if (ramp > 8.5) {
			c = along(ramp, fixed_step >= 0.0 ? fixed_step : 1.6 + 2.2 * t);
		} else {
			float grain_ = ramp == 6.0 ? d.b * 1.5 : ramp == 1.0 ? (how == 2.0 ? d.b * 0.9 : 0.0) : ramp == 2.0 ? d.r : d.g * 1.0;
			float soft = mix(smoothstep(0.34, 0.60, t + grain_ * 0.10), t, 0.45);
			float k = 0.55 + 2.45 * soft * shut_out + grain_ * 0.9 - (how == 4.0 ? 0.6 : 0.0);
			if (ramp == 1.0 && how == 4.0) {                  // scales, each lit from above and dark where the next one covers it
				vec2 p = at * vec2(17.0, 23.0);
				p.x += mod(floor(p.y), 2.0) * 0.5;
				vec2 f = fract(p) - 0.5;
				float rim_ = smoothstep(0.30, 0.56, length(f * vec2(1.0, 1.15) + vec2(0.0, 0.16)));
				k = 0.75 + 2.10 * smoothstep(0.26, 0.86, t) * shut_out + d.g * 0.7 + (f.y * 0.55 - rim_ * 0.75) * near * (0.4 + 0.6 * t);
			} else if (ramp == 1.0) {
				k = how == 2.0 ? 0.70 + 1.95 * smoothstep(0.26, 0.86, t) * shut_out + grain_ * 0.6 + d.g * 1.1 + d.a * 0.8 : 1.70 + 1.60 * skin_light(n, open * 0.62);
			}
			if (fixed_step >= 0.0) {
				k = fixed_step + (soft - 0.6) * 0.9;
			}
			c = along(ramp, k);
			if (ramp == 1.0) {
				c += c * vec3(0.20, 0.02, -0.02) * (1.0 - abs(skin_light(n, open * 0.62) * 2.0 - 1.0)) * (how == 2.0 || how == 4.0 ? 0.0 : 1.0);
			} else if (ramp == 6.0) {
				c += step_color(6.0, 4.0) * smoothstep(0.86, 0.99, shine + d.b * 0.10) * 0.32 * open;
			}
		}
	}
	if (how > 14.5) {                        // a strip of somebody else's cloth, or linen
		c = (how < 15.5 ? kept : vec3(0.72, 0.66, 0.53)) * (0.60 + 0.62 * t * shut_out);
	}
	c *= tint;
	float rim = pow(1.0 - clamp(n.z, 0.0, 1.0), 3.0) * smoothstep(0.0, 0.6, dot(normalize(n.xy + vec2(1e-4)), normalize(s.xy)));
	NORMAL = normalize(front);
	if (boots.a > 9.0) {                                    // a monster that bleeds: nothing on its feet, and all over
		c = mix(c, boots.rgb, runs(rest, boots.a - 10.0));
	} else {
		c = mix(c, boots.rgb, min(boots.a, 0.9) * (1.0 - smoothstep(0.45, 0.68, above)));
		if (boots.a > 1.0) {
			c = mix(c, boots.rgb, stained(rest, boots.a - 1.0) * smoothstep(0.45, 0.6, above) * (1.0 - smoothstep(1.35, 1.5, above)));
		}
	}

	ALBEDO = mix(c, vec3(1.0), mods.x);
	EMISSION = c * keep + (c * 1.1 + vec3(0.03)) * edge_color * rim * edge * open + own * 0.6 + c * mods.w * (ramp > 8.5 && how < 9.0 ? 1.7 : 0.10) + vec3(mods.x * 0.5) + c * mods.z
		+ c * lamp * (1.0 + clamp(dot(n.xy, lampside), 0.0, 1.0) * 1.4);
	ROUGHNESS = 1.0;
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = rest.xy * vec2(1024.0);
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT) * 0.75 + 0.25, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
}
