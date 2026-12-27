class_name MemorialArchive extends RefCounted
## The dead, and what came back of them.

var extra_slots: int = 0                 # from the building's level, set by GameSession
var fallen: Array[Dictionary] = []      # {name, star, class, world, day, cause, kills, floor}
var relics: Array[Dictionary] = []      # enshrined weapons
var recovered: Array[Dictionary] = []   # carried home, waiting for the Master to decide


func slots() -> int:
	return int(Tables.table("facilities")["facilities"]["memorial"]["display_slots"]) + extra_slots


func record_death(h: HeroData, world: String, day: int, cause: String, floor_num: int) -> void:
	fallen.append({
		"id": h.hero_id, "name": h.hero_name, "star": h.star_rank, "class": h.hero_class, "profession": h.profession,
		"world": world, "day": day, "cause": cause, "floor": floor_num, "kills": h.kills, "visual": h.visual.duplicate(),
	})


func recover(h: HeroData, world: String) -> Dictionary:
	var w: Dictionary = h.weapon.duplicate()
	w["owner"] = h.hero_name
	w["owner_id"] = h.hero_id
	w["owner_kills"] = h.kills
	w["owner_world"] = world
	w["durability"] = maxf(h.equipped_weapon_durability, 20.0)
	recovered.append(w)
	return w


func enshrine(relic: Dictionary) -> bool:
	if relics.size() >= slots():
		return false
	recovered.erase(relic)
	relics.append(relic)
	return true


## Multiplies every grief-type stress gain. Five relics make it 0.75.
func grief_factor() -> float:
	return maxf(0.0, 1.0 - relics.size() * Tables.economy("relic_grief_cut"))


func to_dict() -> Dictionary:
	return {"fallen": fallen.duplicate(true), "relics": relics.duplicate(true), "recovered": recovered.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	fallen.assign((d["fallen"] as Array).duplicate(true))
	relics.assign((d["relics"] as Array).duplicate(true))
	recovered.assign((d["recovered"] as Array).duplicate(true))
