class_name SocialBondManager extends RefCounted
## Who matters to whom. A tie is {a, b, type, title, settled}; type is "bonded",
## "sworn_enemies" or "rivals". Rivals are not enemies: they make each other better, and three formal bouts make
## friends of them. "bouts" counts those.

const WORK_HOURS: float = 40.0         # side by side, before two people are friends
const EACH_FRIEND: float = 20.0        # and as much longer for every friend one of them already has
var ties: Array[Dictionary] = []
var announce: Callable = Callable()  # GameSession.say, so that ties reach the log
var sore: Dictionary = {}           # the same -> what one holds against the other, in hours: see resent
var closeness: Dictionary = {}      # "idA|idB" -> hours spent on the same thing
var pace: float = 1.0                # what an hour counts for. Set by Seasons.tune() and never saved


static func _key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


func between(a: String, b: String) -> Dictionary:
	for t: Dictionary in ties:
		if (t["a"] == a and t["b"] == b) or (t["a"] == b and t["b"] == a):
			return t
	return {}


func bonded_partners(id: String) -> Array[String]:
	var out: Array[String] = []
	for t: Dictionary in ties:
		if t["type"] == "bonded" and (t["a"] == id or t["b"] == id):
			out.append(t["b"] if t["a"] == id else t["a"])
	return out


func feuding(a: String, b: String) -> bool:
	var t: Dictionary = between(a, b)
	return not t.is_empty() and t["type"] == "sworn_enemies" and not t["settled"]


func feuds_of(id: String) -> Array[String]:
	var out: Array[String] = []
	for t: Dictionary in ties:
		if t["type"] == "sworn_enemies" and not t["settled"] and (t["a"] == id or t["b"] == id):
			out.append(t["b"] if t["a"] == id else t["a"])
	return out


func bind(a: HeroData, b: HeroData, type: String, title: String, text: String) -> void:
	if not between(a.hero_id, b.hero_id).is_empty():
		return
	ties.append({"a": a.hero_id, "b": b.hero_id, "type": type, "title": title, "text": text, "settled": false})
	if announce.is_valid():
		announce.call(text, "feud" if type == "sworn_enemies" else "bond")


## Called once for each arrival, after they are on the roster.
func on_arrival(h: HeroData, roster: Array[HeroData], worlds: Dictionary) -> void:
	for row: Dictionary in Tables.table("bonds")["authored"]:
		if h.summon_index != int(row["second"]):
			continue
		for other: HeroData in roster:
			if other.summon_index == int(row["first"]):
				var world: DimensionData = worlds[h.home_dimension_id]
				bind(other, h, row["type"], row["title"], (row["text"] as String).format(
					{"a": other.given_name(), "b": h.given_name(), "world": world.world_name}))
	for other: HeroData in roster:
		if other == h or other.home_dimension_id != h.home_dimension_id:
			continue
		var pair: Array = [other.faction_polarity, h.faction_polarity]
		var w: String = (worlds[h.home_dimension_id] as DimensionData).world_name
		if pair.has("Loyalist") and pair.has("Rebel"):
			bind(other, h, "sworn_enemies", "Old Colours",
				"%s and %s both come from %s, from opposite sides of it." % [other.given_name(), h.given_name(), w])
		else:
			bind(other, h, "bonded", "Compatriots",
				"%s heard %s's accent and went very quiet. Then they both talked until dark about %s." % [other.given_name(), h.given_name(), w])


## The row of bonds.json for two pasts that fit together, with "swap" when b has the first of them. {} when they do not.
static func complement(a: HeroData, b: HeroData) -> Dictionary:
	for row: Dictionary in Tables.table("bonds")["complements"]:
		if row["traumas"] == [a.trauma, b.trauma]:
			return row.merged({"swap": false})
		if row["traumas"] == [b.trauma, a.trauma]:
			return row.merged({"swap": true})
	return {}


func rival_of(id: String) -> String:
	for t: Dictionary in ties:
		if t["type"] == "rivals" and (t["a"] == id or t["b"] == id):
			return t["b"] if t["a"] == id else t["a"]
	return ""


## Same weapon, same rank, much the same level, and no history yet. One rival each.
func may_be_rivals(a: HeroData, b: HeroData) -> bool:
	return a != b and a.main_skill() == b.main_skill() and a.star_rank == b.star_rank and absi(a.level - b.level) <= 3 \
		and between(a.hero_id, b.hero_id).is_empty() and rival_of(a.hero_id) == "" and rival_of(b.hero_id) == ""


## Counts a formal bout. Returns true when it was the one that made friends of them.
func bout(a: HeroData, b: HeroData) -> bool:
	var t: Dictionary = between(a.hero_id, b.hero_id)
	if t.is_empty() or t["type"] != "rivals":
		return false
	t["bouts"] = int(t.get("bouts", 0)) + 1
	if int(t["bouts"]) < 3:
		return false
	t["type"] = "bonded"
	t["title"] = "Old Rivals"
	t["text"] = "%s and %s have stopped counting who won." % [a.given_name(), b.given_name()]
	if announce.is_valid():
		announce.call(t["text"], "bond")
	return true


## Hours before these two are friends. Two pasts that fit need half as many.
func _hours_for(a: HeroData, b: HeroData, fits: bool) -> float:
	var hours: float = (WORK_HOURS * 0.5 if fits else WORK_HOURS) + EACH_FRIEND * (bonded_partners(a.hero_id).size() + bonded_partners(b.hero_id).size())
	return hours * (2.0 if Nature.apart(a) or Nature.apart(b) else 1.0) * Traits.friend_hours(a, b)


func spend_time(a: HeroData, b: HeroData, hours: float) -> void:
	if feuding(a.hero_id, b.hero_id):
		return
	var k: String = _key(a.hero_id, b.hero_id)
	closeness[k] = float(closeness.get(k, 0.0)) + hours * pace
	if sore.has(k):
		sore[k] = float(sore[k]) - hours * 0.1
		if float(sore[k]) <= 0.0:
			sore.erase(k)
	var fits: Dictionary = complement(a, b)
	if float(closeness[k]) >= _hours_for(a, b, not fits.is_empty()) and between(a.hero_id, b.hero_id).is_empty() and bonded_partners(a.hero_id).size() < 2 \
			and bonded_partners(b.hero_id).size() < 2:
		if not fits.is_empty():
			var first: HeroData = b if fits["swap"] else a
			var second: HeroData = a if fits["swap"] else b
			bind(first, second, "bonded", fits["title"], str(fits["text"]).format({"a": first.given_name(), "b": second.given_name()}))
			return
		bind(a, b, "bonded", "Shared Work", "%s and %s have started finishing each other's work." % [a.given_name(), b.given_name()])


static func rules() -> Dictionary:
	return Tables.table("bonds")["feud"]


## Hours two enemies have been made to work side by side. It only ever makes things worse.
func grate(a: String, b: String, hours: float) -> void:
	var t: Dictionary = between(a, b)
	if not t.is_empty() and feuding(a, b):
		t["grated"] = float(t.get("grated", 0.0)) + hours
		t["mended"] = 0


## Somebody thinks less of somebody. A friendship that is there stays there; one that was growing takes longer. Two enemies grate.
func cool(a: String, b: String, hours: float) -> void:
	grate(a, b, hours)
	var k: String = _key(a, b)
	if closeness.has(k):
		closeness[k] = maxf(0.0, float(closeness[k]) - hours * pace)


## What a holds against b for something b did. Time together wears it off; enough of it, and they are enemies over it, if neither has one already.
func resent(a: HeroData, b: HeroData, hours: float) -> void:
	cool(a.hero_id, b.hero_id, hours)
	var r: Dictionary = rules()
	var k: String = _key(a.hero_id, b.hero_id)
	sore[k] = float(sore.get(k, 0.0)) + hours
	if float(sore[k]) < float(r["sore"]) or not between(a.hero_id, b.hero_id).is_empty() or not feuds_of(a.hero_id).is_empty() or not feuds_of(b.hero_id).is_empty() \
			or ties.filter(func(t: Dictionary) -> bool: return t["type"] == "sworn_enemies" and not t["settled"]).size() >= int(r["sore_most"]):
		return
	sore.erase(k)
	var ways: Array = r["sore_says"]
	bind(a, b, "sworn_enemies", "Bad Blood", str(ways[ties.size() % ways.size()]).format({"a": a.given_name(), "b": b.given_name()}))


## How much more on edge than the plain quarrel, from all those hours.
func grating(a: String, b: String) -> float:
	var r: Dictionary = rules()
	return minf(float(r["grate_most"]), float(between(a, b).get("grated", 0.0)) / float(r["grate_step"]))


## Two enemies held together through a hard one. Returns true when that was enough to end it.
func held_together(a: HeroData, b: HeroData) -> bool:
	var t: Dictionary = between(a.hero_id, b.hero_id)
	if not feuding(a.hero_id, b.hero_id):
		return false
	t["mended"] = int(t.get("mended", 0)) + 1
	if int(t["mended"]) < int(rules()["mend_fights"]):
		if announce.is_valid():
			announce.call("%s and %s came down the stairs not speaking, but side by side." % [a.given_name(), b.given_name()], "feud")
		return false
	t["settled"] = true
	t["title"] = "Made Peace"
	t["text"] = "%s and %s stood their ground together once too often to stay enemies." % [a.given_name(), b.given_name()]
	if announce.is_valid():
		announce.call(t["text"], "bond")
	return true


func settle(a: String, b: String) -> void:
	var t: Dictionary = between(a, b)
	if not t.is_empty():
		t["settled"] = true


func forget(id: String) -> void:
	ties.assign(ties.filter(func(t: Dictionary) -> bool: return t["a"] != id and t["b"] != id))


func to_dict() -> Dictionary:
	return {"ties": ties.duplicate(true), "closeness": closeness.duplicate(), "sore": sore.duplicate()}


func from_dict(d: Dictionary) -> void:
	ties.assign((d["ties"] as Array).duplicate(true))
	closeness = (d["closeness"] as Dictionary).duplicate()
	sore = (d.get("sore", {}) as Dictionary).duplicate()
