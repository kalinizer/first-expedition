class_name Blows extends RefCounted
## Which drawing of a blow is shown, and which of a fall. The rules have already decided everything that counts; this only looks at the body.
##
## A blow is chosen once, as the arm begins to go back: the one that begins closest to where the hand already is, goes for the part
## that will be struck, and is not the one just seen. So the end of one blow is the beginning of the next. See docs/APEX_MOTION/research.

## What else a weapon can do that does this.
const ALSO: Dictionary = {"weapon_swing": ["weapon_swing", "back_cut", "low_cut"], "chop": ["chop", "weapon_swing"], "attack": ["attack", "pole_sweep", "pole_high"]}
## And with what it does it: the same for the enemies, who have no roads and no strings.
const WITH: Dictionary = {
	"greatsword": ["great_round", "great_back", "great_split"],
	"knife": ["knife_in", "knife_away", "knife_low"],
	"axe": ["chop", "axe_side", "axe_rise", "axe_poke"], "hammer": ["chop", "axe_side", "axe_rise"], "club": ["chop", "axe_side", "axe_rise"], "pick": ["chop", "axe_side"],
	"sword": ["weapon_swing", "back_cut", "low_cut", "high_cut", "rise_cut", "down_left", "rise_right", "draw_cut"],
	"cleaver": ["weapon_swing", "back_cut", "high_cut", "down_left"], "sabre": ["weapon_swing", "back_cut", "draw_cut", "rise_cut"],
	"spear": ["attack", "pole_slide", "pole_short", "pole_high", "pole_sweep"], "fork": ["attack", "pole_slide", "pole_high"]}
const LOW: Array[String] = ["low_cut", "knife_low", "axe_rise", "rise_cut", "rise_right", "pole_slide"]
const HIGH: Array[String] = ["high_cut", "down_left", "great_split", "chop", "pole_high", "axe_poke", "pole_short"]
## How badly a blow suits a part, in metres the hand would rather go out of its way.
const SUITS: Dictionary = {
	"weapon_swing": {"head": 0.05, "leg": 0.45}, "back_cut": {"head": 0.05, "leg": 0.45}, "low_cut": {"head": 1.2, "body": 0.45, "arm": 0.55, "leg": -0.3},
	"chop": {"head": -0.1, "leg": 0.3},
	"attack": {"head": 0.25, "leg": 0.2}, "pole_sweep": {"head": 0.7, "leg": 0.0, "arm": 0.05, "body": 0.1}, "pole_high": {"head": -0.25, "leg": 1.2, "body": 0.3, "arm": 0.2}}
const AGAIN: float = 0.35               # and how far to avoid the same one twice
const FALLS: Dictionary = {"death": PI, "death_front": 0.0, "death_side_l": PI / 2.0, "death_side_r": -PI / 2.0}      # clip -> which way the body goes, from where it faces


## act: what the weapon does by itself. has: the clips this kind of body has. hand: where the hand is. coils: clip -> where that hand goes first.
static func choose(act: String, has: Dictionary, part: String, hand: Vector3, last: String, coils: Callable, main: String = "") -> String:
	var best: String = act
	var least: float = INF
	var does: Array = WITH.get(main, []) if ALSO.has(act) or act == "stab" and main == "knife" else []
	if does.is_empty() or not has.has(does[-1]):
		does = ALSO.get(act, [])
	for clip: String in does:
		if not has.has(clip):
			continue
		var cost: float = hand.distance_to(coils.call(clip)) + _suits(clip, part.get_slice("_", 0)) + (AGAIN if clip == last else 0.0)
		if cost < least:
			least = cost
			best = clip
	return best


static func _suits(clip: String, part: String) -> float:
	if SUITS.has(clip):
		return float((SUITS[clip] as Dictionary).get(part, 0.0))
	return (0.6 if part == "head" else -0.15 if part == "leg" else 0.0) if LOW.has(clip) else (0.5 if part == "leg" else -0.1 if part == "head" else 0.0) if HIGH.has(clip) else 0.1


## What they swing, in the words of WITH. Two hands on a great sword or none.
static func held(layers: Array[String]) -> String:
	for l: String in layers:
		if l.begins_with("main_"):
			return l.trim_prefix("main_").trim_suffix("_slim").trim_suffix("_gob").trim_suffix("_hob")
	return ""


## A beast bites, claws, jumps or shakes what it has hold of: another one each time, and no two of a pack begin with the same.
static func beast(act: String, has: Dictionary, last: String, who: int) -> String:
	if act != "attack":
		return act
	var can: Array[String] = ["attack"]
	for clip: String in ["beast_claw", "beast_jump", "beast_shake"]:
		if has.has(clip):
			can.append(clip)
	var at: int = can.find(last)
	return can[posmod(who, can.size())] if at < 0 else can[(at + 1 + posmod(who / 7, 2)) % can.size()]


## way: which way the blow throws them, as an angle from where they face. heavy: thrown, and not only let go of. Gives [clip, the way it goes].
static func fall(has: Dictionary, way: float, soft: bool) -> Array:
	if soft and absf(way) < 1.2 and has.has("death_knees"):
		return ["death_knees", 0.0]
	var best: String = "death"
	for clip: String in FALLS:
		if has.has(clip) and absf(angle_difference(way, FALLS[clip])) < absf(angle_difference(way, FALLS[best])) - 0.01:
			best = clip
	return [best, FALLS[best]]
