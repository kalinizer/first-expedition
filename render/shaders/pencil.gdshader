shader_type canvas_item;
// A picture as somebody draws it afterwards from memory: lines where it changes, strokes where it is dark, nothing near the edge.

#define GREY(p) dot(texture(TEXTURE, p).rgb, vec3(0.30, 0.59, 0.11))

float rough(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 at = UV + (vec2(rough(UV * 90.0), rough(UV * 90.0 + 7.0)) - 0.5) * px * 1.6;
	float l = GREY(at);
	// Over three points each way, so that a coat has an edge and the grass it stands in has none
	vec2 w = px * 1.5;
	float dx = (GREY(at + w) + GREY(at + vec2(w.x, 0.0)) + GREY(at + vec2(w.x, -w.y)) - GREY(at - w) - GREY(at - vec2(w.x, 0.0)) - GREY(at + vec2(-w.x, w.y))) / 3.0;
	float dy = (GREY(at + w) + GREY(at + vec2(0.0, w.y)) + GREY(at + vec2(-w.x, w.y)) - GREY(at - w) - GREY(at - vec2(0.0, w.y)) - GREY(at + vec2(w.x, -w.y))) / 3.0;
	float line = smoothstep(0.10, 0.30, length(vec2(dx, dy)));
	vec2 s = UV / px;
	float one = smoothstep(0.35, 0.9, sin((s.x + s.y) * 1.15 + rough(s / 9.0) * 1.3) * 0.5 + 0.5) * smoothstep(0.34, 0.08, l);
	float two = smoothstep(0.45, 0.9, sin((s.x - s.y * 1.3) * 1.05) * 0.5 + 0.5) * smoothstep(0.16, 0.02, l);
	float lead = clamp(line * 0.95 + one * 0.42 + two * 0.38, 0.0, 1.0) * mix(0.72, 1.0, rough(s / 1.5));
	vec2 off = abs(UV - 0.5) * 2.0;
	lead *= 1.0 - smoothstep(0.72, 1.0, max(off.x, off.y) + (rough(s / 6.0) - 0.5) * 0.10);
	COLOR = vec4(vec3(0.20, 0.15, 0.13), lead * 0.9);
}
