shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// Every effect of a fight in one draw call: each instance is one flat card and draws one shape, worked out per
// art pixel. INSTANCE_CUSTOM: x = shape, y = progress 0..1, z = seed 0..1, w = how solid (0 light, 1 paint).
uniform sampler2D noise : filter_nearest, repeat_enable;

varying flat vec4 info;
varying flat vec4 tint;
varying flat vec2 cells;

void vertex() {
	info = INSTANCE_CUSTOM;
	tint = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
	cells = max(vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)) * 25.0, vec2(4.0));
}

void fragment() {
	vec2 uv = (floor(UV * cells) + 0.5) / cells;
	vec2 p = vec2(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0);
	float d = length(p);
	float a = atan(p.y, p.x);
	float t = info.y;
	float k = 0.0;            // how much of the colour
	float hot = 0.0;          // how far toward white
	int shape = int(info.x + 0.5);
	float n = texture(noise, uv * 0.35 + vec2(info.z * 7.3, info.z * 3.1)).r;
	if (shape == 0) {                              // soft light, in five steps
		k = floor(pow(max(0.0, 1.0 - d), 1.6) * 5.0 + 0.5) / 5.0;
	} else if (shape == 1) {                       // the arc of a swing: a crescent that runs round and thins out
		float ang = (a + 1.25) / 2.5;                // 0..1 from the start to the end of the swing
		float head = clamp(t * 2.6, 0.0, 1.0);
		float tail = clamp(t * 2.2 - 0.85, 0.0, 1.0);
		float along = clamp((ang - tail) / max(0.05, head - tail), 0.0, 1.0);
		float w = 0.34 * sin(clamp(ang, 0.0, 1.0) * 3.1416) * (0.25 + 0.75 * along) * (1.0 - t * 0.5);
		float r = abs(d - (0.93 - w * 0.5));
		k = ang > tail && ang < head && r < w * 0.5 ? 0.55 + 0.45 * along : 0.0;
		hot = d > 0.86 ? 0.9 * along : 0.25;
	} else if (shape == 2) {                       // the spark where steel lands: long and short spikes
		float spikes = pow(abs(cos(a * 2.0 + info.z * 6.0)), 14.0) + 0.6 * pow(abs(sin(a * 3.0 + info.z * 9.0)), 20.0);
		float reach = (0.22 + 0.78 * spikes) * (1.0 - pow(t, 2.0));
		k = d < reach ? 1.0 : 0.0;
		hot = d < reach * 0.55 ? 1.0 : 0.3;
	} else if (shape == 3) {                       // smoke and dust, eaten away by noise
		float rag = texture(noise, vec2(a * 0.11 + info.z, info.z * 5.0)).r;
		float r = d / (0.52 + 0.48 * rag);
		float eaten = texture(noise, uv * 0.42 + vec2(info.z * 3.7, t * 0.12)).r;
		k = r < 1.0 && eaten > t * 1.15 - 0.08 + 0.35 * max(0.0, r - 0.6) ? 0.85 : 0.0;
		float lit = p.y * 0.8 - p.x * 0.4 + (rag - 0.5) * 0.8;
		hot = lit > 0.28 ? 0.24 : lit > -0.1 ? 0.10 : 0.0;
	} else if (shape == 4) {                       // a flame
		float lick = texture(noise, vec2(uv.x * 0.20 + info.z, uv.y * 0.22 + TIME * 0.55)).r;
		float body = 1.0 - abs(p.x) * (1.25 + 1.5 * (1.0 - uv.y)) - (1.0 - uv.y) * 0.72 + (lick - 0.5) * 0.85;
		k = body > 0.12 ? 1.0 : 0.0;
		hot = body > 0.62 ? 1.0 : body > 0.38 ? 0.45 : 0.0;
	} else if (shape == 5) {                       // a column of light standing on the ground
		float w = mix(0.95, 0.35, t);
		float edge = 1.0 - smoothstep(w * 0.35, w, abs(p.x));
		k = floor(edge * (0.35 + 0.65 * uv.y) * (1.0 - t * t) * 6.0) / 6.0;
		hot = abs(p.x) < w * 0.25 ? 0.7 : 0.1;
	} else if (shape == 6) {                       // a ring running outward over the ground
		float r = 0.15 + 0.83 * (1.0 - pow(1.0 - t, 2.5));
		float w = 0.17 * (1.0 - t) + 0.015;
		k = abs(d - r) < w ? 1.0 - t : d < r ? 0.12 * (1.0 - t) : 0.0;
		hot = d > r ? 0.6 : 0.1;
	} else if (shape == 7) {                       // a streak behind something fast; x runs from tail to head
		float w = uv.x * 0.9 + 0.1;
		k = abs(p.y) < w ? pow(uv.x, 1.5) * (1.0 - t) : 0.0;
		hot = uv.x * 0.8;
	} else if (shape == 8) {                       // a crack in the ground
		float rays = abs(sin(a * 4.5 + info.z * 6.0 + (n - 0.5) * 2.2));
		k = rays < 0.13 * (1.1 - d) + 0.02 && d < 0.95 && d > 0.08 ? 1.0 - smoothstep(0.6, 1.0, t) : 0.0;
	} else if (shape == 9) {                       // sparkles rising inside a tall card
		vec2 g = vec2(uv.x * 6.0, uv.y * 9.0 + t * 7.0);
		vec2 id = floor(g);
		float h = fract(sin(dot(id, vec2(12.9, 78.2)) + info.z * 40.0) * 43758.5);
		vec2 q = abs(fract(g) - 0.5);
		k = h > 0.72 && max(q.x, q.y) < 0.16 + 0.1 * h ? sin(t * 3.1416) : 0.0;
		hot = 0.5;
	} else if (shape == 10) {                      // a doorway of light, for the gate home and arrivals
		float in_door = max(abs(p.x) / 0.82, abs(p.y));
		float swirl = 0.5 + 0.5 * sin(p.y * 9.0 + n * 5.0 - TIME * 6.0);
		float open = 1.0 - smoothstep(0.0, 0.12, abs(p.x) - 0.82 * min(1.0, t * 5.0));
		k = (in_door < 0.86 ? 0.35 + 0.35 * step(0.55, swirl) : in_door < 1.0 ? 1.0 : 0.0) * open;
		hot = in_door > 0.86 ? 0.5 : 0.15 * swirl;
	}
	vec3 c = mix(tint.rgb, vec3(1.0), hot * 0.85) * (1.0 + 0.5 * (1.0 - info.w));
	float alpha = k * tint.a;
	ALBEDO = c * alpha;
	ALPHA = alpha * info.w;
}
