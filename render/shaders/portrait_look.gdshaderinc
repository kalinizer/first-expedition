// What stands behind somebody who sits for a portrait, and the light that falls on them. Shared by the painter's three steps.
float hash1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

float smooth_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash1(i), hash1(i + vec2(1.0, 0.0)), f.x), mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), f.x), f.y);
}

// uv 0 to 1. The light stands high on the left.
float lamp(vec2 uv) { return exp(-(pow((uv.x - 0.34) / 0.44, 2.0) + pow((uv.y - 0.33) / 0.42, 2.0))); }

vec3 wall(vec2 uv, float seed) {
	float n = smooth_noise(uv * vec2(7.0, 8.0) + seed) * 0.6 + smooth_noise(uv * vec2(24.0, 27.0) + seed) * 0.4;
	return mix(vec3(0.130, 0.114, 0.106), vec3(0.032, 0.025, 0.032), uv.y) * (0.72 + 0.56 * n) + lamp(uv) * vec3(0.120, 0.090, 0.058);
}

vec3 lit(vec3 c, vec2 uv) {
	float l = lamp(uv);
	c = pow(c, vec3(0.86)) * (0.80 + 0.46 * l) + l * vec3(0.045, 0.020, -0.016);
	float dark = 1.0 - smoothstep(0.26, 0.42, dot(c, vec3(0.3, 0.59, 0.11)));
	return mix(c, c * vec3(0.92, 0.95, 1.12), dark);
}
