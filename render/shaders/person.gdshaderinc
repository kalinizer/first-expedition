// Shared by everything on a person: the head turns on the neck while the shoulders stay.
uniform vec4 pose = vec4(0.0);          // turn, nod, lean, unused
uniform vec3 pivot = vec3(0.0, 6.35, 0.1);

vec3 swing(vec3 v, float much) {
	vec3 a = pose.xyz * much;
	v.xz = mat2(vec2(cos(a.x), -sin(a.x)), vec2(sin(a.x), cos(a.x))) * v.xz;
	v.yz = mat2(vec2(cos(a.y), sin(a.y)), vec2(-sin(a.y), cos(a.y))) * v.yz;
	v.xy = mat2(vec2(cos(a.z), sin(a.z)), vec2(-sin(a.z), cos(a.z))) * v.xy;
	return v;
}

float on_head(float y) {
	return smoothstep(5.85, 6.45, y);
}

float hash3(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float mist(vec3 p) {
	vec3 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
