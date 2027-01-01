shader_type canvas_item;
// A picture of a beast as somebody drew it from memory: an outline gone over twice, and strokes where it was dark. hand: 1 is steady.
uniform float hand = 0.6;
uniform vec4 coal : source_color = vec4(0.16, 0.13, 0.12, 1.0);
uniform vec4 page : source_color = vec4(0.85, 0.80, 0.70, 1.0);

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(grain(i), grain(i + vec2(1.0, 0.0)), f.x), mix(grain(i + vec2(0.0, 1.0)), grain(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec2 shaky(vec2 uv, float far, float other) {
	return uv + (vec2(soft(uv * 9.0 + other), soft(uv * 9.0 + 40.0 + other)) - 0.5) * far;
}

float line(sampler2D t, vec2 uv, vec2 px) {
	float a = 0.0;
	float b = 1.0;
	float lo = 1.0;
	float hi = 0.0;
	for (int k = 0; k < 6; k++) {
		float w = float(k) * 1.0472;
		vec4 c = texture(t, uv + vec2(cos(w), sin(w)) * px * 1.5);
		a = max(a, c.a);
		b = min(b, c.a);
		float l = dot(c.rgb, vec3(0.3, 0.6, 0.1)) * c.a;
		lo = min(lo, l);
		hi = max(hi, l);
	}
	return clamp(smoothstep(0.3, 0.8, a - b) + smoothstep(0.16, 0.34, hi - lo) * 0.75, 0.0, 1.0);
}

void fragment() {
	float off = mix(0.055, 0.012, hand);
	vec2 uv = shaky(UV, off, 0.0);
	float ink = line(TEXTURE, uv, TEXTURE_PIXEL_SIZE) * 0.95;
	ink = max(ink, line(TEXTURE, shaky(UV, off * 1.5, 7.0), TEXTURE_PIXEL_SIZE) * 0.45);
	vec4 c = texture(TEXTURE, uv);
	float dark = 1.0 - dot(c.rgb, vec3(0.3, 0.6, 0.1));
	vec2 at = UV * vec2(150.0);
	float one = smoothstep(0.25, 0.75, abs(fract((at.x + at.y) * 0.20 + soft(UV * 14.0) * 0.5) - 0.5) * 2.0);
	float two = smoothstep(0.25, 0.75, abs(fract((at.x - at.y) * 0.20) - 0.5) * 2.0);
	float shade = c.a * (one * smoothstep(0.55, 0.85, dark) * 0.55 + two * smoothstep(0.78, 0.95, dark) * 0.5);
	float all = clamp(max(ink, shade), 0.0, 1.0) * (0.72 + 0.28 * grain(floor(UV * 420.0)));
	float foxed = soft(UV * 3.0) * 0.06;
	COLOR = vec4(mix(page.rgb - foxed, coal.rgb, all), 1.0);
}
