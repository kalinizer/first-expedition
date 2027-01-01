class_name Captions extends RefCounted
## What a sound in a fight would have told somebody who hears it: whose voice it was, and what it means. Off until Settings turns
## them on. Kept with the other choices of the device, not in the save.

const HOLD: float = 1.8
const WORDS: Dictionary = {
	"hurt": "{who} cries out",
	"hero_die": "{who} falls",
	"roar": "{who} roars", "phase": "{who} roars", "horn": "{who} roars",
	"ambush": "Something is coming",
	"keeper": "Somebody is here",
	"rises": "{who} gets up again",
	"portal": "The way home opens",
}

static var on: bool = false


## Blows come many in a second: only the hard ones are told, or nobody could read the rest.
static func words(sim: CombatSimulator, event: Dictionary) -> String:
	var t: String = str(event.get("t", ""))
	if not WORDS.has(t) or t == "hurt" and not bool(event["heavy"]):
		return ""
	var u: CombatUnit = sim.unit(int(event.get("uid", -1)))
	if u == null and str(WORDS[t]).contains("{who}"):
		return ""
	return str(WORDS[t]).format({"who": "" if u == null else u.hero.given_name() if u.hero != null else u.label})
