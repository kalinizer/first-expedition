shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Standing water on a field of the Tower: dark, with broken light on it, thin at the edge of whatever stands out of it. Drawn in
// steps like everything else here, no soft gradients.
uniform vec3 dry[6];          // x, z, radius
uniform int many = 0;
uniform vec4 deep : source_color = vec4(0.05, 0.19, 0.22, 1.0);
uniform vec4 sky : source_color = vec4(0.50, 0.80, 0.80, 1.0);
uniform sampler2D seen_map : filter_linear, repeat_disable, hint_default_white;
uniform vec4 seen_area = vec4(0.0, 0.0, 1.0, 1.0);
uniform sampler2D depth_map : filter_linear, repeat_disable, hint_default_black;
uniform vec2 depth_size = vec2(1.0);
varying vec2 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }

void fragment() {
	float edge = 9.0;
	float ragged = noise(at * 2.3) * 0.35;
	for (int i = 0; i < many; i++) {
		edge = min(edge, distance(at, dry[i].xy) - dry[i].z + ragged);
	}
	if (edge < 0.0) {
		discard;
	}
	float t = TIME * 0.30;
	vec2 warp = vec2(noise(at * 0.7 + t), noise(at * 0.7 - t)) * 1.3;
	float a = noise(at * vec2(0.8, 2.0) + warp + vec2(t, 0.0));
	float b = noise(at * vec2(1.3, 3.4) - warp + vec2(-t, t * 0.5));
	float glint = step(abs(a - b), 0.022) * step(0.52, noise(at * 0.35 + vec2(t * 0.5, 0.0)));      // thin broken lines, not patches
	float broad = step(0.56, noise(at * vec2(0.22, 0.5) + vec2(t * 0.3, 0.0)));
	float rim = step(edge, 0.10 + 0.05 * sin(TIME * 1.4 + at.x * 1.7));
	ALBEDO = mix(deep.rgb * (1.0 + 0.22 * broad), sky.rgb, max(glint * 0.40, rim * 0.5));
	ALBEDO *= smoothstep(0.02, 0.85, textureLod(seen_map, (at - seen_area.xy) / seen_area.zw, 0.0).r);
	float down = smoothstep(0.35, 0.95, textureLod(depth_map, at / depth_size, 0.0).r);      // where nobody can stand
	ALBEDO *= 1.0 - 0.55 * down;
	ALPHA = mix(mix(0.78, 0.95, down), 0.92, max(glint, rim) * 0.5);
}
