class_name Captions extends RefCounted
## Short words for the sounds that matter in a fight. Off until Settings turns them on. Kept with the other
## choices of the device, not in the save.

const HOLD: float = 1.8
const WORDS: Dictionary = {
	"hurt": "Pain",
	"die": "Death",
	"hero_die": "Death",
	"horn": "Horn",
	"roar": "Horn",
	"phase": "Horn",
	"ambush": "Coming",
	"portal": "Coming",
	"rises": "Coming",
	"keeper": "Coming",
}

static var on: bool = false


static func word(event: Dictionary) -> String:
	return str(WORDS.get(str(event.get("t", "")), ""))
