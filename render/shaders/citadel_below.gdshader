shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;

// Under a settlement in another dimension. mode 0: still black water, close under the wards, with a few long
// glints. mode 1: burnt ground far down, cracked, with what is left of the fire showing through the cracks.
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
