class_name LobbyUtilityAI extends RefCounted
## Every in-world hour each hero scores what they could do. LobbyLife picks from these scores and says why.
## A post raises the score of its work, it does not force it: a starving smith still leaves the anvil.

const ACTIONS: Array[String] = ["Train", "Craft", "Cook", "Eat", "Rest", "Heal", "Talk", "Mourn", "Duel", "Brood", "Petition",
	"Build", "Compose", "Dig", "Study", "Spar", "Own", "Help", "Stroll"]

## What long shifts apply to. Drill is not on the list: nobody learns anything asleep on their feet.
const LONG_WORK: Array[String] = ["Craft", "Cook", "Build", "Compose", "Dig", "Study"]
const OVERTIME_END: float = 96.0

## An order to everybody. Nobody leaves their post for good over it: it is forgotten at dawn.
const WHOLE: Dictionary = {"train": "Train", "rest": "Rest"}
const ORDER_PULL: float = 1.1

## Work that only exists at one post.
const POST_WORK: Dictionary = {"workshop": "Build", "altar": "Compose", "dig": "Dig", "tactics": "Study", "arena": "Spar"}


## Who takes an order to everybody. Not the hurt, and nobody drills who is starving, worn out, or done with the Master.
static func obeys(h: HeroData, order: String) -> bool:
	if not h.persistent_injuries.is_empty() or h.station == "infirmary":
		return false
	return order == "rest" or h.fatigue < 80.0 and h.hunger < 80.0 and h.loyalty >= 20.0


static func scores(h: HeroData, ctx: Dictionary) -> Dictionary:
	var night: bool = ctx["hour"] >= 22 or ctx["hour"] < 6
	var panic: float = ctx["panic"]
	var s: Dictionary = {}
	s["Eat"] = pow(h.hunger / 100.0, 2.0) * 1.7 if ctx["rations"] > 0.0 else 0.0
	if str(ctx.get("thinks", "")) == "dead":          # why should somebody dead be hungry? At the end they are, see LobbyLife
		s["Eat"] *= 0.55
	s["Rest"] = pow(h.fatigue / 100.0, 1.6) * 1.5 + (0.55 if night else 0.0)
	s["Heal"] = (0.50 + 0.15 * h.persistent_injuries.size()) if not h.persistent_injuries.is_empty() else 0.0
	# Fear of being next makes people practise harder
	s["Train"] = 0.30 + panic * 0.0045 + (0.08 if h.has_trait("Quick Study") else 0.0) - h.fatigue * 0.003
	s["Craft"] = 0.12 + float(h.artisan_aptitudes.get("blacksmithing", 0)) * 0.0015
	s["Cook"] = 0.12 + float(h.artisan_aptitudes.get("cooking", 0)) * 0.0015
	s["Talk"] = 0.28 + (0.12 if ctx["has_friend"] else 0.0) - (0.2 if night else 0.0)
	s["Mourn"] = 0.75 if ctx["grieving"] else 0.0
	s["Duel"] = 0.34 + h.stress * 0.003 if ctx["has_feud"] and not night else 0.0
	s["Brood"] = pow(h.stress / 100.0, 2.0) * 0.9 + panic * 0.003
	s["Petition"] = (0.55 if h.loyalty < 30.0 else 0.0) + (0.25 if ctx["overcrowded"] else 0.0)
	# For whoever nobody asked anything of: a thing of their own, somebody to lend a hand to, or a look round
	s["Own"] = 0.0 if night else 0.2 if Nature.nothing_left(h) else 0.36
	s["Help"] = 0.0 if night or not ctx.get("busy", false) or h.fatigue > 70.0 else 0.33
	s["Stroll"] = 0.0 if night or h.fatigue > 80.0 else 0.29
	match h.station:
		"yard":
			s["Train"] += 0.55
		"smithy":
			s["Craft"] += 0.75
		"mess":
			s["Cook"] += 0.75
		"infirmary":
			s["Heal"] += 0.70
		"barracks":
			s["Rest"] += 0.10
	for post: String in POST_WORK:
		s[POST_WORK[post]] = 0.90 if h.station == post else 0.0
	if h.station != "smithy":
		s["Craft"] = 0.0
	if h.station != "mess":
		s["Cook"] = 0.0
	if night:
		for work: String in ["Train", "Craft", "Cook", "Build", "Compose", "Dig", "Study", "Spar"]:
			s[work] *= 0.85 if h.overtime else maxf(0.45, Traits.sum(h, "night_work"))
	if WHOLE.has(str(ctx.get("order", ""))) and obeys(h, ctx["order"]):
		s[WHOLE[ctx["order"]]] += ORDER_PULL
	if h.overtime and h.fatigue < OVERTIME_END:         # they stay until they cannot
		for work: String in LONG_WORK:
			if float(s[work]) > 0.4:
				s[work] += 1.05
	return s
