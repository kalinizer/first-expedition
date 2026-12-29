shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Low cloud drifting over the valley, so that the citadel stands above the country instead of on a map.
uniform vec3 mist : source_color = vec3(0.8, 0.85, 0.9);
uniform float amount : hint_range(0.0, 1.0) = 0.6;
varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = floor(world.xz * 3.0) / 3.0;
	float n = noise(p * 0.13 + vec2(TIME * 0.035, 0.0)) * 0.62 + noise(p * 0.31 + vec2(TIME * 0.06, 2.0)) * 0.38;
	float far = smoothstep(38.0, 84.0, max(max(abs(p.x), -p.y * 1.2 + 6.0), p.y - 12.0));
	float a = smoothstep(0.42, 0.78, n + far * 0.42);
	ALBEDO = mist;
	ALPHA = floor(a * 6.0) / 6.0 * amount * (0.30 + 0.62 * far);
}
