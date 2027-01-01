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
var extra_beds: int = 0          # from the level of the base, set by GameSession and never saved
var dimension: String = ""       # where the settlement floats, see HomeDimension. "" is the first layout
var laid: Dictionary = {}:                  # what stands somewhere else than the seed put it, see Layout
	set(v):
		laid = v
		_plan_now = {}
var laid_before: Dictionary = {}  # one step back
var layouts: Array[Dictionary] = []      # {name, laid}
var garden: Array[Dictionary] = []:          # paths, fences, lamps and flowers the Master laid out, see Garden
	set(v):
		garden = v
		_plan_now = {}
var cleared_hours: float = 0.0   # of work on the spot that is being cleared, see Garden.work
var land: Array[Dictionary] = []:            # ground taken in outside the old wall, see Outland
	set(v):
		land = v
		_plan_now = {}
var inside: Dictionary = {}      # furniture that was moved, see Inside
var dress: Dictionary = {}       # what buildings were chosen to be made of, see Dress
var _plan_now: Dictionary = {}
var _plan_for: String = ""
var plots: Dictionary = {}       # building -> the ground the Master chose for it, named after whoever stands there by default
var wards: Dictionary = {}       # what has been won back of the wards above, see Wards. Empty: everything is open
var armory: Array[Dictionary] = []
var armours: Array[Dictionary] = []
var elements: Dictionary = {"fire": 0, "water": 0, "wind": 0}
var revolt: Dictionary = {}              # who has had enough of the Master, and the Master's word, see Revolt
var decrees: Dictionary = {}             # house rule -> the day it was read out, see House
var officers: Dictionary = {}            # office -> {id, last}, see Officers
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
	return int(rows()["barracks"]["beds"][level("barracks") - 1]) + extra_beds


func built(station: String) -> bool:
	return level(station) > 0


## Rooms on one terrace. The Vanguard Quarters add five a level.
func terrace_beds(terrace: int) -> int:
	if not Wards.open(self, terrace):
		return 0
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


## How good a batch turns out.
func batch(skill: float) -> float:
	return clampf(0.10 + 0.55 * skill + 0.08 * (level("mess") - 1), 0.0, 1.0)


## A batch goes in with what is there, so one good cook lifts the larder slowly.
func stock_larder(made: float, skill: float) -> void:
	var good: float = batch(skill)
	fare = (fare * rations + good * made) / maxf(0.01, rations + made)
	rations += made


## The best cuts go up the stairs.
static func plate_for(good: float, terrace: int) -> float:
	return clampf(good + (0.15 if terrace == 3 else 0.0), 0.0, 1.0)


static func fare_name(good: float) -> String:
	return "Thin gruel" if good < 0.2 else "Plain stew" if good < 0.4 else "A proper supper" if good < 0.6 else "Roast and fresh bread" if good < 0.8 else "A feast"


# ------------------------------------------------------------------ ground

static func ground() -> Dictionary:
	return Tables.table("facilities")["plots"]


## The plan this settlement was made with, or {} for the ones that were laid out by hand and by version 1.
func plan() -> Dictionary:
	if not HomeDimension.planned(dimension):
		return {}
	if _plan_now.is_empty() or _plan_for != dimension:
		_plan_for = dimension
		_plan_now = Layout.over(seed_plan(), laid).duplicate()
		_plan_now["garden"] = garden
	return _plan_now


## The same before anything was moved, with the land that was won.
func seed_plan() -> Dictionary:
	return Outland.over(HomeDimension.row(dimension).get("plan", {}), land)


## The building that shares ground with this one, or "".
static func partner(station: String) -> String:
	for pair: Array in ground()["pairs"]:
		if pair.has(station):
			return pair[1] if pair[0] == station else pair[0]
	return ""


## Where it stands, or would stand.
func spot_of(station: String) -> String:
	if plots.has(station):
		return plots[station]
	if HomeDimension.planned(dimension):
		return ""
	var other: String = partner(station)
	return other if other != "" and plots.get(other, "") == station else station


## "stairs" or "far" for a piece of ground.
static func side_of_spot(spot: String) -> String:
	for pair: Array in ground()["pairs"]:
		if pair.has(spot):
			return "stairs" if pair[0] == spot else "far"
	return ""


## The same for any settlement: a plan knows its own stairs.
func side_at(spot: String) -> String:
	return HomePlan.side(plan(), spot) if HomeDimension.planned(dimension) else side_of_spot(spot)


## The side that counts for a building. Only ground the Master chose does anything, so older accounts are as they were.
func side_of(station: String) -> String:
	return side_at(plots[station]) if plots.has(station) else ""


## Ground still open to a building that is not up yet: two choices, or one once its neighbour has taken the other.
func spots_for(station: String) -> Array[String]:
	if HomeDimension.planned(dimension):
		return _plots_for(station)
	var out: Array[String] = []
	var other: String = partner(station)
	if other == "" or built(station):
		return out
	for spot: String in [station, other]:
		if not ((built(other) or plots.has(other)) and spot_of(other) == spot):
			out.append(spot)
	out.sort_custom(func(a: String, _b: String) -> bool: return side_of_spot(a) == "stairs")
	return out


## Open plots it may go up on, those by the stairs first. One that would leave a later building without any ground is not offered.
func _plots_for(station: String) -> Array[String]:
	var out: Array[String] = []
	var p: Dictionary = plan()
	if built(station) or plots.has(station):
		return out
	for plot: String in p["plots"]:
		if not Wards.open(self, int(p["plots"][plot]["ward"]) + 1) or plots.values().has(plot) or not HomePlan.fits(p, station, plot):
			continue
		var then: Dictionary = plots.duplicate()
		then[station] = plot
		if HomePlan.share_out(p, HomePlan.buildings(), then).size() >= HomePlan.share_out(p, HomePlan.buildings(), plots).size():
			out.append(plot)
	var rank: Dictionary = {"stairs": 0, "far": 1, "": 2}
	out.sort_custom(func(a: String, b: String) -> bool:
		var x: int = rank[side_at(a)]
		var y: int = rank[side_at(b)]
		return x < y or (x == y and a < b))
	return out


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
		"levels": levels.duplicate(), "plots": plots.duplicate(), "laid": laid.duplicate(true), "laid_before": laid_before.duplicate(true), "layouts": layouts.duplicate(true), "dress": dress.duplicate(true), "inside": inside.duplicate(true), "garden": garden.duplicate(true), "land": land.duplicate(true), "cleared_hours": cleared_hours, "armory": armory.duplicate(true), "armours": armours.duplicate(true),
		"elements": elements.duplicate(), "stock": stock.duplicate(), "blueprints": blueprints.duplicate(), "dimension": dimension, "wards": wards.duplicate(true), "decrees": decrees.duplicate(), "revolt": revolt.duplicate(true), "officers": officers.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	gold = d["gold"]
	gems = d["gems"]
	rations = d["rations"]
	fare = d.get("fare", 0.3)
	scrap = d["scrap"]
	stones = d["stones"]
	lobby_panic = d["panic"]
	levels.merge(d["levels"], true)      # rows added since the save was written keep their starting level
	plots = (d.get("plots", {}) as Dictionary).duplicate()
	laid = (d.get("laid", {}) as Dictionary).duplicate(true)
	laid_before = (d.get("laid_before", {}) as Dictionary).duplicate(true)
	layouts.assign((d.get("layouts", []) as Array).duplicate(true))
	garden = Garden.read_all(d.get("garden", []))
	land = Outland.read_all(d.get("land", []))
	cleared_hours = float(d.get("cleared_hours", 0.0))
	dress = (d.get("dress", {}) as Dictionary).duplicate(true)
	inside = Inside.read_all(d.get("inside", {}))
	dimension = d.get("dimension", "")
	armory.assign((d["armory"] as Array).duplicate(true))
	armours.assign((d.get("armours", []) as Array).duplicate(true))
	elements.merge(d.get("elements", {}), true)
	stock.merge(d.get("stock", {}), true)
	decrees = (d.get("decrees", {}) as Dictionary).duplicate()
	revolt = (d.get("revolt", {}) as Dictionary).duplicate(true)
	officers = (d.get("officers", {}) as Dictionary).duplicate(true)
	blueprints.assign(d.get("blueprints", []))
	wards = (d.get("wards", {}) as Dictionary).duplicate(true)
	Wards.mend(self)
