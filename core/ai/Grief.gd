class_name Grief extends RefCounted
## Who a death belongs to. A friend, an old enemy, someone from the same world, whoever stood beside them
## and everybody else each take it their own way. Only what is said is chosen here by hash, never by a stream,
## so a funeral can not move any other dice.

const ORDER: Array[String] = ["kin", "teacher", "pupil", "friend", "rival", "compatriot", "squad", "settlement"]


static func rules() -> Dictionary:
	return Tables.table("farewell")


static func _choose(from: Array, key: String) -> String:
	return from[posmod(DeterministicStream.hash_text(key), from.size())]


## What the dead person was to this one.
static func kind_of(s: GameSession, o: HeroData, dead: HeroData) -> String:
	if Before.kin(s, o.hero_id, dead.hero_id):
		return "kin"                              # also when they had not spoken for years
	if str(o.lessons.get("id", "")) == dead.hero_id:
		return "teacher"
	if str(dead.lessons.get("id", "")) == o.hero_id:
		return "pupil"
	var tie: Dictionary = s.bonds.between(o.hero_id, dead.hero_id)
	if not tie.is_empty():
		return "friend" if tie["type"] == "bonded" else "rival"
	if o.home_dimension_id == dead.home_dimension_id:
		return "compatriot"
	return "squad" if s.raid_squad.has(o.hero_id) else "settlement"


## Puts the grief on everybody left and returns who took it how, closest first: {id, name, kind, line, visual, star}.
## Those who saw it in the Tower took the shock there, in CombatSimulator.
static func spread(s: GameSession, dead: HeroData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for o: HeroData in s.heroes:
		if o == dead or s.fell_too(o.hero_id):
			continue
		var kind: String = kind_of(s, o, dead)
		var row: Dictionary = rules()["grief"][kind]
		if not s.raid_squad.has(o.hero_id):
			o.add_stress(float(row["stress"]) * s.memorial.grief_factor())
		o.add_loyalty(float(row["loyalty"]))
		o.add_composure(float(row["composure"]))
		mourn(s, o, dead, kind)
		out.append({"id": o.hero_id, "name": o.given_name(), "kind": kind, "visual": o.visual.duplicate(), "star": o.star_rank,
			"line": _choose(row["lines"], o.hero_id + dead.hero_id).format({"who": o.given_name(), "dead": dead.given_name(), "world": s.world_of(dead).world_name})})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return ORDER.find(a["kind"]) < ORDER.find(b["kind"]) if a["kind"] != b["kind"] else a["id"] < b["id"])
	return out


## Starts somebody mourning, and remembers for whom: the closest loss they are still carrying.
## as is "gone" for somebody alive and sent away, "" for the dead.
static func mourn(s: GameSession, o: HeroData, other: HeroData, kind: String, as_kind: String = "") -> void:
	if s.bonds.bonded_partners(o.hero_id).has(other.hero_id):
		o.add_feat("friends_lost")
		o.last_lost = other.given_name()
	var row: Dictionary = rules()["grief"][kind]
	var t: Dictionary = rules()["tower"]
	var weight: float = float(row["weight"])
	var together: float = float(s.bonds.closeness.get(SocialBondManager._key(o.hero_id, other.hero_id), 0.0))
	weight = minf(1.0, weight + minf(1.0, together / float(t["together_full"])) * float(t["together_most"]))
	if int(s.mourning.get(o.hero_id, 0)) <= 0 or weight >= float((s.grief_for.get(o.hero_id, {}) as Dictionary).get("weight", 0.0)):
		s.grief_for[o.hero_id] = {"id": other.hero_id, "name": other.given_name(), "kind": as_kind if as_kind != "" else kind, "weight": weight}
	s.mourning[o.hero_id] = maxi(int(s.mourning.get(o.hero_id, 0)), roundi(int(row["hours"]) * (1.0 + Neighbours.gives(s.citadel, "grief"))))


static func last_words(h: HeroData) -> String:
	var lines: Array = []
	for t: String in h.personality_traits:
		lines.append_array((rules()["last_words"] as Dictionary).get(t, []))
	if (rules()["last_words_past"] as Dictionary).has(h.trauma):
		lines.append(rules()["last_words_past"][h.trauma])
	return _choose(lines, h.hero_id + "last") if not lines.is_empty() else ""


## One or two plain sentences about how it happened, from what the fight wrote down.
static func how(h: HeroData, killer: String, sim: CombatSimulator) -> String:
	var t: Dictionary = rules()["how"]
	if killer == "the closing portal":
		return str(t["portal"]).format({"dead": h.given_name()})
	var at: float = sim.time
	var extra: String = ""
	var fell_before: int = 0
	for e: Dictionary in sim.timeline:
		if e["kind"] == "death":
			if e["hero"] == h.hero_id:
				at = float(e["at"])
				break
			fell_before += 1
		elif e.get("hero", "") == h.hero_id and e["kind"] in ["panic", "refusal"]:
			extra = t[e["kind"]]
	if fell_before == sim.units.filter(func(u: CombatUnit) -> bool: return u.hero != null).size() - 1 and fell_before > 0:
		extra = t["alone"]
	elif extra == "" and fell_before == 0 and sim.outcome == "clear":
		extra = t["first"]
	var minutes: int = int(at / 60.0)
	var when: String = "%d seconds in" % maxi(1, roundi(at)) if minutes == 0 else "one minute in" if minutes == 1 else "%d minutes in" % minutes
	var by: String = killer
	var form: String = "plain"
	if killer.begins_with("the "):
		form = "ground"
	else:
		for u: CombatUnit in sim.units:
			if u.boss and u.label == killer:
				by = "The " + killer
				form = "boss"
		if form == "plain":
			by = Tables.a_or_an(killer)
			by = by.left(1).to_upper() + by.substr(1)
	return ("%s %s" % [t[form], extra]).strip_edges().format({"killer": by, "Killer": killer.left(1).to_upper() + killer.substr(1), "dead": h.given_name(), "when": when})


static func funeral_row(kind: String) -> Dictionary:
	return (rules()["funeral"] as Dictionary).get(kind, {})


static func hold(s: GameSession, kind: String) -> void:
	var row: Dictionary = funeral_row(kind)
	s.citadel.rations -= float(row["rations"])
	for h: HeroData in s.heroes:
		h.add_stress(float(row["stress"]))
		h.add_sanity(float(row.get("sanity", 0.0)))
		h.add_loyalty(float(row["loyalty"]))
		if s.mourning.has(h.hero_id):
			s.mourning[h.hero_id] = roundi(int(s.mourning[h.hero_id]) * float(row["hours"]))
