class_name ClimbRun extends RefCounted
## The body of tests/Climb.gd, apart because it names project classes.
## The player it imitates patrols until the squad is about as strong as the floor asks, builds what helps, heals people first,
## gives orders in the fight and promotes whoever is ready.

var raids: int = 110                   # somebody who has not got further by then has given up
## Average level it waits for. Floors 4 and up name their own, and it goes in one below that.
const READY: Array[int] = [0, 0, 3, 8]
var doors: bool = false                 # goes through an open weekday door instead of on patrol, when the squad is up to it
var hasty: bool = false                  # goes up whenever it has five people, whatever they can do

const BUILDS: Array[String] = ["yard", "barracks", "mess", "smithy", "tactics", "quarters"]


func run(a: PackedStringArray) -> void:
	var n: int = int(a[0]) if a.size() > 0 else 4
	var diff: String = a[1] if a.size() > 1 else "Standard"
	var from: int = int(a[2]) if a.size() > 2 else 1
	hasty = a.size() > 3 and a[3] == "hasty"
	doors = a.size() > 3 and a[3] == "doors"
	raids = int(a[4]) if a.size() > 4 else raids
	for i: int in n:
		print("CLIMB ", JSON.stringify(_play(from + i, diff)))


func _ready_for(s: GameSession, f: int) -> int:
	if f < READY.size():
		return READY[f]
	return int(Tables.table("floors_1_20")["floors"][str(f)]["level"]) - 1


func _play(seed_value: int, diff: String) -> Dictionary:
	var s: GameSession = GameSession.create(seed_value, diff)
	HomeDimension.begin(s)
	var bot: TestBot = TestBot.new(s)
	var out: Dictionary = {"seed": seed_value, "diff": diff, "floors": {}, "raids": 0, "patrols": 0, "patrol_dead": 0, "promoted": 0, "trials": 0, "changed": []}
	var idle: int = 0
	while s.floors_cleared < TowerGenerator.top_floor() and int(out["raids"]) < raids and idle < 40:
		_morning(s, bot, out)
		var f: int = s.floors_cleared + 1
		var level: float = bot.average_level()
		var few: bool = bot.squad().size() < 5
		var patrol: bool = f > 1 and (few or not hasty and level < _ready_for(s, f))
		if few and f == 1 and s.heroes.size() >= 5:
			patrol = false
		var hurt: int = s.heroes.filter(func(h: HeroData) -> bool: return not h.persistent_injuries.is_empty() or h.stress > 60.0).size()
		var went: Dictionary = {}
		if hurt * 2 <= s.heroes.size():              # otherwise a day in bed
			went = bot.go(_patrol(s, level) if patrol else f)
		if went.is_empty():
			idle += 1
		else:
			idle = 0
			out["raids"] += 1
			if patrol:
				out["patrols"] += 1
				out["doors"] = int(out.get("doors", 0)) + int(SideDoors.is_door(int(went["floor"])))
				out["patrol_dead"] += went["dead"].size()
			else:
				var row: Dictionary = out["floors"].get(str(f), {"tries": 0, "dead": 0, "level": level, "first": went["outcome"], "day": s.clock.day()})
				row["tries"] += 1
				row["dead"] += went["dead"].size()
				row["won"] = went["outcome"] == "clear"
				out["floors"][str(f)] = row
		_morning(s, bot, out)
		s.wait_until_dawn()
		if Traits.this_morning(s) != "":
			for h: HeroData in s.heroes:
				if not h.changes.is_empty() and int(h.changes[-1]["day"]) == s.clock.day():
					out["changed"].append("%s to %s" % [h.changes[-1]["from"], h.changes[-1]["to"]])
	out["reached"] = s.floors_cleared
	out["days"] = s.clock.day()
	out["buried"] = s.memorial.fallen.size()
	out["people"] = s.heroes.size()
	out["level"] = bot.average_level()
	out["roads"] = []                   # of those still here
	out["techniques"] = []
	for h: HeroData in s.heroes:
		for k: String in h.roads:
			out["roads"].append("%s/%s" % [k, h.roads[k]])
		out["techniques"].append_array(h.fused_skills)
	return out


## The highest cleared floor the squad is comfortably above.
func _patrol(s: GameSession, level: float) -> int:
	if doors and squad_is_up_to(s, level):
		for id: String in SideDoors.open(s):
			if SideDoors.problem(s, SideDoors.number(s, id)) == "":
				return SideDoors.number(s, id)
	var best: int = 1
	for f: int in range(2, s.floors_cleared + 1):
		if level >= _ready_for(s, f) + 1:
			best = f
	return best


func squad_is_up_to(s: GameSession, level: float) -> bool:
	return SideDoors.unlocked(s) and level >= SideDoors.asks(SideDoors.depth(s))


func _morning(s: GameSession, bot: TestBot, out: Dictionary) -> void:
	bot.manage()
	if s.citadel.gold > 4000:
		for id: String in BUILDS:
			if s.upgrade_facility(id)["ok"]:
				break
	for h: HeroData in s.heroes.duplicate():
		if PromotionEngine.grit(h) >= 0.55 and s.start_promotion(h.hero_id)["ok"]:
			out["trials"] += 1
			out["promoted"] += int(s.trial["success"])
			s.conclude_promotion()
			break
