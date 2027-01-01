shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Smoke, embers, leaves, birds, fireflies and motes. Each instance lives its whole looping life in here,
// so a hundred of them cost the processor nothing.
// INSTANCE_CUSTOM: x = kind, y = phase 0..1, z = life in seconds, w = size. The transform is where it starts.
// Kinds: 0 smoke, 1 ember, 2 leaf, 3 bird, 4 firefly, 5 dust, 6 steam, 7 spray, 8 falling snow or ash, 9 what falls from the trees in spring and autumn
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform vec3 season = vec3(0.0);
uniform vec3 sky_light : source_color = vec3(1.0);

varying flat vec3 tint;
varying flat float solid;
varying flat vec2 wing;       // 1 for a bird, and how far the wings are up
varying flat vec2 puff;       // 1 for smoke, and which puff

float rnd(float n) { return fract(sin(n * 91.345) * 47453.5453); }

void vertex() {
	float kind = INSTANCE_CUSTOM.x;
	float life = INSTANCE_CUSTOM.z;
	float run = TIME / life + INSTANCE_CUSTOM.y;
	float t = fract(run);
	float n = rnd(floor(run) + INSTANCE_CUSTOM.y * 17.0);
	float m = rnd(floor(run) * 1.7 + INSTANCE_CUSTOM.y * 31.0);
	vec3 at = vec3(0.0);
	float size = INSTANCE_CUSTOM.w;
	float spin = 0.0;
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	solid = 1.0;
	tint = base * sky_light;
	float flap = 1.0;
	vec2 drift = vec2(0.0);
	if (kind < 0.5 || kind > 5.5 && kind < 6.5) {                 // smoke and steam
		float up = kind < 0.5 ? 4.6 : 1.5;
		at = vec3((n - 0.5) * 0.25 + t * t * 1.5 + sin(t * 7.0 + n * 6.0) * 0.12, t * up, (m - 0.5) * 0.25);
		size *= 0.45 + t * 1.5;
		solid = (1.0 - t) * (kind < 0.5 ? 0.55 : 0.4) * smoothstep(0.0, 0.08, t);
		size *= 1.35;
		drift = vec2(1.0, n);
	} else if (kind < 1.5) {                                      // ember
		at = vec3((n - 0.5) * 0.4 + sin(t * 9.0 + n * 9.0) * 0.18 + t * 0.4, t * (1.3 + m * 1.6), (m - 0.5) * 0.4);
		size *= 1.0 - t * 0.7;
		tint = base * 2.2;
		solid = step(t, 0.55 + n * 0.45);
	} else if (kind < 2.5 || kind > 8.5) {                                      // leaf
		at = vec3(t * 13.0 + sin(t * 11.0 + n * 6.0) * 0.8, (1.0 - t) * (3.0 + m * 3.0) + abs(sin(t * 14.0 + n * 5.0)) * 0.35, (n - 0.5) * 9.0 + t * 3.0);
		spin = t * 21.0 + n * 6.0;
		flap = 0.35 + 0.65 * abs(cos(t * 24.0 + m * 6.0));
		if (kind > 8.5) {
			solid = step(INSTANCE_CUSTOM.y + 0.01, max(season.y, season.x * 0.6));
			tint = mix(tint, vec3(0.86, 0.50, 0.58) * sky_light, step(season.y, season.x));
		}
	} else if (kind < 3.5) {                                      // bird
		float a = run * 6.2831;
		at = vec3(cos(a) * (9.0 + INSTANCE_CUSTOM.y * 6.0), sin(a * 2.0) * 0.8, sin(a) * 5.0);
		flap = 1.0;
		solid = 1.0 - step(0.55, night);
	} else if (kind < 4.5) {                                      // firefly
		at = vec3(sin(run * 6.28 + n) * 1.3, sin(run * 11.0) * 0.35, cos(run * 4.0) * 1.0);
		solid = step(0.5, night) * step(0.35, fract(TIME * 0.45 + INSTANCE_CUSTOM.y * 3.0));
		tint = base * 2.4;
	} else if (kind < 5.5) {                                      // dust in the sun
		at = vec3(t * 2.0 - 1.0 + n, sin(t * 5.0 + n * 6.0) * 0.5, m * 1.4);
		solid = (1.0 - night) * 0.8 * sin(t * 3.14159);
	} else if (kind > 7.5) {                                       // snow, ash
		at = vec3(sin(t * 6.0 + n * 6.28) * 0.9 + t * 1.6, (1.0 - t) * 11.0, cos(t * 5.0 + m * 6.28) * 0.7);
		solid = smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.94, 1.0, t));
	} else {                                                       // spray at the foot of a spout
		at = vec3((n - 0.5) * 1.4 * t, t * (1.0 - t) * 2.2 * m, (m - 0.2) * t);
	}
	vec2 q = VERTEX.xy * size;
	wing = vec2(0.0);
	puff = drift;
	tint = max(tint, base * 0.22);       // a leaf in the dark is a dark leaf, not a hole
	if (kind > 2.5 && kind < 3.5) {
		wing = vec2(1.0, sin(TIME * 9.0 + INSTANCE_CUSTOM.y * 40.0) * step(0.3, fract(TIME * 0.11 + INSTANCE_CUSTOM.y * 5.0)));
	} else {
		q = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * vec2(q.x * flap, q.y);
	}
	VERTEX = at + INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float shape = 1.0;
	ALBEDO = tint;
	if (wing.x > 0.5) {                                            // a thin V that opens and closes
		vec2 q = UV - 0.46;
		float line = abs(-abs(q.x) * wing.y * 0.75 - q.y * 0.9);
		shape = smoothstep(0.0, 0.02, 0.085 - abs(q.x) * 0.07 - line);
	} else if (puff.x > 0.5) {                                     // three soft lobes, lit from above
		float turn = puff.y * 6.28;
		float a = length(p - vec2(cos(turn), sin(turn)) * 0.30) / 0.68;
		float b = length(p + vec2(cos(turn + 0.9), sin(turn + 0.9)) * 0.36) / 0.60;
		float c = length(p - vec2(cos(turn + 2.2), sin(turn + 2.2)) * 0.34) / 0.58;
		shape = 1.0 - (min(1.0, a * a) * min(1.0, b * b) * min(1.0, c * c));
		shape = shape * shape * 0.8;
		ALBEDO = tint * mix(1.0, 0.70, smoothstep(-0.6, 0.7, p.y));
	} else {
		shape = smoothstep(1.0, 0.55, length(p * vec2(1.0, 1.35)));
	}
	ALPHA = solid * shape;
}
