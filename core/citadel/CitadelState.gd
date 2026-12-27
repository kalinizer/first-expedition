class_name CitadelState extends RefCounted
## Stores, facility levels, housing and the shared mood of the place.

var gold: int = 0
var gems: int = 0
var rations: float = 0.0
var scrap: int = 0
var stones: int = 0
var lobby_panic: float = 0.0     # 0 to 100, fear of the Master. Synthesis raises it, days lower it.
var levels: Dictionary = {}
var armory: Array[Dictionary] = []


func _init() -> void:
	gold = int(Tables.economy("start_gold"))
	gems = int(Tables.economy("start_gems"))
	rations = Tables.economy("start_rations")
	scrap = int(Tables.economy("start_scrap"))
	stones = int(Tables.economy("start_stones"))
	for id: String in rows():
		levels[id] = 1


static func rows() -> Dictionary:
	return Tables.table("facilities")["facilities"]


static func housing_cap() -> int:
	return int(Tables.table("facilities")["housing_cap"])


func slots(station: String) -> int:
	return int(rows()[station]["slots"])


func level(station: String) -> int:
	return int(levels[station])


## 1.0 at level 1, +25% a level.
func power(station: String) -> float:
	return 1.0 + 0.25 * (level(station) - 1)


## -1 when there is nothing left to buy.
func upgrade_cost(station: String) -> int:
	var costs: Array = rows()[station]["upgrade_cost"]
	return int(costs[level(station) - 1]) if level(station) <= costs.size() else -1


func upgrade(station: String) -> bool:
	var cost: int = upgrade_cost(station)
	if cost < 0 or gold < cost:
		return false
	gold -= cost
	levels[station] = level(station) + 1
	return true


func to_dict() -> Dictionary:
	return {"gold": gold, "gems": gems, "rations": rations, "scrap": scrap, "stones": stones, "panic": lobby_panic,
		"levels": levels.duplicate(), "armory": armory.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	gold = d["gold"]
	gems = d["gems"]
	rations = d["rations"]
	scrap = d["scrap"]
	stones = d["stones"]
	lobby_panic = d["panic"]
	levels = (d["levels"] as Dictionary).duplicate()
	armory.assign((d["armory"] as Array).duplicate(true))
