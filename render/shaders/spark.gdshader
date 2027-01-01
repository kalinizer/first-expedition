shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

// Sparks, embers, drops and bolts. The colour is brighter in the middle, so a small round thing looks lit and not cut out of paper.
varying vec3 n;
varying flat vec4 tint;

void vertex() {
	n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tint = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a);
}

void fragment() {
	float facing = clamp(abs(n.z), 0.0, 1.0);
	float bright = max(tint.r, max(tint.g, tint.b));
	vec3 c = tint.rgb * mix(0.62, 1.0, facing);
	c += mix(vec3(0.10), vec3(0.75, 0.62, 0.40), smoothstep(0.35, 0.95, bright)) * pow(facing, 5.0) * smoothstep(0.05, 0.5, bright);
	ALBEDO = c + vec3(0.30) * pow(clamp(dot(n, normalize(vec3(-0.4, 0.7, 0.6))), 0.0, 1.0), 24.0);
}
