class_name MemorialArchive extends RefCounted
## The dead, and what came back of them.

var extra_slots: int = 0                 # from the building's level, set by GameSession
var fallen: Array[Dictionary] = []      # see record_death(). A name on this list never comes off it
var relics: Array[Dictionary] = []      # enshrined weapons
var recovered: Array[Dictionary] = []   # carried home, waiting for the Master to decide
var words: Array[Dictionary] = []       # what nobody can shout any more: {word, last: hero id, name, day, line}, see SalinMoments


func slots() -> int:
	return int(Tables.table("facilities")["facilities"]["memorial"]["display_slots"]) + extra_slots


func record_death(h: HeroData, world: String, day: int, cause: String, floor_num: int, story: Dictionary = {}) -> void:
	var row: Dictionary = {
		"id": h.hero_id, "name": h.hero_name, "star": h.star_rank, "class": h.hero_class, "profession": h.profession,
		"world": world, "day": day, "cause": cause, "floor": floor_num, "kills": h.kills, "visual": h.visual.duplicate(),
		"level": h.level, "age": h.age(), "expeditions": h.expeditions, "days": day - h.arrived_day + 1 if h.arrived_day > 0 else 0,
		"trauma": h.trauma, "marks": h.lasting_marks.duplicate(), "killer": "", "how": "", "last_words": "", "mourners": [],
		"arts": Masters.road_arts(h), "first_words": h.first_words, "called": h.nick, "dimension": h.home_dimension_id,
	}
	row.merge(story, true)
	fallen.append(row)


func record_word(row: Dictionary) -> void:
	words.append(row.duplicate())


## By whose hand it ended, where that matters to those who stay: "pad", "example", "altar", "chamber", "home" (of age or illness), or "" for the Tower. A row from
## before this was written down is known by its words.
static func way(f: Dictionary) -> String:
	if f.has("way"):
		return f["way"]
	var cause: String = str(f.get("cause", ""))
	return "pad" if cause.begins_with("Synthesised") else "example" if cause == Revolt.words("cause") else "altar" if cause == AltarDescent.rules()["cause"] \
		else "chamber" if int(f.get("floor", 0)) == 0 else ""


## Whether somebody was put into this person on the Pad.
static func went_into(f: Dictionary, h: HeroData) -> bool:
	return f["into"] == h.hero_id if f.has("into") else str(f.get("cause", "")) == "Synthesised into " + h.hero_name


## What killed ours, and how often. The ones who came home can only say what did not: this is counted from the ones who did not.
func lessons() -> Dictionary:
	var out: Dictionary = {}
	for row: Dictionary in fallen:
		var by: String = str(row.get("killer", ""))
		if by != "":
			out[by] = int(out.get(by, 0)) + 1
	return out


func recover(h: HeroData, world: String) -> Dictionary:
	var w: Dictionary = relic_of(h, world)
	recovered.append(w)
	return w


## The weapon as it was in their hands.
static func relic_of(h: HeroData, world: String) -> Dictionary:
	var w: Dictionary = h.weapon.duplicate()
	w["arts"] = Masters.road_arts(h)
	w["owner"] = h.hero_name
	w["owner_id"] = h.hero_id
	w["owner_kills"] = h.kills
	w["owner_world"] = world
	w["worn_by"] = {"trim": h.visual.get("trim", 0)}       # a strip of cloth in their colour goes with it
	w["durability"] = maxf(h.equipped_weapon_durability, 20.0)
	return w


func enshrine(relic: Dictionary) -> bool:
	if relics.size() >= slots():
		return false
	recovered.erase(relic)
	relics.append(relic)
	return true


## What they were called: the name the squad gave them, or else their first name.
static func called(f: Dictionary) -> String:
	var nick: String = str(f.get("called", ""))
	return nick if nick != "" else str(f["name"]).get_slice(" ", 0)


## The row of one lost person, or {}. Rows written by older builds have fewer fields: read them with get().
func of(id: String) -> Dictionary:
	for f: Dictionary in fallen:
		if f["id"] == id:
			return f
	return {}


## Multiplies every grief-type stress gain. Five relics make it 0.75.
func grief_factor() -> float:
	return maxf(0.0, 1.0 - relics.size() * Tables.economy("relic_grief_cut"))


func to_dict() -> Dictionary:
	var d: Dictionary = {"fallen": fallen.duplicate(true), "relics": relics.duplicate(true), "recovered": recovered.duplicate(true)}
	if not words.is_empty():
		d["words"] = words.duplicate(true)
	return d


func from_dict(d: Dictionary) -> void:
	fallen.assign((d["fallen"] as Array).duplicate(true))
	for row: Dictionary in fallen:
		for one: Dictionary in row.get("mourners", []):
			one.erase("visual")               # older saves kept a copy of every mourner's face on every grave, and no page ever showed it
			one.erase("star")
	relics.assign((d["relics"] as Array).duplicate(true))
	recovered.assign((d["recovered"] as Array).duplicate(true))
	words.assign((d.get("words", []) as Array).duplicate(true))      # older saves have none
