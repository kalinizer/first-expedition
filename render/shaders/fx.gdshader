shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// Every effect of a fight in one draw call: each instance is one flat card and draws one shape, worked out per
// art pixel. INSTANCE_CUSTOM: x = shape, y = progress 0..1, z = seed 0..1, w = how solid (0 light, 1 paint).
//
// The hard shapes (star, cut, ring, lines) are drawn like ink on a cel: a white core, one band of colour, and
// a clean edge. Blade light (arc, streak) has four bands and tears into streaks at the tail. They cover what is behind them instead of adding to it, so the colour survives on bright ground.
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

// Blade light is painted in flat bands, from the hot edge inward: white, light, the colour itself, deep. d runs 0..1 through them.
vec3 band(vec3 c, float d) {
	vec3 deep = c * c * 0.55 + c * 0.10;
	vec3 pale = c.r > c.b ? vec3(1.0, 0.86, 0.42) : vec3(0.82, 0.96, 1.0);      // fire pales to yellow, not to pink
	return d < 0.27 ? mix(c, vec3(1.0), 0.97) : d < 0.47 ? mix(c, pale, 0.55) : d < 0.75 ? c : deep;
}

float uv_up(vec2 uv) { return 1.0 - uv.y; }

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	middle = clip.xy / clip.w * 0.5 + 0.5;
	info = INSTANCE_CUSTOM;
	tint = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
	int kind = int(INSTANCE_CUSTOM.x + 0.5);
	float fine = kind == 11 ? 90.0 : kind == 1 || kind == 7 ? 56.0 : 25.0;      // the speed lines hang close to the lens; blade light has the grain of the people
	cells = max(vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)) * fine, vec2(4.0));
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
	vec3 paint = vec3(-1.0);                       // shapes that bring their own bands of colour
	if (shape == 0) {                              // soft light. Smooth, because banding reads as dirt
		vec2 s = UV * 2.0 - 1.0;
		float f = max(0.0, 1.0 - dot(s, s));
		k = f * f * f;
	} else if (shape == 1) {                       // the light a blade leaves: a crescent from behind the head down to the blow
		float s = min(1.0, t * 1.25);                // it is gone before the card is
		vec2 q = vec2(p.x * 0.940 + p.y * 0.342, (p.y * 0.940 - p.x * 0.342) * 1.24) + vec2(0.03, 0.0);      // the circle seen a little from the side
		float rad = length(q);
		float f = (2.75 - atan(q.y, q.x)) / 3.45;    // 0 where the swing began, 1 at the leading end
		float head = min(1.0, 0.52 + s * 2.4);
		float g = clamp(f / head, 0.0, 1.0);
		float w = 0.36 * pow(max(0.0, sin(pow(g, 1.9) * 3.1416)), 0.85) * (1.0 - s * s * 0.80);
		float inward = (0.95 - rad) / max(w, 0.001);
		float row = floor(rad * cells.x * 0.36);     // a pixel or two to a streak
		float torn = rnd(row + floor(info.z * 50.0));
		bool on = f > 0.0 && f < head && inward >= 0.0 && inward < 1.0 && w * cells.x > 2.4;
		on = on && g > torn * (0.72 * clamp(inward * 1.5 + 0.05, 0.0, 1.0) + 0.95 * s * s) + s * s * 0.42;
		// one hair of light runs ahead of the inner edge
		float hair = abs(rad - (0.95 - w - 0.055)) * cells.x * 0.5;
		bool thread = hair < 0.55 && g > 0.42 + s * 0.4 && g < 0.90 && s < 0.7;
		k = on || thread ? 1.0 : 0.0;
		paint = band(tint.rgb, on ? inward + s * 0.30 : 0.6);
		body = 1.0;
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
	} else if (shape == 5) {                       // a column of light: threads of it, motes climbing, no edge at the top
		float w = mix(0.95, 0.42, t);
		float thread = texture(noise, vec2(uv.x * 0.55 + info.z, uv.y * 0.03 - t * 0.10)).r;
		float edge = 1.0 - smoothstep(w * 0.12, w, abs(p.x));
		float up = smoothstep(0.0, 0.62, uv.y) * smoothstep(1.0, 0.97, uv.y + abs(p.x) * 0.03);
		k = edge * edge * (0.25 + 0.75 * smoothstep(0.35, 0.65, thread)) * up * (1.0 - t * t) * 0.62;
		hot = abs(p.x) < w * 0.12 ? 0.35 : 0.0;
		vec2 g = vec2(uv.x * 7.0, uv.y * 7.0 * cells.y / cells.x + t * 7.0);
		float h = fract(sin(dot(floor(g), vec2(12.9, 78.2)) + info.z * 40.0) * 43758.5);
		if (h > 0.86 && abs(p.x) < w * 0.8 && length(fract(g) - 0.5) < 0.20) {
			k = max(k, (1.0 - t) * smoothstep(0.0, 0.3, uv.y));
			hot = 0.8;
		}
	} else if (shape == 6) {                       // a ring running outward over the ground: one clean line and a thinner one behind it
		float r = 0.15 + 0.83 * (1.0 - pow(1.0 - t, 2.6));
		float w = (0.17 * (1.0 - t) + 0.025) / metres;
		float o = abs(d - r);
		k = o < w ? 1.0 : abs(d - r * 0.86) < w * 0.35 ? 0.7 : 0.0;
		k *= 1.0 - smoothstep(0.55, 1.0, t);
		hot = o < w * 0.45 ? 0.75 : 0.0;
		body = max(body, 0.7);
	} else if (shape == 7) {                       // the same light behind something that flies or stabs; x runs from tail to head
		float s = min(1.0, t * 1.1);
		float w = pow(max(0.0, sin(pow(uv.x, 2.6) * 3.1416)), 0.7) * (1.0 - s * 0.75);
		float out_there = abs(p.y) / max(w, 0.001);
		float torn = rnd(floor(uv.y * cells.y) + floor(info.z * 50.0));
		k = out_there < 1.0 && uv.x > torn * (0.62 * clamp(out_there * 1.2 + 0.15, 0.0, 1.0) + 0.5 * s) + s * 0.45 ? 1.0 : 0.0;
		paint = band(tint.rgb, out_there * 0.98 + s * 0.25);
		body = max(body, 0.95);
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
	} else if (shape == 13) {                      // a ball of fire in flat bands. It boils, breaks up from the inside and leaves smoke
		float swell = 0.45 + 0.53 * (1.0 - pow(1.0 - t, 3.0));
		float boil = texture(noise, vec2(a * 0.16 + info.z, d * 0.18 - t * 0.35 + info.z * 3.0)).r;
		float r = d / (swell * (0.70 + 0.42 * boil));
		float hole = texture(noise, uv * 0.40 + vec2(info.z * 3.7, info.z - t * 0.20)).r;
		float heat = 1.0 - r * 0.55 - t * 1.05 + (hole - 0.5) * 0.7;
		k = r < 1.0 && hole > t * 1.25 - 0.42 ? 1.0 : 0.0;
		vec3 soot = mix(tint.rgb * 0.10, vec3(0.035, 0.026, 0.034), 0.6);
		paint = heat > 0.62 ? vec3(1.0, 0.93, 0.66) : heat > 0.38 ? mix(tint.rgb, vec3(1.0, 0.72, 0.20), 0.6) : heat > 0.12 ? tint.rgb : heat > -0.06 ? tint.rgb * tint.rgb * 0.55 : soot;
		body = 1.0;
	} else if (shape == 14) {                      // a drawn circle on the ground that turns while somebody works magic
		float turn = a + (t * 1.6 + info.z * 6.0);
		float open = min(1.0, t * 5.0);
		float fine = 1.6 / cells.x;                  // about one art pixel and a half
		float r = 0.94 * open;
		vec2 q = vec2(cos(turn), sin(turn)) * d;
		float line = min(abs(d - r), abs(d - r * 0.80));
		for (int i = 0; i < 2; i++) {                // two triangles, one the other way up
			float s = i == 0 ? 1.0 : -1.0;
			float tri = max(q.y * s, max(-0.5 * q.y * s + 0.866 * q.x, -0.5 * q.y * s - 0.866 * q.x));
			line = min(line, abs(tri - r * 0.40));
		}
		float sign_at = turn * 12.0 / 6.28318;       // twelve signs between the two circles
		bool mark = d > r * 0.835 && d < r * 0.905 && abs(fract(sign_at) - 0.5) < 0.12 + 0.24 * rnd(floor(sign_at) + 3.0);
		k = line < fine || mark ? 1.0 : d < r ? 0.10 : 0.0;
		k *= 1.0 - smoothstep(0.55, 1.0, t);
		hot = line < fine ? 0.30 : 0.0;
		body = max(body, k > 0.5 ? 0.6 : 0.0);
	} else if (shape == 15) {                      // spikes that shoot out of the ground: ice, or broken stone. The card's foot is the ground
		float out_there = min(1.0, t * 7.0);
		float here = 0.0;
		float side = 0.0;
		for (int i = 0; i < 5; i++) {
			float n = float(i);
			float lean = (n - 2.0) / 2.0;
			float tall = (0.95 - 0.55 * abs(lean) + 0.22 * (rnd(n + info.z * 9.0) - 0.5)) * out_there;
			vec2 v = vec2(p.x - lean * 0.40 - lean * uv_up(uv) * 0.42, uv_up(uv));
			float w = 0.23 * (1.0 - v.y / max(tall, 0.01));
			if (v.y < tall && abs(v.x) < w) {
				here = 1.0;
				side = v.x < -w * 0.15 ? 1.0 : v.x < w * 0.45 ? 0.5 : 0.0;
			}
		}
		float gone = texture(noise, uv * 0.5 + info.z).r;
		k = here > 0.5 && gone > (t - 0.55) * 2.4 ? 1.0 : 0.0;
		paint = side > 0.8 ? mix(tint.rgb, vec3(1.0), info.w > 0.5 ? 0.22 : 0.70) : side > 0.3 ? tint.rgb : tint.rgb * (tint.rgb * 0.45 + 0.18);
		body = max(info.w, 0.88);
	}
	if (k < 0.004) {
		discard;
	}
	vec3 c = mix(tint.rgb, vec3(1.0), hot * 0.92) * (1.0 + 0.4 * (1.0 - body));
	if (paint.r >= 0.0) {
		c = paint;
	}
	float alpha = k * tint.a;
	ALBEDO = c * alpha;
	ALPHA = alpha * body;
}
