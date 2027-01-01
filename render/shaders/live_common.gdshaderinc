// What all passes of a live figure share. Vertex colour, written by tools/figures: r = ramp number, g = fixed step + 1 (0 = lit),
// b = how the steps of light fall: 0 plain, 1 steel, 2 hair, 3 cloth with a lining, 4 one step darker;
// 9 to 14 are read from pictures: 9 the skin of a face, 10 lashes, 11 brows, 12 irises, 13 white of the eye and mouth, 14 hair. For these UV is
// a place in the picture. CUSTOM0 is how far a corner of the face moves when the eyes shut. Alpha is how open a corner is to the sky.
// 5 open eyes, 6 shut eyes, 7 the arrow on the string, 8 brows. UV and UV2.x hold where the corner is at rest.
instance uniform vec4 mods : instance_index(1) = vec4(0.0, 0.0, 0.0, 1.0);   // flash, fade, glow, light
instance uniform vec4 look : instance_index(4) = vec4(0.0);                   // eyes shut, arrow there, mood, worn steel
uniform mat3 upright;                                    // from the leaned world to the figure as its own camera sees it
uniform mat3 leaned;
uniform mat3 unleaned;

float grain(vec2 p) {
	return fract(52.9829189 * fract(dot(floor(p), vec2(0.06711056, 0.00583715))));
}

// The loose ends of a ribbon hang down whatever the arm does. way: as they were cut, far: how far along this corner is.
vec3 hang(vec3 at, vec3 way, float far, mat3 model) {
	vec3 down = inverse(model) * (leaned * vec3(0.05 * sin(TIME * 2.1 + far * 9.0), -1.0, 0.10 * sin(TIME * 1.7 + far * 7.0)));
	return at - normalize(way) * far + down * far * length(model[1]) / max(length(leaned[1]), 0.001);
}

// Is this corner there at all, and moved by the mood?
vec3 face_of(vec3 at, float part, vec2 rest, vec3 shut) {
	at += shut * look.x;
	if (part == 11.0) {
		rest.x = (fract(rest.x * 2.0) - 0.5) * 0.14;
		part = 8.0;
	}
	bool gone = (part == 5.0 && look.x > 0.5) || (part == 6.0 && look.x < 0.5) || (part == 7.0 && look.y < 0.5);
	if (part == 8.0 && look.z > 0.5) {
		// 1 worried: the inner ends rise. 2 shocked: all of it does. 3 angry: the inner ends sink. 4 tired: all of it does
		at.y += look.z < 1.5 ? 0.016 - abs(rest.x) * 0.42 : look.z < 2.5 ? 0.014 : look.z < 3.5 ? abs(rest.x) * 0.36 - 0.016 : -0.007;
	}
	return gone ? vec3(0.0, 1.0, 0.0) : at;
}
