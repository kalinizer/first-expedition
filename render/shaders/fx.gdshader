shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// Every effect of a fight in one draw call: each instance is one flat card and draws one shape, worked out per
// art pixel. INSTANCE_CUSTOM: x = shape, y = progress 0..1, z = seed 0..1, w = how solid (0 light, 1 paint).
//
// The hard shapes (arc, star, cut, ring, lines) are drawn like ink on a cel: a white core, one band of colour, and
// a clean edge. They cover what is behind them instead of adding to it, so the colour survives on bright ground.
uniform sampler2D noise : filter_nearest, repeat_enable;

varying flat vec4 info;
varying flat vec4 tint;
varying flat vec2 cells;
varying flat vec2 middle;      // where the card sits on the screen, for the speed lines

float rnd(float n) { return fract(sin(n * 78.233) * 43758.5453); }

// A star with four long points; r shrinks it. Below 1 is inside.
float star(vec2 p, float r, float pinch) {
	vec2 q = pow(abs(p) / max(r, 0.001), vec2(pinch));
	return q.x + q.y;
}

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	middle = clip.xy / clip.w * 0.5 + 0.5;
	info = INSTANCE_CUSTOM;
	tint = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
	cells = max(vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)) * (INSTANCE_CUSTOM.x > 10.5 && INSTANCE_CUSTOM.x < 11.5 ? 90.0 : 25.0), vec2(4.0));      // the speed lines hang close to the lens
}

void fragment() {
	vec2 uv = (floor(UV * cells) + 0.5) / cells;
	vec2 p = vec2(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0);
	float d = length(p);
	float a = atan(p.y, p.x);
	float t = info.y;
	float k = 0.0;            // how much of the colour
	float hot = 0.0;          // how far toward white
	float body = info.w;      // how much it covers
	float metres = cells.x / 50.0;                 // half the card
	int shape = int(info.x + 0.5);
	if (shape == 0) {                              // soft light. Smooth, because banding reads as dirt
		vec2 s = UV * 2.0 - 1.0;
		float f = max(0.0, 1.0 - dot(s, s));
		k = f * f * f;
	} else if (shape == 1) {                       // the arc of a swing: a crescent that runs round and thins out
		float ang = (a + 1.45) / 2.9;                // 0..1 from the start to the end of the swing
		float head = clamp(0.35 + t * 2.4, 0.0, 1.0);
		float tail = clamp(t * 2.0 - 0.75, 0.0, 1.0);
		float along = clamp((ang - tail) / max(0.05, head - tail), 0.0, 1.0);
		float w = 0.42 * pow(sin(clamp(ang, 0.0, 1.0) * 3.1416), 1.4) * (0.15 + 0.85 * along) * (1.0 - t * 0.75);
		float in_edge = 0.97 - w;
		bool on = ang > tail && ang < head && d > in_edge && d < 0.97;
		// two hair lines inside the crescent, where the air is torn
		float hair = abs(d - (in_edge - 0.09)) < 0.018 && ang > tail + 0.12 && ang < head - 0.10 || abs(d - (in_edge - 0.19)) < 0.012 && ang > tail + 0.22 && ang < head - 0.22 ? 1.0 : 0.0;
		k = on ? 1.0 : hair * 0.8 * step(t, 0.7);
		hot = on ? step(in_edge + w * 0.42, d) : 0.0;
		body = max(body, 0.85);
	} else if (shape == 2) {                       // where steel lands: a four pointed star that snaps shut, with ticks thrown off it
		float c = cos(info.z * 1.1 - 0.55); float s = sin(info.z * 1.1 - 0.55);
		vec2 q = mat2(vec2(c, s), vec2(-s, c)) * p;
		float r = (1.0 - t * t) * 0.98;
		float in_star = min(star(q, r, 0.50), star(vec2(q.x + q.y, q.x - q.y) * 0.7071, r * 0.52, 0.52));
		k = in_star < 1.0 ? 1.0 : 0.0;
		hot = in_star < 0.86 ? 1.0 : 0.0;
		float ray = a * 1.4324 + info.z * 9.0;       // nine ticks round the star
		float id = floor(ray);
		float from = 0.34 + 0.40 * t + 0.18 * rnd(id + info.z * 7.0);
		if (k < 0.5 && rnd(id * 1.7 + info.z) > 0.35 && abs(fract(ray) - 0.5) < 0.055 / max(d, 0.2) * (1.0 - t) && d > from && d < from + 0.24) {
			k = 1.0;
			hot = 0.35;
		}
		body = max(body, 0.9);
	} else if (shape == 3) {                       // smoke and dust: a round puff in three flat tones, eaten away by noise
		float rag = texture(noise, vec2(a * 0.11 + info.z, info.z * 5.0)).r;
		float r = d / (0.62 + 0.38 * rag);
		float eaten = texture(noise, uv * 0.42 + vec2(info.z * 3.7, t * 0.12)).r;
		k = r < 1.0 && eaten > t * 1.15 - 0.08 + 0.35 * max(0.0, r - 0.6) ? 0.9 : 0.0;
		float lit = p.y * 0.8 - p.x * 0.4 + (rag - 0.5) * 0.5;
		hot = lit > 0.25 ? 0.26 : lit > -0.15 ? 0.11 : 0.0;
	} else if (shape == 4) {                       // a flame
		float lick = texture(noise, vec2(uv.x * 0.20 + info.z, uv.y * 0.22 + TIME * 0.55)).r;
		float heat = 1.0 - abs(p.x) * (1.25 + 1.5 * (1.0 - uv.y)) - (1.0 - uv.y) * 0.72 + (lick - 0.5) * 0.85;
		k = heat > 0.12 ? 1.0 : 0.0;
		hot = heat > 0.62 ? 1.0 : heat > 0.38 ? 0.45 : 0.0;
	} else if (shape == 5) {                       // a column of light standing on the ground
		float w = mix(0.95, 0.30, t);
		float edge = 1.0 - smoothstep(w * 0.30, w, abs(p.x));
		k = edge * edge * (0.25 + 0.75 * uv.y) * (1.0 - t * t);
		hot = abs(p.x) < w * 0.22 ? 0.75 : 0.05;
	} else if (shape == 6) {                       // a ring running outward over the ground: one clean line and a thinner one behind it
		float r = 0.15 + 0.83 * (1.0 - pow(1.0 - t, 2.6));
		float w = (0.17 * (1.0 - t) + 0.025) / metres;
		float o = abs(d - r);
		k = o < w ? 1.0 : abs(d - r * 0.86) < w * 0.35 ? 0.7 : 0.0;
		k *= 1.0 - smoothstep(0.55, 1.0, t);
		hot = o < w * 0.45 ? 0.75 : 0.0;
		body = max(body, 0.7);
	} else if (shape == 7) {                       // a streak behind something fast; x runs from tail to head
		float w = uv.x * uv.x * 0.9 + 0.08;
		k = abs(p.y) < w ? uv.x * (1.0 - t) : 0.0;
		hot = abs(p.y) < w * 0.45 ? uv.x : 0.0;
		body = max(body, 0.35);
	} else if (shape == 8) {                       // a crack in the ground
		float n = texture(noise, uv * 0.35 + vec2(info.z * 7.3, info.z * 3.1)).r;
		float rays = abs(sin(a * 4.5 + info.z * 6.0 + (n - 0.5) * 2.2));
		k = rays < 0.13 * (1.1 - d) + 0.02 && d < 0.95 && d > 0.08 ? 1.0 - smoothstep(0.6, 1.0, t) : 0.0;
	} else if (shape == 9) {                       // sparkles rising inside a tall card: little four pointed stars
		vec2 g = vec2(uv.x * 5.0, uv.y * 8.0 + t * 6.0);
		vec2 id = floor(g);
		float h = fract(sin(dot(id, vec2(12.9, 78.2)) + info.z * 40.0) * 43758.5);
		float s = star(fract(g) * 2.0 - 1.0, 0.35 + 0.6 * h, 0.55);
		k = h > 0.70 && s < 1.0 ? sin(t * 3.1416) : 0.0;
		hot = s < 0.7 ? 1.0 : 0.2;
	} else if (shape == 10) {                      // a doorway of light, for the gate home and arrivals
		float n = texture(noise, uv * 0.35 + vec2(info.z * 7.3, info.z * 3.1)).r;
		float in_door = max(abs(p.x) / 0.82, abs(p.y));
		float swirl = 0.5 + 0.5 * sin(p.y * 9.0 + n * 5.0 - TIME * 6.0);
		float open = 1.0 - smoothstep(0.0, 0.12, abs(p.x) - 0.82 * min(1.0, t * 5.0));
		k = (in_door < 0.86 ? 0.35 + 0.35 * step(0.55, swirl) : in_door < 1.0 ? 1.0 : 0.0) * open;
		hot = in_door > 0.86 ? 0.5 : 0.15 * swirl;
	} else if (shape == 11) {                      // speed lines, from the edge of the picture toward the blow. z picks the set
		float n = 84.0;
		float ray = (a / 6.28318 + 0.5) * n;
		float id = floor(ray) + floor(t * 3.0) * 53.0;            // redrawn three times, on threes, like the real thing
		vec2 v = SCREEN_UV - middle;
		vec2 room = vec2(v.x > 0.0 ? 1.0 - middle.x : middle.x, v.y > 0.0 ? 1.0 - middle.y : middle.y);
		float out_there = max(abs(v.x) / max(room.x, 0.12), abs(v.y) / max(room.y, 0.12));     // 1 at the edge of the picture
		float from = 0.50 + 0.38 * rnd(id + info.z * 31.0) + t * 0.12;
		float grow = clamp((out_there - from) / 0.55, 0.0, 1.0);
		k = rnd(id * 2.3 + info.z * 11.0) > 0.45 && abs(fract(ray) - 0.5) < 0.46 * grow ? 1.0 - smoothstep(0.5, 1.0, t) : 0.0;
		hot = 0.6;
		body = max(body, 0.6);
	} else if (shape == 12) {                      // one straight cut across somebody: a long thin lens
		float run = clamp(t * 4.0, 0.0, 1.0);
		float w = max(0.0, 1.0 - p.x * p.x) * (1.0 - smoothstep(0.35, 1.0, t));
		k = abs(p.y) < w && uv.x < run ? 1.0 : 0.0;
		hot = abs(p.y) < w * 0.55 ? 1.0 : 0.0;
		body = max(body, 0.95);
	}
	if (k < 0.004) {
		discard;
	}
	vec3 c = mix(tint.rgb, vec3(1.0), hot * 0.92) * (1.0 + 0.4 * (1.0 - body));
	float alpha = k * tint.a;
	ALBEDO = c * alpha;
	ALPHA = alpha * body;
}
