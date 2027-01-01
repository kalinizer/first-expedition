class_name Blows extends RefCounted
## Which drawing of a blow is shown, and which of a fall. The rules have already decided everything that counts; this only looks at the body.
##
## A blow is chosen once, as the arm begins to go back: the one that begins closest to where the hand already is, goes for the part
## that will be struck, and is not the one just seen. So the end of one blow is the beginning of the next. See docs/APEX_MOTION/research.

## What else a weapon can do that does this.
const ALSO: Dictionary = {"weapon_swing": ["weapon_swing", "back_cut", "low_cut"], "chop": ["chop", "weapon_swing"], "attack": ["attack", "pole_sweep", "pole_high"]}
## How badly a blow suits a part, in metres the hand would rather go out of its way.
const SUITS: Dictionary = {
	"weapon_swing": {"head": 0.05, "leg": 0.45}, "back_cut": {"head": 0.05, "leg": 0.45}, "low_cut": {"head": 1.2, "body": 0.45, "arm": 0.55, "leg": -0.3},
	"chop": {"head": -0.1, "leg": 0.3},
	"attack": {"head": 0.25, "leg": 0.2}, "pole_sweep": {"head": 0.7, "leg": 0.0, "arm": 0.05, "body": 0.1}, "pole_high": {"head": -0.25, "leg": 1.2, "body": 0.3, "arm": 0.2}}
const AGAIN: float = 0.35               # and how far to avoid the same one twice
const FALLS: Dictionary = {"death": PI, "death_front": 0.0, "death_side_l": PI / 2.0, "death_side_r": -PI / 2.0}      # clip -> which way the body goes, from where it faces


## act: what the weapon does by itself. has: the clips this kind of body has. hand: where the hand is. coils: clip -> where that hand goes first.
static func choose(act: String, has: Dictionary, part: String, hand: Vector3, last: String, coils: Callable) -> String:
	var best: String = act
	var least: float = INF
	for clip: String in ALSO.get(act, []):
		if not has.has(clip):
			continue
		var cost: float = hand.distance_to(coils.call(clip)) + float((SUITS[clip] as Dictionary).get(part.get_slice("_", 0), 0.0)) + (AGAIN if clip == last else 0.0)
		if cost < least:
			least = cost
			best = clip
	return best


## way: which way the blow throws them, as an angle from where they face. heavy: thrown, and not only let go of. Gives [clip, the way it goes].
static func fall(has: Dictionary, way: float, soft: bool) -> Array:
	if soft and absf(way) < 1.2 and has.has("death_knees"):
		return ["death_knees", 0.0]
	var best: String = "death"
	for clip: String in FALLS:
		if has.has(clip) and absf(angle_difference(way, FALLS[clip])) < absf(angle_difference(way, FALLS[best])) - 0.01:
			best = clip
	return [best, FALLS[best]]
