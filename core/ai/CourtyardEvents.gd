class_name CourtyardEvents extends RefCounted
## What dawn finds. At most one a day, and never on top of another choice. Night events are told in the
## morning, because the Master sleeps too and nothing should happen that waiting could not stop.

const FIRST_DAY: int = 3
const CHANCE: float = 0.38
## Days before the same thing can happen again at all, and to the same person.
const REST: Dictionary = {"mutiny": 3, "desertion": 2, "brawl": 2, "bullying": 5, "night_duel": 3, "engraving_stirs": 4, "breakthrough": 5,
	"fairy_alert": 4, "rival_letter": 9, "nightmare": 6, "bench": 8, "homesick": 9}
const REST_PERSON: int = 7
const URGENT: Array[String] = ["mutiny", "desertion", "brawl"]


## {} or {id, subject, friend, values}. Reads the session, changes nothing.
static func roll(s: GameSession, day: int) -> Dictionary:
	if day < FIRST_DAY or s.heroes.size() < 2:
		return {}
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "EVENT", day)
	var fits: Array[Dictionary] = []
	for id: String in ["mutiny", "desertion", "brawl", "bullying", "night_duel", "engraving_stirs", "breakthrough", "fairy_alert",
			"rival_letter", "nightmare", "bench", "homesick"]:
		if s.days_since(id) < int(REST[id]):
			continue
		var e: Dictionary = _find(id, s, rng)
		if not e.is_empty() and (URGENT.has(id) or e["subject"] == "" or s.days_since(id + " " + str(e["subject"])) >= REST_PERSON):
			e["id"] = id
			fits.append(e)
	if fits.is_empty():
		return {}
	# Trouble does not wait its turn
	var urgent: bool = URGENT.has(fits[0]["id"])
	if not rng.chance(0.75 if urgent else CHANCE):
		return {}
	return fits[0] if urgent else rng.pick(fits)


static func _event(subject: HeroData, friend: HeroData = null, more: Dictionary = {}) -> Dictionary:
	var v: Dictionary = {"fairy": Tables.word("fairy")}
	if subject != null:
		v["subject"] = subject.given_name()
	if friend != null:
		v["friend"] = friend.given_name()
	v.merge(more)
	return {"subject": subject.hero_id if subject != null else "", "friend": friend.hero_id if friend != null else "", "values": v}


static func _find(id: String, s: GameSession, rng: DeterministicStream) -> Dictionary:
	var people: Array = rng.shuffled(s.heroes)
	match id:
		"mutiny":
			var angry: Array = people.filter(func(h: HeroData) -> bool: return h.loyalty < 28.0)
			if angry.size() >= 3:
				angry.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.loyalty < b.loyalty)
				return _event(angry[0], angry[1], {"count": angry.size(), "price": 100 * angry.size()})
		"desertion":
			for h: HeroData in people:
				if h.loyalty < 20.0 or (h.loyalty < 30.0 and h.trauma == "Deserter"):
					return _event(h)
		"brawl":
			if s.overcrowded():
				return _event(people[0], people[1])
		"bullying":
			for a: HeroData in people:
				if a.star_rank < 3 and not (a.has_trait("Proud") or a.has_trait("Reckless")):
					continue
				for b: HeroData in people:
					if b != a and b.star_rank == 1 and b.level < a.level and s.bonds.between(a.hero_id, b.hero_id).is_empty():
						return _event(a, b)
		"night_duel":
			for a: HeroData in people:
				for foe: String in s.bonds.feuds_of(a.hero_id):
					if s.hero(foe) != null:
						return _event(a, s.hero(foe))
		"engraving_stirs":
			for h: HeroData in people:
				if h.dormant_engraving != "" and not h.engraving_awake and s.days_since("engraving_stirs " + h.hero_id) >= REST_PERSON:
					var tries: int = int(h.feats.get("mark_visits", 0))
					return _event(h, null, {"odds": ["It may wake for good.", "It is closer than last time.", "It is very close."][mini(tries, 2)]})
		"breakthrough":
			for h: HeroData in people:
				if h.station == "yard" and h.stress > 24.0 and h.persistent_injuries.is_empty():
					return _event(h, null, {"skill": SkillFusionGraph.skill_name(h.main_skill())})
		"fairy_alert":
			if s.citadel.rations < s.heroes.size() * 3.0:
				return _event(null, null, {"line": s.home["fairy_lines"]["low_food"]})
		"rival_letter":
			if s.citadel.rations >= s.heroes.size() * 3.0 + 8.0:
				var others: Array = s.rankings().filter(func(row: Dictionary) -> bool: return not row["you"])
				var from: Dictionary = rng.pick(others)
				return _event(null, null, {"rival": from["name"], "rank": from["rank"]})
		"nightmare":
			for h: HeroData in people:
				if h.sanity < 70.0 or h.stress > 55.0:
					return _event(h)
		"bench":
			for h: HeroData in people:
				for other: String in s.bonds.bonded_partners(h.hero_id):
					if s.hero(other) != null and h.loyalty > 45.0 and s.hero(other).loyalty > 45.0:
						return _event(h, s.hero(other))
		"homesick":
			for h: HeroData in people:
				if h.origin_memory >= 0.3:
					return _event(h, null, {"world": s.world_of(h).world_name})
	return {}
