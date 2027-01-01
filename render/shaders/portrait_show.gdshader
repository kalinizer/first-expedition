shader_type canvas_item;
// A finished portrait on a screen: with its wall, cut out, on the page for the dead, or only a dark shape.
uniform float cut = 0.0;
uniform float paper = 0.0;
uniform float dim = 0.0;
uniform float forgotten = 0.0;
uniform vec4 seen = vec4(0.0, 0.0, 1.0, 1.0);      // the part of the picture its box shows: a drawing fades out inside that, not where it is cut
uniform vec4 pane = vec4(-9.0, 9.0, 0.0, 0.0);     // a leaning panel: its left and right side at the top of the picture, and how far both move on the way down

varying vec4 tone;                                 // what the interface multiplies the picture with. COLOR in fragment() already has the picture in it

void vertex() {
	tone = COLOR;
}

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float cloud(vec2 p) {      // soft blotches, so what goes looks rubbed out and not cut out
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(grain(i), grain(i + vec2(1.0, 0.0)), f.x), mix(grain(i + vec2(0.0, 1.0)), grain(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	// A forgotten face smears, turns to graphite, pales into the page and is rubbed away in places.
	vec4 c = texture(TEXTURE, UV);
	if (forgotten > 0.0) {
		float r = 0.022 * forgotten;
		for (int k = 0; k < 8; k++) {
			float t = float(k) * 0.7854;
			c += texture(TEXTURE, UV + vec2(cos(t), sin(t)) * r);
		}
		c /= 9.0;
		c.rgb = mix(c.rgb, vec3(dot(c.rgb, vec3(0.333))), min(1.0, forgotten * 1.4));
		c.rgb = mix(c.rgb, vec3(0.86, 0.80, 0.69), forgotten * 0.55);
	}
	vec2 on = (UV - seen.xy) / (seen.zw - seen.xy);
	float edge = smoothstep(0.0, 0.03, on.x) * smoothstep(0.0, 0.03, 1.0 - on.x) * smoothstep(0.0, 0.08, on.y) * smoothstep(0.0, 0.16, 1.0 - on.y);
	float a = mix(mix(1.0, c.a, cut), edge, paper);
	float side = max(fwidth(UV.x), 0.0001);
	a *= smoothstep(0.0, side, UV.x - pane.x - pane.z * UV.y) * smoothstep(0.0, side, pane.y + pane.z * UV.y - UV.x);
	vec3 shape = vec3(0.11, 0.09, 0.10) + vec3(0.05) * dot(c.rgb, vec3(0.333));
	if (forgotten > 0.0) {
		float rubbed = cloud(UV * 7.0) * 0.75 + cloud(UV * 31.0) * 0.25;
		a *= mix(1.0, smoothstep(forgotten * 0.85 - 0.18, forgotten * 0.85 + 0.12, rubbed), min(1.0, forgotten * 2.0));
	}
	COLOR = vec4(mix(c.rgb, shape, dim), a) * tone;
}
