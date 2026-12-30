class_name HomeDimension extends RefCounted
## Which dimension an account's settlement floats in: its layout and look, and one rule. The id is kept in
## CitadelState.dimension. "" is the first settlement, which every save from before this keeps and which has no rule.
## "own:<version>:<seed>" is a place made for that one account by HomeMaker, which is what every new account gets. The two rows of
## dimensions.json were the only places there were for a day, and belong to the accounts that were given them.
## Everything that varies inside a dimension comes from the seed and is never saved.


const OWN: String = "own:"


static func row(id: String) -> Dictionary:
	if id.begins_with(OWN):
		return HomeMaker.row(id.get_slice(":", 2).to_int(), version(id))
	return Tables.table("dimensions").get(id, {}) if not id.begins_with("_") else {}


## Which way of making a settlement made this one. 0 for the first settlement and the two there were for a day.
static func version(id: String) -> int:
	return id.get_slice(":", 1).to_int() if id.begins_with(OWN) else 0


## Does it have a plan of its own: turned buildings, open plots, and wards that have to be won back?
static func planned(id: String) -> bool:
	return version(id) >= 2


## What the top of the screen and the Atlas call the place.
static func place(s: GameSession) -> String:
	if s.base_name != "":
		return s.base_name
	var name_of: String = str(row(s.citadel.dimension).get("name", ""))
	return Tables.word("settlement") if name_of == "" else name_of.trim_prefix("The ")


static func ids() -> Array:
	return Tables.table("dimensions").keys().filter(func(k: String) -> bool: return not k.begins_with("_"))


static func roll(root: int) -> String:
	return "%s%d:%d" % [OWN, HomeMaker.VERSION, root]


## For a new account, once. Loading never calls this.
static func begin(s: GameSession) -> void:
	s.citadel.dimension = roll(s.root)
	Wards.begin(s.citadel)
	s.tower_air = s.one_world
	s.maps = true
	s.lived = s.one_world
	s.say("%s. %s" % [row(s.citadel.dimension)["name"], row(s.citadel.dimension)["begin"]])
	s.say(str(row(s.citadel.dimension).get("gives_text", "")))


## What the ground does to one kind of work: "food", "build", "dig", "heal", "rest", "learn" or "mend". 1.0 nearly always.
static func times(s: GameSession, work: String) -> float:
	return float((row(s.citadel.dimension).get("gives", {}) as Dictionary).get(work, 1.0)) if s.citadel.dimension.begins_with(OWN) else 1.0


## The small differences inside one dimension: {nudge: per ward, sky, lamp, landmark, scatter}
static func variant(root: int, id: String) -> Dictionary:
	if id.begins_with(OWN):                  # nothing in it is a variation of something else
		return {"nudge": [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], "sky": 0, "lamp": 0, "landmark": 0, "scatter": DeterministicStream.derive(root, "DIMENSION", 5).next_u64()}
	var rng: DeterministicStream = DeterministicStream.derive(root, "DIMENSION", 1)
	var nudge: Array[Vector2] = []
	for i: int in 3:
		nudge.append(Vector2(rng.range_f(-1.2, 1.2), rng.range_f(-1.2, 1.2)))
	return {"nudge": nudge, "sky": rng.range_i(0, (row(id)["skies"] as Array).size() - 1),
		"lamp": rng.range_i(0, (row(id)["lamps"] as Array).size() - 1), "landmark": rng.range_i(0, 1), "scatter": rng.next_u64()}


## In an account with a world of its own, how its light differs from the ground's: (turn of the hue, strength)
static func air(root: int) -> Vector2:
	var rng: DeterministicStream = DeterministicStream.derive(root, "ONE_WORLD", 4)
	return Vector2(rng.range_f(-0.13, 0.13), rng.range_f(0.75, 1.3))


## The rule of the place, after an hour has passed.
static func hour(s: GameSession) -> void:
	match str(row(s.citadel.dimension).get("rule", s.citadel.dimension)):
		"stillwater", "vigil":
			if s.clock.hour_of_day() == int(Tables.table("bonds")["company"]["supper_hour"]):
				_vigil(s)
		"cinder", "morning":
			if s.clock.hour_of_day() == DilationClock.DAWN_HOUR:
				_morning(s)


## Those still grieving for the same person sit together, and that is time spent.
static func _vigil(s: GameSession) -> void:
	var by_lost: Dictionary = {}
	for h: HeroData in s.heroes:
		if int(s.mourning.get(h.hero_id, 0)) > 0 and s.grief_for.has(h.hero_id) and not (s.raid != null and s.raid_squad.has(h.hero_id)):
			by_lost.get_or_add(s.grief_for[h.hero_id]["id"], []).append(h)
	var r: Dictionary = row("stillwater")
	for lost: String in by_lost:
		var people: Array = by_lost[lost]
		var told: bool = false
		for i: int in people.size():
			for j: int in range(i + 1, people.size()):
				var a: HeroData = people[i]
				var b: HeroData = people[j]
				if s.bonds.feuding(a.hero_id, b.hero_id):
					continue
				if not told:
					told = true
					s.say(str(r["vigil"]).format({"a": a.given_name(), "b": b.given_name(), "who": s.grief_for[a.hero_id]["name"]}), "bond")
				s.bonds.spend_time(a, b, float(r["vigil_hours"]) / (people.size() - 1))


## By the first dawn after somebody arrives, their taste and their trait are known.
static func _morning(s: GameSession) -> void:
	for h: HeroData in s.heroes:
		if h.arrived_day < s.clock.day() and not (h.taste_known and h.trait_known) and not (s.raid != null and s.raid_squad.has(h.hero_id)):
			h.taste_known = true
			h.trait_known = true
			s.say(str(row("cinder")["morning"]).format({"name": h.given_name()}))
