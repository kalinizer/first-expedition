shader_type spatial;
render_mode unshaded, shadows_disabled;

// Black water a finger deep, without end. It gives back whoever stands on it, and every heartbeat runs over it as a ring.
uniform sampler2D below : source_color, filter_linear, repeat_disable;       // the same place seen from under the floor
uniform vec3 lamp = vec3(0.0);
uniform vec4 rings[4];                                      // x, z of the middle, how old, how strong
uniform float hurt = 0.0;
uniform float lit = 1.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 push = vec2(0.0);
	float shine = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 to = world.xz - rings[i].xy;
		float d = length(to);
		float r = rings[i].z * 3.4;
		float wave = exp(-pow((d - r) * 3.0, 2.0)) * rings[i].w * exp(-rings[i].z * 1.1);
		push += to / max(d, 0.01) * wave;
		shine += wave;
	}
	push += vec2(sin(world.x * 3.1 + TIME * 0.8), cos(world.z * 4.3 + TIME * 0.6)) * 0.06;
	vec3 back = texture(below, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + push * vec2(0.012, 0.028)).rgb;
	float pool = exp(-dot(world.xz - lamp.xz, world.xz - lamp.xz) * 0.16);
	vec3 light = mix(vec3(0.20, 0.20, 0.34), vec3(0.42, 0.08, 0.08), hurt);
	vec3 all = back * 0.42 + light * shine * 0.55 + vec3(0.30, 0.36, 0.48) * pool * 0.55 * lit;
	ALBEDO = mix(all, vec3(0.0), smoothstep(-6.0, -26.0, world.z)) + vec3(0.0006, 0.0005, 0.0011);      // no line where it ends
}
