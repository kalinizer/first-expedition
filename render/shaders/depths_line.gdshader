shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// What somebody remembers of a place: black, and drawn at the edges with a chalk line that will not hold still.
// UV runs from 0 to 1 over a face, UV2 is the size of that face in metres. COLOR.r = how warm it glows from inside.
instance uniform float here : instance_index(0) = 0.0;      // 0 gone, 1 there
uniform float hurt = 0.0;                                   // how badly it goes: the lines shake and turn red
uniform vec3 lamp = vec3(0.0);                              // where the one who remembers stands

varying vec3 world;

float grain(vec2 p) {
	return fract(52.9829189 * fract(dot(floor(p), vec2(0.06711056, 0.00583715))));
}

float noise(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float beat = floor(TIME * 9.0);
	VERTEX += (vec3(noise(VERTEX.xy * 7.0 + beat), noise(VERTEX.yz * 7.0 + beat), 0.5) - 0.5) * (0.012 + 0.07 * hurt);
}

void fragment() {
	// It comes and goes in crumbs, from the ground up
	float crumb = noise(world.xy * 14.0 + world.z * 5.0);
	if (here < 0.999 && crumb * 0.7 + world.y * 0.12 > here * 1.3) {
		discard;
	}
	vec2 in_m = min(UV, 1.0 - UV) * UV2;
	float edge = min(in_m.x, in_m.y);
	float thick = 0.016 + 0.010 * noise(world.xy * 9.0 + floor(TIME * 6.0));
	float line = 1.0 - smoothstep(thick, thick + max(fwidth(edge), 0.004), edge);
	line *= 0.55 + 0.45 * noise(world.xz * 23.0 + world.y * 31.0);
	float far = distance(world, lamp);
	float near = 1.0 - smoothstep(2.5, 11.0, far);
	vec3 chalk = mix(vec3(0.62, 0.60, 0.82), vec3(0.95, 0.25, 0.20), hurt * 0.8);
	vec3 warm = vec3(1.0, 0.62, 0.24);
	ALBEDO = chalk * line * (0.12 + 0.88 * near) + warm * COLOR.r * (0.35 + 0.65 * noise(world.xy * 3.0)) * (1.0 - hurt * 0.7) + vec3(0.010, 0.009, 0.016);
}
