shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;

// The sky under the island: a lattice of hexagons, the only part of the client the people inside can see.
// Opaque on purpose. A phone pays for it once, and it hides nothing that has to be drawn.
uniform vec3 deep : source_color = vec3(0.05, 0.16, 0.24);      // inside a cell
uniform vec3 line : source_color = vec3(0.35, 0.85, 0.95);      // the lattice
uniform vec3 haze : source_color = vec3(0.6, 0.75, 0.8);        // what it fades into far away
uniform float power : hint_range(0.0, 2.0) = 1.0;
const float CELL = 15.0;                                          // metres across
varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	const vec2 s = vec2(1.0, 1.7320508);
	vec2 p = world.xz / CELL;
	vec4 at = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 off = vec4(p - at.xy * s, p - (at.zw + 0.5) * s);
	bool first = dot(off.xy, off.xy) < dot(off.zw, off.zw);
	vec2 h = abs(first ? off.xy : off.zw);
	vec2 id = first ? at.xy : at.zw + 0.5;
	float edge = 0.5 - max(dot(h, s * 0.5), h.x);
	float soft = max(fwidth(p.x), fwidth(p.y));                 // no shimmer where cells get small
	float wire = 1.0 - smoothstep(0.018, 0.018 + soft * 1.4, edge);
	float bloom = (1.0 - smoothstep(0.0, 0.20, edge)) * 0.30;

	float r = length((world.xz - vec2(0.0, -14.0)) * vec2(1.0, 0.9));
	float beat = 0.5 + 0.5 * sin(TIME * 0.5 + hash(id) * 6.2831);
	float lit = step(0.80, hash(id + 7.3)) * beat + 0.5 * hash(id + 2.1);              // a few cells wake and sleep
	float wave = 0.65 + 0.35 * sin(r * 0.05 - TIME * 0.35);      // light travelling out from the island
	float far = smoothstep(80.0, 330.0, r);

	// Cells drift between indigo and sea green, or the sky is one flat sheet
	vec3 cell = deep * mix(vec3(0.80, 0.72, 1.25), vec3(0.90, 1.22, 1.02), hash(id + 4.7));
	vec3 c = mix(cell, line, clamp((wire * 0.85 + bloom) * wave + lit * 0.26, 0.0, 1.0) * power);
	ALBEDO = mix(c, haze, far * 0.85);
}
