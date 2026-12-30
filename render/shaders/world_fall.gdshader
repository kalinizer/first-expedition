shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Rain or snow in a box that goes with the camera. Every drop finds its own place from its number, so nothing is sent each frame.
uniform float snow = 0.0;
uniform vec3 light : source_color = vec3(0.7, 0.8, 0.9);
const vec3 BOX = vec3(34.0, 22.0, 30.0);
varying flat float faint;

float rnd(float n) { return fract(sin(n * 91.345) * 47453.5453); }

void vertex() {
	float i = float(INSTANCE_ID) + 1.0;
	vec3 ahead = -INV_VIEW_MATRIX[2].xyz;             // CAMERA_DIRECTION_WORLD points the other way
	vec3 home = vec3(rnd(i), rnd(i * 1.7), rnd(i * 2.3)) * BOX;
	vec3 fall = mix(vec3(2.2, -24.0, 1.0), vec3(0.9, -2.1, 0.4), snow) * (0.8 + 0.4 * rnd(i * 3.1));
	vec3 mid = CAMERA_POSITION_WORLD + ahead * 21.0;
	vec3 at = mod(home + fall * TIME + vec3(sin(TIME * 0.9 + i), 0.0, cos(TIME * 0.7 + i)) * 0.6 * snow - mid, BOX) - BOX * 0.5 + mid;
	vec3 along = normalize(fall);
	vec3 side = normalize(cross(along, ahead));
	vec3 up = mix(along * 0.75, INV_VIEW_MATRIX[1].xyz * 0.10, snow);
	vec3 wide = mix(side * 0.021, INV_VIEW_MATRIX[0].xyz * 0.10, snow);
	VERTEX = at + wide * VERTEX.x + up * VERTEX.y;
	faint = 0.5 + 0.5 * rnd(i * 4.7);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	ALBEDO = mix(light, vec3(1.0) * (0.35 + 0.75 * max(light.r, max(light.g, light.b))), snow);
	ALPHA = faint * mix(0.62 * (1.0 - abs(p.x)) * (1.0 - p.y * p.y), 0.85 * smoothstep(1.0, 0.3, length(p)), snow);
}
