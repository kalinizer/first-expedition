class_name Peoples extends RefCounted
## Who built a world: one way of building and fighting, a neighbour it borrowed from, and something nobody else does, all out of the
## seed, so that there are more of them than there are rows in data/peoples.json. Rebuilt whenever it is asked for, never saved.


static func table() -> Dictionary:
	return Tables.table("peoples")


## {main, near, swap, foot, shaft, head, arms}: swap is what the words of a carved piece are made of here.
static func of(root: int) -> Dictionary:
	return _made(DeterministicStream.derive(root, "PEOPLE", 0), "")


## The same for somebody else's world, or a part of this one that was theirs: main is given.
static func _made(rng: DeterministicStream, main: String) -> Dictionary:
	var all: Dictionary = table()["peoples"]
	var ids: Array = rng.shuffled(all.keys())
	if main != "":
		ids.erase(main)
		ids.push_front(main)
	var a: Dictionary = all[ids[0]]
	var b: Dictionary = all[ids[1]]
	var out: Dictionary = {"main": ids[0], "near": ids[1], "swap": (a["swap"] as Dictionary).duplicate()}
	for part: String in ["foot", "shaft", "head"]:
		out[part] = (a[part] as Array).duplicate()
		(out[part] as Array).append(rng.pick(b[part]))
	out["arms"] = rng.shuffled(a["arms"]).slice(0, 2)
	var own: Dictionary = table()["own"]
	for word: String in rng.shuffled(own.keys()).slice(0, 2):
		out["swap"][word] = rng.pick(own[word])
	return out


## Who a floor belonged to. Half of them are this world's own, a quarter the neighbour's; the Tower took the rest from further off.
static func built(b: FloorBlueprint, root: int) -> void:
	var rng: DeterministicStream = DeterministicStream.derive(root, "PEOPLE", b.floor_number)
	var home: Dictionary = of(root)
	var from: float = rng.range_f(0.0, 1.0)
	var who: Dictionary = home if from < 0.5 else _made(rng, str(home["near"]) if from < 0.75 else "")
	b.place["people"] = who["main"]
	b.place["made_of"] = who["swap"]
	if rng.range_f(0.0, 1.0) >= float(table()["pillars"][b.place["kind"]]):
		return
	var head: String = rng.pick(who["head"])
	b.place["pillar"] = {
		"foot": rng.pick(who["foot"]), "shaft": rng.pick(who["shaft"]), "head": "snapped" if b.place["age"] != "new" and rng.chance(0.12) else head,
		"tall": rng.range_f(0.8, 1.45), "big": rng.range_f(0.95, 1.25), "turn": rng.range_f(-22.0, 22.0), "twins": rng.chance(0.18),
	}


static func called(pillar: Dictionary) -> String:
	return table()["called"][pillar["head"]]


## Whose way of fighting somebody grew up with: their world's own, or for some the neighbour's. In older saves each home is a world.
static func raised(root: int, one_world: bool, h: HeroData) -> String:
	return raised_as(root, one_world, h.home_dimension_id, h.hero_id)


## The same for somebody who is not there any more.
static func raised_as(root: int, one_world: bool, dimension: int, id: String) -> String:
	var who: Dictionary = of(root if one_world else DeterministicStream.derive(root, "PEOPLE", dimension).range_i(1, 1 << 30))
	return who["near" if posmod(DeterministicStream.mix(DeterministicStream.hash_text(id)), 1000) / 1000.0 < float(Tables.table("fighting")["near"]) else "main"]


## How that people does this with that weapon: {stance, blows, free}, or nothing when they do it like everybody. For the eye only.
static func school(people: String, kind: String, looks: Dictionary) -> Dictionary:
	var row: Dictionary = (Tables.table("fighting")["schools"].get(people, {}) as Dictionary).get(kind, {})
	return {} if row.get("free", false) and str(looks.get("off", "")) != "" or kind == "sword" and Strings.both_hands(looks) else row


## New accounts only: the weapons of a world are those of its people. Whoever began before keeps the ones they know.
static func arm(s: GameSession) -> void:
	s.peopled = true
	var arms: Array = s.world["people"]["arms"]
	s.world["arms"] = arms
	for d: DimensionData in s.worlds.values():
		d.arms.assign(arms)


## What they have put up in the yard so far: {piece, by: the place it belongs to, or "" for a lamp}. It grows with the floors behind them.
static func at_home(s: GameSession) -> Array:
	var out: Array = []
	var p: String = "ho_%s_" % of(s.root)["main"]
	for row: Array in table()["at_home"]:
		if s.floors_cleared >= int(row[0]):
			out.append({"piece": p + str(row[1]), "by": row[2]})
	return out


## What somebody new of that people comes in, or "" for what everybody wears: likely, never certain. Who comes in mail or plate has dressed for work.
static func wears(people: String, h: HeroData) -> String:
	var row: Array = (table()["peoples"][people] as Dictionary).get("wears", [])
	if row.is_empty() or str(h.visual.get("body", "")) in ["body_mail", "body_plate"]:
		return ""
	return str(row[0]) if posmod(DeterministicStream.mix(DeterministicStream.hash_text("wears:" + h.hero_id)), 1000) / 1000.0 < float(row[1]) else ""


## What they have on their head, on their shoulders and at their belt from home: {headgear, plates, token}, each only for some of them. Only pictures read it.
static func adorns(people: String, h: HeroData) -> Dictionary:
	var out: Dictionary = {}
	var has: Dictionary = (table()["peoples"][people] as Dictionary).get("adorns", {})
	for what: String in has:
		var luck: float = posmod(DeterministicStream.mix(DeterministicStream.hash_text(what + ":" + h.hero_id)), 1000) / 1000.0
		var share: float = float(table()["adorned"][what])
		if luck < share:
			out[what] = has[what][mini(int(luck / share * has[what].size()), has[what].size() - 1)]
	return out
