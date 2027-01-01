shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// Flat marks on the ground: blob shadows, attack warnings, the flare ring, the portal, order markers.
// COLOR = tint. INSTANCE_CUSTOM: x = kind (0 shadow, 1 disc warning, 2 bar warning, 3 ring, 4 portal, 5 footing under a unit, 6 an inked arc that closes),
// y = fill 0..1 (for a ring, where the line starts), z = aspect, w = half-size in metres.
varying flat vec4 info;
uniform sampler2D hills : filter_linear, repeat_disable;       // metres of height for every whole metre of the field, see GroundMarks.lie_on
uniform vec2 field = vec2(0.0);                                 // corners of it both ways, 0 for level ground

float rise(vec2 p) {
	return textureLod(hills, (p + 0.5) / field, 0.0).r;
}

void vertex() {
	info = INSTANCE_CUSTOM;
	if (field.x > 0.0) {                 // a wide one lies on the slope instead of going into it
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		w.y += rise(w.xz) - rise(MODEL_MATRIX[3].xz);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float metres = info.w > 1.01 ? info.w : 0.0;
	float d = length(p);
	float px = max(fwidth(d), 0.0005);         // one pixel of the screen
	float a = 0.0;
	// Instance colours arrive as written, in sRGB; the renderer works in linear light
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	if (info.x < 0.5) {
		a = 0.42 * smoothstep(1.0, 0.45, d);
	} else if (info.x < 1.5) {
		// The ring says where, the filling says when. Hatching keeps it readable on red earth
		float m = max(metres, 1.0);
		float hatch = step(0.5, fract((p.x + p.y) * m * 0.9 - TIME * 0.9));
		float line = 0.10 / m;
		float inner = info.y;
		a = (d > 1.0 - line * 1.6 ? 1.0 : d < inner ? 0.50 + 0.10 * hatch : 0.17 + 0.13 * hatch) * smoothstep(1.0, 1.0 - 2.0 * px, d);
		a = d < 1.0 ? mix(a, 0.95, clamp((line - abs(d - inner)) / px + 0.5, 0.0, 1.0)) : a;
		c = d > 1.0 - line * 1.6 || abs(d - inner) < line ? mix(c, vec3(1.0, 0.82, 0.70), 0.30 + 0.70 * smoothstep(0.75, 1.0, info.y)) : c;
	} else if (info.x < 2.5) {
		vec2 e = vec2(1.0 - abs(p.x), (1.0 - abs(p.y)) / info.z);
		float arrow = step(0.5, fract(UV.x * info.z * 0.8 - abs(p.y) * 0.45 - TIME * 1.6));
		bool filled = UV.x < info.y;
		a = min(e.x, e.y) < 0.012 ? 1.0 : filled ? 0.48 + 0.12 * arrow : 0.14 + 0.18 * arrow;
		c = min(e.x, e.y) < 0.012 || abs(UV.x - info.y) < 0.012 ? mix(c, vec3(1.0, 0.82, 0.70), 0.30 + 0.70 * smoothstep(0.75, 1.0, info.y)) : c;
	} else if (info.x < 3.5) {
		float dash = step(0.35, fract(atan(p.y, p.x) * 3.8197 + TIME * 0.5));
		a = mix(0.05 + 0.14 * smoothstep(0.35, 1.0, d), 0.35 + 0.6 * dash, smoothstep(info.y - px, info.y + px, d)) * smoothstep(1.0, 1.0 - 2.0 * px, d);
	} else if (info.x < 4.5) {
		float ang = atan(p.y, p.x);
		float swirl = 0.5 + 0.5 * sin(ang * 5.0 + d * 9.0 - TIME * 7.0);
		a = d > 1.0 ? 0.0 : d > 0.9 ? 0.95 : 0.35 + 0.45 * step(0.55, swirl);
	} else if (info.x > 5.5) {
		// One stroke of a brush, thick in the middle, dry at both ends. It opens from where the blow comes
		float ang = atan(p.y, p.x) / 3.14159265;
		float along = abs(ang) / max(info.y, 0.02);
		float thick = 0.17 * sqrt(max(0.0, 1.0 - along * along));
		float ragged = 0.022 * sin(ang * 41.0) + 0.016 * sin(ang * 97.0 + 1.3);
		float dry = step(0.30, fract(d * 23.0 + sin(ang * 13.0) * 0.6)) + step(along, 0.55);
		a = along < 1.0 && abs(d - 0.82) < thick + ragged * (thick * 5.0) ? 0.96 * min(dry, 1.0) : 0.0;
	} else {
		// Underfoot, and not by colour alone: ours whole, the leader double, theirs in pieces, the one who left dotted. y says which
		a = mix(0.10, 0.75, smoothstep(0.80 - px, 0.80 + px, d)) * smoothstep(1.0, 1.0 - 2.0 * px, d);
		float turn = atan(p.y, p.x) / 6.2831853;
		if (info.y > 2.5) {
			a *= d > 0.7 ? step(0.55, fract(turn * 18.0)) : 1.0;
		} else if (info.y > 1.5) {
			a *= d > 0.7 ? step(0.42, fract(turn * 6.0)) : 1.0;
		} else if (info.y > 0.5) {
			a = max(a, d > 0.50 && d < 0.62 ? 0.75 : 0.0);
		}
	}
	ALBEDO = c;
	ALPHA = a * COLOR.a;
}
