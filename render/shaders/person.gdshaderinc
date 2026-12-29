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

float hash1n(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

float mist(vec3 p) {
	vec3 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// Hair. A lock is five strands side by side; toward its end they part, each as long as it likes and pointed.
// uv: along the lock, its shade. across: 0 to 1 over a lock, below 0 a comb line on a cap, -1000 a short beard, -500 anything else.
float strand_of(vec2 uv, float across) {
	return across >= 0.0 ? across * 5.0 + floor(uv.y * 31.0 + 0.5) * 5.0 : across > -400.0 ? across * 1.6 : 0.0;
}

bool parted(vec2 uv, float across, vec3 at) {
	if (across < -900.0) {
		return uv.x < 0.12 + 0.85 * mist(vec3(at.x * 60.0, at.y * 13.0, at.z * 60.0));
	}
	if (across < -400.0) {
		return false;
	}
	float x = strand_of(uv, across);
	float f = abs(fract(x) - 0.5) * 2.0;
	float own = hash1n(floor(x));
	if (across < 0.0) {
		return uv.x < 0.05 * own * (0.3 + 0.7 * f) + 0.02 * f;
	}
	return f > sqrt(clamp((1.0 - 0.32 * own - uv.x) / 0.38, 0.0, 1.0));
}
