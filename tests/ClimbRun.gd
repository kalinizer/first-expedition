class_name ClimbRun extends RefCounted
## The body of tests/Climb.gd, apart because it names project classes.
## The player it imitates patrols until the squad is about as strong as the floor asks, builds what helps, heals people first,
## gives orders in the fight and promotes whoever is ready. With "doors" it also goes through the side doors.

var raids: int = 240                     # somebody who has not got further by then has given up
## Average level it waits for. Floors 4 and up name their own, and it goes in one below that.
const READY: Array[int] = [0, 0, 3, 8]
const DARES: int = 2                     # levels below that at which it still goes to fetch somebody
var doors: bool = false                  # goes through a side door as well, on every second morning, when the squad is fit
var hard: bool = false                  # the first try at every floor is a hard climb, see StarRoad
var hasty: bool = false                  # goes up whenever it has five people, whatever they can do

var cruel: bool = false                  # goes up whoever is ready or not, and puts somebody on the Pad every third morning
var tame: bool = false                   # to compare: they never stand up to the Master together
var unworn: bool = false                 # to compare: nobody is ever worn down by the job
var strips: bool = false                 # to compare: no floor is open country
var diary: bool = false                  # a line for every time they go out
var _second: bool = false

const BUILDS: Array[String] = ["yard", "barracks", "mess", "smithy", "tactics", "quarters"]


func run(a: PackedStringArray) -> void:
	var n: int = int(a[0]) if a.size() > 0 else 4
	var diff: String = a[1] if a.size() > 1 else "Standard"
	var from: int = int(a[2]) if a.size() > 2 else 1
	hasty = a.size() > 3 and a[3] in ["hasty", "cruel"]
	doors = a.size() > 3 and a[3] == "doors"
	unworn = a.size() > 3 and a[3] == "unworn"
	tame = a.size() > 3 and a[3] == "tame"
	cruel = a.size() > 3 and a[3] == "cruel"
	Habits.paused = a.size() > 3 and a[3] == "unlearned"      # to compare: nobody on either side learns from a fight
	strips = a.size() > 3 and a[3] == "strips"
	hard = a.size() > 3 and a[3] == "hard"
	raids = int(a[4]) if a.size() > 4 and a[4].is_valid_int() else raids
	diary = a.has("diary")
	for word: String in a:                   # off=taken,camp: to compare, without these parts of mechanics.json
		if word.begins_with("off="):
			var without: Dictionary = Tables.table("mechanics").duplicate(true)
			for part: String in word.trim_prefix("off=").split(",", false):
				without[part]["on"] = false
			Tables.lay_over("mechanics", without)
	for i: int in n:
		print("CLIMB ", JSON.stringify(_play(from + i, diff)))


func _ready_for(s: GameSession, f: int) -> int:
	if f < READY.size():
		return READY[f]
	return int(Tables.table("floors_1_20")["floors"][str(f)]["level"]) - 1


func _play(seed_value: int, diff: String) -> Dictionary:
	var s: GameSession = GameSession.create(seed_value, diff)
	HomeDimension.begin(s)
	s.maps = s.maps and not strips
	var bot: TestBot = TestBot.new(s)
	var out: Dictionary = {"seed": seed_value, "diff": diff, "all": {}, "floors": {}, "raids": 0, "patrols": 0, "patrol_dead": 0, "promoted": 0, "trials": 0, "changed": [], "doors": {}, "taken": 0, "tried": 0, "fetched": 0, "late": 0, "pairs": 0, "did": {}}
	var idle: int = 0
	while s.floors_cleared < TowerGenerator.top_floor() and int(out["raids"]) < raids and idle < 40:
		_morning(s, bot, out)
		var f: int = s.floors_cleared + 1
		var level: float = bot.average_level()
		var few: bool = bot.squad().size() < 5
		var patrol: bool = f > 1 and (few or not hasty and level < _ready_for(s, f))
		if few and f == 1 and s.heroes.size() >= 5:
			patrol = false
		var goal: int = _patrol(s, level) if patrol else f
		var fetch: bool = Taken.is_one(s) and not few and level >= _ready_for(s, int(s.taken["floor"])) - DARES
		if fetch:                            # nobody waits seven days for a better morning
			goal = int(s.taken["floor"])
			patrol = goal < f
		var hurt: int = s.heroes.filter(func(h: HeroData) -> bool: return not h.persistent_injuries.is_empty() or h.stress > 60.0).size()
		var went: Dictionary = {}
		if hurt * 2 <= s.heroes.size() and not Revolt.gave_word(s, "revolt_dead"):              # otherwise a day in bed
			bot.hard = hard and not patrol and not out["floors"].has(str(f))
			went = bot.go(goal)
		if went.is_empty():
			idle += 1
		else:
			idle = 0
			out["raids"] += 1
			out["tried"] += int(fetch)
			for k: String in ["taken", "fetched"]:
				out[k] += int(went.has(k))
			out["pairs"] += int(went.has("pair"))
			if went.has("vow"):
				_more(out, "vow kept" if went["vow"]["kept"] else "vow broken")
			for e: Dictionary in went["timeline"]:
				if e["kind"] in ["camp", "leaves", "ground", "pair"]:
					out["did"][e["kind"]] = int(out["did"].get(e["kind"], 0)) + 1
				out["all"][e["kind"]] = int(out["all"].get(e["kind"], 0)) + 1
			if diary:
				print("DIARY day %d, %s %d, level %.1f: %s, %d dead | %d people, stars %s, levels %s, gold %d, gems %d, rations %d" % [s.clock.day(), "fetch" if fetch else "patrol" if patrol else "FLOOR", goal, level, went["outcome"], went["dead"].size(),
					s.heroes.size(), s.heroes.map(func(h: HeroData) -> int: return h.star_rank), s.heroes.map(func(h: HeroData) -> int: return h.level), s.citadel.gold, s.citadel.gems, roundi(s.citadel.rations)])
			if patrol:
				out["patrols"] += 1
				out["patrol_dead"] += went["dead"].size()
			else:
				var row: Dictionary = out["floors"].get(str(f), {"tries": 0, "dead": 0, "level": level, "first": went["outcome"], "day": s.clock.day()})
				row["tries"] += 1
				row["dead"] += went["dead"].size()
				row["won"] = went["outcome"] == "clear"
				out["floors"][str(f)] = row
		_morning(s, bot, out)
		s.wait_until_dawn()
		if int(s.vows.get("day", -1)) == s.clock.day():
			_more(out, "vow sworn " + str(Vows.open(s)[-1]["kind"]))
		for k: String in ["left", "grudge"]:      # what remembers: how many of each an account had
			if s.get(k).has("name") and not s.get(k).has("counted"):
				s.get(k)["counted"] = true
				out[k] = int(out.get(k, 0)) + 1
		if s.called.has("id") and (out.get_or_add("called", []) as Array).find(s.called["id"]) < 0:
			out["called"].append(s.called["id"])
		if Traits.this_morning(s) != "":
			for h: HeroData in s.heroes:
				if not h.changes.is_empty() and int(h.changes[-1]["day"]) == s.clock.day():
					out["changed"].append("%s to %s" % [h.changes[-1]["from"], h.changes[-1]["to"]])
	out["late"] = out["taken"] - out["fetched"] - int(Taken.is_one(s))
	out["reached"] = s.floors_cleared
	out["days"] = s.clock.day()
	out["buried"] = s.memorial.fallen.size()
	out["scars"] = s.heroes.map(func(h: HeroData) -> int: return h.lasting_marks.size())
	out["wear"] = s.heroes.map(func(h: HeroData) -> int: return Enough.wear(h))
	out["stopped"] = s.heroes.filter(func(h: HeroData) -> bool: return Enough.stopped(h)).size()
	out["last_times"] = s.memorial.fallen.filter(func(f: Dictionary) -> bool: return bool(f.get("last_time", false))).size()
	out["trips"] = s.heroes.map(func(h: HeroData) -> int: return h.expeditions)
	out["people"] = s.heroes.size()
	out["level"] = bot.average_level()
	out["roads"] = []                   # of those still here
	out["techniques"] = []
	for h: HeroData in s.heroes:
		for k: String in h.roads:
			out["roads"].append("%s/%s" % [k, h.roads[k]])
		out["techniques"].append_array(h.fused_skills)
	out["schools"] = []                  # name, founder, how many know it, how many were taught, the day it was over
	for id: String in s.evolve.get("schools", {}):
		var r: Dictionary = s.evolve["schools"][id]
		out["schools"].append([r["name"], r["founder"], Schools.people(s, id).size(), r["taught"], r["day"], r["over"], r["from"], r["forms"]])
	out["days"] = s.clock.day()
	out["heard"] = []                    # of those still here: what the road had done to them on arrival
	for h: HeroData in s.heroes:
		for m: Dictionary in h.memories:
			if m["kind"] == "told_of":
				out["heard"].append([m["what"], roundi(m["trust"]), roundi(m["fear"])])
	out["wishes"] = s.told.keys().filter(func(k: String) -> bool: return FairyWish.row(k).size() > 0 or k == "fairy_first")
	out["finds"] = Company.finds(s).keys()
	out["seasons"] = Seasons.done(s).map(func(d: Dictionary) -> String: return "%s %s %d/%d" % [d["id"], d["how"], d["have"], d["of"]])
	for f: String in s.echoes.get("met", {}):
		_more(out, "echo")
	for id: String in s.testroom.get("had", {}):
		out["all"]["side room"] = int(out["all"].get("side room", 0)) + int(s.testroom["had"][id])
	out["told"] = {}                     # everything the account was ever asked or shown, and how often
	for id: String in s.told:
		out["told"][id] = int((s.told[id] as Dictionary).get("times", 1)) if s.told[id] is Dictionary else 1
	out["gifts"] = Watchers.gifts(s).size()
	out["asked"] = {}
	for id: String in ["revolt_dead", "revolt_pad", "revolt_pay", "truth", "mutiny", "desertion"]:
		if s.told.has(id):
			out["asked"][id] = int(s.told[id]["times"])
	return out


func _more(out: Dictionary, what: String) -> void:
	out["all"][what] = int(out["all"].get(what, 0)) + 1


## The highest cleared floor the squad is comfortably above.
func _patrol(s: GameSession, level: float) -> int:
	var best: int = 1
	for f: int in range(2, s.floors_cleared + 1):
		if level >= _ready_for(s, f) + 1:
			best = f
	return best


func _morning(s: GameSession, bot: TestBot, out: Dictionary) -> void:
	for h: HeroData in s.heroes if unworn else [] as Array[HeroData]:
		h.expeditions = 0
	if tame:
		s.citadel.revolt = {"over": s.clock.day()}
	bot.manage()
	if cruel and s.clock.day() % 3 == 0 and s.heroes.size() > 6 and not Revolt.gave_word(s, "revolt_pad"):
		s.commit_synthesis(s.heroes[0].hero_id, s.heroes[-1].hero_id)
	if s.citadel.gold > 12000 and not House.stands(s.citadel, "hired_teachers"):
		s.turn_decree("hired_teachers")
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
	_second = not _second
	if doors and not _second:
		_side_doors(s, bot, out)


## For each door: how often they went, won, and how many stayed there.
func _side_doors(s: GameSession, bot: TestBot, out: Dictionary) -> void:
	for id: String in SideDoors.open(s):
		var squad: Array[String] = bot.squad()
		var tired: int = squad.filter(func(who: String) -> bool:
			return s.hero(who).fatigue > 60.0 or s.hero(who).stress > 55.0 or not s.hero(who).persistent_injuries.is_empty()).size()
		if squad.size() < 5 or tired > 1:
			continue
		var went: Dictionary = bot.go(SideDoors.number(s, id))
		if went.is_empty():
			continue
		var row: Array = (out["doors"] as Dictionary).get_or_add(id, [0, 0, 0])
		row[0] += 1
		row[1] += int(went["outcome"] == "clear")
		row[2] += (went["dead"] as Array).size()
		bot.manage()
