class_name Captions extends RefCounted
## What a sound in a fight would have told somebody who hears it: whose voice it was, and what it means. Settings turns them on,
## and they come by themselves when the sound is off. Kept with the other choices of the device, not in the save.

const HOLD: float = 1.8
const WORDS: Dictionary = {
	"hurt": "{who} cries out",
	"hero_die": "{who} falls",
	"roar": "{who} roars", "phase": "{who} roars", "horn": "{who} roars",
	"ambush": "Something is coming",
	"keeper": "Somebody is here",
	"rises": "{who} gets up again",
	"portal": "The way home opens",
	"flare": "A flare goes up", "reserve": "The reserve comes in", "formation": "They change their line",
	"refuse": "{who} will not", "panic": "{who} loses their nerve", "topple": "{who} goes down", "intercept": "Somebody steps in front of {who}",
	"find": "Something is found", "trace": "Something is found", "scavenge": "Something is picked up", "shop": "Something is bought",
	"barricade": "A barricade goes up", "mend": "Something is mended", "structure_down": "Something falls",
	"gust": "The wind rises", "relight": "A light is lit", "snuff": "A light goes out", "camp": "Camp is made",
	"ground": "The ground changes", "surprise": "Something unexpected", "wayback": "A way home to choose",
	"burrow": "{who} goes under the ground", "emerge": "{who} comes up", "vanish": "{who} is gone from sight",
	"clad": "{who} hardens", "refreeze": "The ice closes on {who}",
	"collide": "{who} runs into a friend", "caught": "{who} catches a weapon", "knee": "{who} is down on one knee", "above": "Something heavy walks overhead", "collar": "{who} is pulled up again",
	"stroke": "A bell strikes", "fell_in": "{who} falls into the dark",
}
## Blows, shots and guards are seen where they land, in numbers and in how people move. A sound that tells of one needs no words.
const SEEN: Array[String] = ["hit", "block", "dodge", "guard", "burst", "shoot", "impact", "structure_hit", "heal", "boss_throws", "boss_flings", "boss_sheds", "boss_open", "boss_kneels", "boss_hunts", "boss_asks_duel", "overreach", "stumble", "turned_blow", "pushed", "kicked", "tripped", "crossed", "backs", "steps_in", "angry", "waves", "pan", "draws", "feint", "salutes"]

static var on: bool = false


## The player's own choice, or no sound to hear it by.
static func wanted() -> bool:
	return on or Sound.mute or float(Sound.levels["effects"]) <= 0.001


## Blows come many in a second: only the hard ones are told, or nobody could read the rest.
static func words(sim: CombatSimulator, event: Dictionary) -> String:
	var t: String = str(event.get("t", ""))
	if not WORDS.has(t) or t == "hurt" and not bool(event["heavy"]):
		return ""
	var u: CombatUnit = sim.unit(int(event.get("uid", -1)))
	if u == null and str(WORDS[t]).contains("{who}"):
		return ""
	return str(WORDS[t]).format({"who": "" if u == null else u.hero.given_name() if u.hero != null else u.label})
