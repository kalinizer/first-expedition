class_name CitadelState extends RefCounted
## Stores, facility levels, housing and the shared mood of the place.

var gold: int = 0
var gems: int = 0
var rations: float = 0.0
var fare: float = 0.3            # how good the food in the larder is, 0 to 1. 0.3 is plain and does nothing either way
var scrap: int = 0
var stones: int = 0
var lobby_panic: float = 0.0     # 0 to 100, fear of the Master. Synthesis raises it, days lower it.
var levels: Dictionary = {}
var armory: Array[Dictionary] = []
var armours: Array[Dictionary] = []
var elements: Dictionary = {"fire": 0, "water": 0, "wind": 0}
var stock: Dictionary = {"calming_potion": 0, "healing_potion": 0, "barricade": 0}
var blueprints: Array[String] = []   # weapon kinds the Lost Forge has taught


func _init() -> void:
	gold = int(Tables.economy("start_gold"))
	gems = int(Tables.economy("start_gems"))
	rations = Tables.economy("start_rations")
	scrap = int(Tables.economy("start_scrap"))
	stones = int(Tables.economy("start_stones"))
	for id: String in rows():
		levels[id] = 0 if int(rows()[id]["build_cost"]) > 0 else 1


static func rows() -> Dictionary:
	return Tables.table("facilities")["facilities"]


func housing_cap() -> int:
	return int(rows()["barracks"]["beds"][level("barracks") - 1])


func built(station: String) -> bool:
	return level(station) > 0


## Rooms on one terrace. The Vanguard Quarters add five a level.
func terrace_beds(terrace: int) -> int:
	var beds: int = int(Tables.table("facilities")["terraces"][str(terrace)]["beds"])
	return beds * level("quarters") if terrace == 3 else beds


static func terrace_row(terrace: int) -> Dictionary:
	return Tables.table("facilities")["terraces"][str(terrace)]


func slots(station: String) -> int:
	return int(rows()[station]["slots"])


func level(station: String) -> int:
	return int(levels.get(station, 0))


## 1.0 at level 1, +25% a level, 0 when not built.
func power(station: String) -> float:
	return 1.0 + 0.25 * (level(station) - 1) if built(station) else 0.0


## A batch goes in with what is there, so one good cook lifts the larder slowly.
func stock_larder(made: float, skill: float) -> void:
	var good: float = clampf(0.10 + 0.55 * skill + 0.08 * (level("mess") - 1), 0.0, 1.0)
	fare = (fare * rations + good * made) / maxf(0.01, rations + made)
	rations += made


## The best cuts go up the stairs.
static func plate_for(good: float, terrace: int) -> float:
	return clampf(good + (0.15 if terrace == 3 else 0.0), 0.0, 1.0)


static func fare_name(good: float) -> String:
	return "Thin gruel" if good < 0.2 else "Plain stew" if good < 0.4 else "A proper supper" if good < 0.6 else "Roast and fresh bread" if good < 0.8 else "A feast"


## The price of building it, or of the next level. -1 when there is nothing left to buy.
func upgrade_cost(station: String) -> int:
	if not built(station):
		return int(rows()[station]["build_cost"])
	var costs: Array = rows()[station]["upgrade_cost"]
	return int(costs[level(station) - 1]) if level(station) <= costs.size() else -1


## price is what the session agreed on, when somebody who knows wood has brought it down.
func upgrade(station: String, price: int = -1) -> bool:
	var cost: int = upgrade_cost(station) if price < 0 else price
	if cost < 0 or gold < cost:
		return false
	gold -= cost
	levels[station] = level(station) + 1
	return true


func to_dict() -> Dictionary:
	return {"gold": gold, "gems": gems, "rations": rations, "fare": fare, "scrap": scrap, "stones": stones, "panic": lobby_panic,
		"levels": levels.duplicate(), "armory": armory.duplicate(true), "armours": armours.duplicate(true),
		"elements": elements.duplicate(), "stock": stock.duplicate(), "blueprints": blueprints.duplicate()}


func from_dict(d: Dictionary) -> void:
	gold = d["gold"]
	gems = d["gems"]
	rations = d["rations"]
	fare = d.get("fare", 0.3)
	scrap = d["scrap"]
	stones = d["stones"]
	lobby_panic = d["panic"]
	levels.merge(d["levels"], true)      # rows added since the save was written keep their starting level
	armory.assign((d["armory"] as Array).duplicate(true))
	armours.assign((d.get("armours", []) as Array).duplicate(true))
	elements.merge(d.get("elements", {}), true)
	stock.merge(d.get("stock", {}), true)
	blueprints.assign(d.get("blueprints", []))
