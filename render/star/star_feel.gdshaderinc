// What the muscles of a face do to the finely made while they fight and live. feels holds how far each corner goes for each of five faces
// (made by LiveFigures._feel_map, one for him and one for her), CUSTOM1.x says which column a corner has: 0 none, below 0 part of a mouth.
// Corners come here already moved by the bones, so a way given for a head that looks straight ahead has to be turned as the head is.
uniform sampler2D feels : filter_nearest, repeat_disable;
uniform int feel_rows = 0;                                                    // of the picture, for each face. 0: no picture
instance uniform vec4 feel : instance_index(9) = vec4(0.0);                   // how much angry, sad, wide, smile
instance uniform vec4 glance : instance_index(10) = vec4(0.0);                // how much grim; where the eyes go, across and up, in metres
instance uniform vec4 headed : instance_index(11) = vec4(0.0, 0.0, 0.0, 1.0); // how the head is turned, a quaternion

vec3 by_head(vec3 v) {
	return v + 2.0 * cross(headed.xyz, cross(headed.xyz, v) + headed.w * v);
}

vec3 felt(vec3 at, vec3 lids, float shut, float which, float part) {
	vec3 by = lids * shut;
	if (feel_rows > 0 && which != 0.0) {
		int i = int(abs(which) + 0.5) - 1;
		ivec2 here = ivec2(i % 1024, i / 1024);
		float much[5] = { feel.x, feel.y, feel.z, feel.w, glance.x };
		for (int f = 0; f < 5; f++) {
			if (much[f] > 0.003) {
				by += texelFetch(feels, here + ivec2(0, f * feel_rows), 0).xyz * much[f];
			}
		}
	}
	if (part == 12.0) {
		by += vec3(glance.y, glance.z, 0.0);
	}
	return at + by_head(by);
}

// Teeth are there only behind lips that are open: they would come through lips that somebody has higher or lower.
bool closed(float which) {
	return which < -0.5 && feel.x < 0.3 && feel.z < 0.15;
}
