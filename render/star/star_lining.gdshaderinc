// The inside of a coat, a vest or a sleeve lies 4 mm under the outside. This lighter copy thins the two by themselves, so where a
// shoulder folds them, as with both arms up, the inside came through. Its corners carry the lining's dye twice (2, see StarLook.DYES)
// and their normals point in, so it is moved a little further that way.
const float LINING_IN = 0.008;

vec3 lined(vec3 at, vec3 normal, vec3 what) {
	return what.b == 0.0 && what.r == 2.0 && what.g == 2.0 ? at + normal * LINING_IN : at;
}
