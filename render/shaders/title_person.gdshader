shader_type canvas_item;
// Somebody on the title screen. The picture comes with its colour already multiplied by its alpha. dusk: how far behind the first they stand.
uniform float dusk = 0.0;
uniform vec2 sun = vec2(0.0);          // a step toward the bright part of the sky, in the picture

void fragment() {
	vec4 a = texture(TEXTURE, UV);
	vec3 c = a.rgb / max(a.a, 0.02);
	float g = dot(c, vec3(0.30, 0.59, 0.11));
	c = mix(c, c * vec3(0.90, 0.93, 1.06), 0.8);                                   // evening on everybody
	c = mix(c, mix(vec3(g), c, 0.90) * vec3(0.52, 0.50, 0.66) + vec3(0.020, 0.028, 0.062), dusk);
	float open_ = (1.0 - texture(TEXTURE, UV + sun).a) * 0.55 + (1.0 - texture(TEXTURE, UV + sun * 0.5).a) * 0.45;          // nothing between here and the sky
	c = mix(c, vec3(0.98, 0.80, 0.56) * mix(1.0, 0.72, dusk), open_ * (0.35 + 0.65 * smoothstep(0.02, 0.4, g)) * mix(0.85, 0.60, dusk) * smoothstep(0.95, 0.5, UV.y));
	c = mix(c, vec3(0.047, 0.062, 0.110), smoothstep(0.55, 1.0, UV.y) * 0.80);          // down into the dark, where the grass is
	COLOR = vec4(c, a.a * COLOR.a);
}
