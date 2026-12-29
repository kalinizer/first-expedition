class_name Roads extends RefCounted
## Two ways to use each weapon: data/roads.json. Somebody grows into one of them by how they fight and who they are. The Master
## may point earlier. The first technique of a road settles it: from then on the other one is closed.


static func table() -> Dictionary:
	return Tables.table("roads")


static func both(kind: String) -> Array:
	return (table()["roads"] as Dictionary).get(kind, [])


static func row(kind: String, id: String) -> Dictionary:
	for r: Dictionary in both(kind):
		if r["id"] == id:
			return r
	return {}


## The road they are on with what they carry, {} when they are on none.
static func taken(h: HeroData) -> Dictionary:
	return row(h.weapon["kind"], str(h.roads.get(h.weapon["kind"], "")))


static func effect(h: HeroData, key: String) -> float:
	return float((taken(h).get("effects", {}) as Dictionary).get(key, 0.0))


## Which of the two they would take: their character first, then what they have done with it, their build, and a bent of their own.
## Deeds are kept small: some of them can only be done by somebody already on the road.
static func leaning(h: HeroData) -> String:
	var best: String = ""
	var most: float = -1.0
	var most_stat: float = 1.0
	for r: Dictionary in both(h.weapon["kind"]):
		most_stat = maxf(most_stat, float(h.get(r["stat"])))
	for r: Dictionary in both(h.weapon["kind"]):
		var f: Dictionary = SkillFusionGraph.fusion_row(r["first"])
		var pull: float = 0.8 * minf(1.0, float(h.feats.get(f["feat"], 0)) / float(f["feat_count"])) + float(h.get(r["stat"])) / most_stat
		pull += float(posmod(hash(h.hero_name + str(r["id"])), 100)) / 125.0
		for t: String in r["traits"]:
			pull += 1.6 if h.has_trait(t) else 0.0
		if pull > most:
			most = pull
			best = r["id"]
	return best


## Whether a road is already settled by a technique of it.
static func settled(h: HeroData) -> bool:
	var r: Dictionary = taken(h)
	return not r.is_empty() and h.fused_skills.has(r["first"])


## Why the Master cannot send them down this one, "" when nothing is in the way.
static func problem(h: HeroData, id: String) -> String:
	var kind: String = h.weapon["kind"]
	if row(kind, id).is_empty():
		return "That is not a way to use what they carry"
	if h.skill_level(h.main_skill()) < int(table()["choose_at"]):
		return "They still have to learn which end to hold"
	if str(h.roads.get(kind, "")) == id:
		return "They are on it already"
	if settled(h):
		return "They have gone too far down the other one"
	return ""


## Old enough in the skill and still on neither: they decide for themselves. Told at dawn, see GameSession._dawn.
static func settle(h: HeroData) -> void:
	var kind: String = h.weapon["kind"]
	if h.roads.has(kind) or both(kind).is_empty() or h.skill_level(h.main_skill()) < int(table()["settle_at"]):
		return
	for r: Dictionary in both(kind):               # somebody from before there were roads, who already has a technique of one
		if h.fused_skills.has(r["first"]):
			h.roads[kind] = r["id"]
			return
	h.roads[kind] = leaning(h)
	h.feats["road_news"] = 1


## path is "weapon/road", as skills.json has it.
static func open_to(h: HeroData, path: String) -> bool:
	return str(h.roads.get(path.get_slice("/", 0), path.get_slice("/", 1))) == path.get_slice("/", 1)


static func claim(h: HeroData, path: String) -> void:
	h.roads[path.get_slice("/", 0)] = path.get_slice("/", 1)
