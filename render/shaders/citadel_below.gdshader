shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;

// Under a settlement in another dimension. mode 0: still black water, close under the wards, with a few long
// glints. 1: burnt ground far down, cracked, with what is left of the fire showing through the cracks. 2: a sea of cloud.
// 3: drifts of snow or sand. 4: nothing, with lights in it. 5: long grass in the wind. 6: a dead city's streets. 7: plates of ice or glass.
uniform int mode = 0;
uniform vec3 deep : source_color = vec3(0.04, 0.14, 0.17);
uniform vec3 line : source_color = vec3(0.4, 0.6, 0.6);
uniform vec3 haze : source_color = vec3(0.3, 0.45, 0.5);
varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = floor(world.xz * 4.0) / 4.0;
	float r = length(world.xz - vec2(4.0, -16.0));
	vec3 c;
	if (mode == 0) {
		float swell = noise(p * vec2(0.035, 0.11) + vec2(TIME * 0.02, TIME * 0.05));
		float glint = step(0.74, noise(p * vec2(0.22, 1.5) + vec2(TIME * 0.12, 0.0))) * smoothstep(0.45, 0.75, swell);
		c = mix(deep * (0.8 + 0.4 * swell), line, glint * 0.4);
	} else if (mode == 2) {
		float a = noise(p * 0.035 + vec2(TIME * 0.012, 0.0)) * 0.6 + noise(p * 0.10 - vec2(TIME * 0.02, TIME * 0.008)) * 0.3 + noise(p * 0.31) * 0.1;
		c = mix(deep, line, floor(smoothstep(0.30, 0.72, a) * 5.0 + 0.5) / 5.0);
	} else if (mode == 3) {
		float a = p.y * 0.16 + noise(p * 0.045) * 9.0 + noise(p * 0.16) * 1.6;
		float ridge = fract(a * 0.32);
		c = mix(deep, line, floor(smoothstep(0.0, 1.0, ridge) * 4.0 + 0.5) / 4.0) * (0.92 + 0.12 * noise(p * 0.9));
	} else if (mode == 4) {
		vec2 cell = floor(p * 0.45);
		float star = step(0.955, hash(cell)) * step(length(fract(p * 0.45) - 0.5), 0.14 + 0.2 * hash(cell + 5.0));
		float veil = smoothstep(0.50, 0.85, noise(p * 0.022 + 4.0) * 0.7 + noise(p * 0.07) * 0.3);
		c = deep * (0.8 + 1.5 * veil) + line * star * (0.55 + 0.45 * sin(TIME * 0.8 + hash(cell) * 40.0));
	} else if (mode == 5) {
		float wind = noise(p * 0.06 + vec2(TIME * 0.22, TIME * 0.05));
		float blade = noise(p * vec2(1.9, 0.55));
		c = mix(deep, line, floor(clamp(blade * 0.55 + wind * 0.65 - 0.15, 0.0, 1.0) * 5.0) / 5.0);
	} else if (mode == 6) {
		vec2 q = p * 0.085 + vec2(noise(p * 0.012) * 2.0, 0.0);
		vec2 f = abs(fract(q) - 0.5);
		float street = step(0.41, max(f.x, f.y));
		vec2 r2 = floor(p * 0.62);
		float window = step(0.86, hash(r2)) * step(0.45, noise(p * 0.03 + 9.0)) * (1.0 - street);
		c = mix(deep * (0.7 + 0.6 * hash(floor(q))), deep * 0.35, street) + line * window * 0.8;
	} else if (mode == 7) {
		vec2 q = p * 0.075 + vec2(noise(p * 0.09), noise(p * 0.09 + 7.0)) * 0.5;
		vec2 i = floor(q); vec2 f = fract(q);
		float a = 8.0; float b = 8.0; float who = 0.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 g = vec2(float(x), float(y));
				float d = length(g + vec2(hash(i + g), hash(i + g + 3.7)) - f);
				if (d < a) { b = a; a = d; who = hash(i + g + 1.3); } else if (d < b) { b = d; }
			}
		}
		c = mix(deep * 0.45, mix(deep, line, 0.25 + 0.6 * who), smoothstep(0.03, 0.08, b - a));
	} else {
		vec2 q = p * 0.11 + vec2(noise(p * 0.19), noise(p * 0.19 + 7.0)) * 0.9;
		vec2 i = floor(q); vec2 f = fract(q);
		float a = 8.0; float b = 8.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 g = vec2(float(x), float(y));
				float d = length(g + vec2(hash(i + g), hash(i + g + 3.7)) - f);
				if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
			}
		}
		float crack = 1.0 - smoothstep(0.02, 0.09, b - a);
		float alive = smoothstep(0.35, 0.8, noise(p * 0.045 + vec2(0.0, TIME * 0.03)));
		c = mix(deep * (0.7 + 0.5 * noise(p * 0.3)), line, crack * (0.15 + 0.85 * alive));
	}
	ALBEDO = mix(c, haze, smoothstep(60.0, 300.0, r) * 0.9);
}
