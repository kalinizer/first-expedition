class_name CourtyardEvents extends RefCounted
## What dawn finds. At most one a day, and never on top of another choice. Night events are told in the
## morning, because the Master sleeps too and nothing should happen that waiting could not stop.

const FIRST_DAY: int = 3
const ANGRY: float = 28.0              # loyalty below which somebody sits down with the others
const CHANCE: float = 0.19             # low, because what was decided earlier comes back on top of it
const COMES_BACK: float = 0.6          # for something decided earlier, each morning once it is due
## Not to be drowned out by all the rest: somebody who came for one of your dead, a sleeping engraving, and somebody close to breaking.
const OFTEN: Dictionary = {"asks_after": 0.6, "engraving_stirs": 0.14, "nightmare": 0.14, "master_first": 0.3, "met_again": 0.5, "their_champion": 0.5}
const STORY: float = 0.06              # a day, that somebody's own story begins: the past_ rows, three mornings over some weeks
const TIRED: float = 0.5               # that somebody who has had enough says so this morning
const STATE_CHANCE: float = 0.5         # that a morning is about the state of the base, when there is something to say about it
const FRESH: int = 3                  # days after a death in which nothing light is brought up
## Days before the same thing can happen again at all, by event. The numbers are in data/events.json.
static var REST: Dictionary = _rests()
const REST_PERSON: int = 7
const URGENT: Array[String] = ["mutiny", "desertion", "brawl"]
## Told before any ordinary event, because the Master can still do something about it.
const WARNING: String = "fairy_alert"


static func _rests() -> Dictionary:
	var out: Dictionary = {}
	for e: Dictionary in Tables.table("events")["events"]:
		if e["when"] == "dawn":
			out[e["id"]] = int(e.get("rest", 0))
	return out


static func fresh_loss(s: GameSession) -> bool:
	return s.memorial.fallen.any(func(f: Dictionary) -> bool: return s.clock.day() - int(f["day"]) <= FRESH)


## {} or {id, subject, friend, values, and chain when it answers an earlier morning}. Reads the session, changes nothing.
static func roll(s: GameSession, day: int) -> Dictionary:
	if day < FIRST_DAY or s.heroes.size() < 2:
		return {}
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "EVENT", day)
	var fits: Array[Dictionary] = []
	var loss: bool = fresh_loss(s)
	for row: Dictionary in Tables.table("events")["events"]:
		var id: String = row["id"]
		if row["when"] != "dawn" or row.has("step") or s.days_since(id) < int(REST[id]) or (loss and row.has("light")) or not Chains.can_begin(s, row):
			continue
		# Dice of its own for each, so that writing a new event does not change what happens on every other morning
		var e: Dictionary = _find(id, s, DeterministicStream.derive(s.root, "EVENT", DeterministicStream.hash_text("%s %d" % [id, day])))
		if not e.is_empty() and (URGENT.has(id) or e["subject"] == "" or s.days_since(id + " " + str(e["subject"])) >= REST_PERSON):
			e["id"] = id
			fits.append(e)
	if fits.is_empty():
		return Chains.due(s, day) if rng.chance(COMES_BACK) else {}
	# Trouble does not wait its turn
	var urgent: bool = URGENT.has(fits[0]["id"])
	if not urgent:
		for e: Dictionary in fits:
			if e["id"] == WARNING:
				return e
		for e: Dictionary in fits:
			# Two enemies squared up since yesterday: that one does not wait for chance
			if e["id"] == "night_duel" and [e["subject"], e["friend"]].any(func(id: String) -> bool: return int(s.hero(id).feats.get("squared_day", 0)) >= day - 1):
				return e
	# Somebody worn out is heard also where people die every day: there most of all
	var tired: Array = fits.filter(func(e: Dictionary) -> bool: return e["id"] == "enough" or e["id"] == "cannot_stop")
	if not urgent and not tired.is_empty() and rng.chance(TIRED):
		return tired[0]
	# Something that happened to them comes before anything that merely happens
	if not urgent:
		var hard: Array = fits.filter(func(e: Dictionary) -> bool: return Dilemma.IDS.has(e["id"]))
		if not hard.is_empty() and rng.chance(0.8):
			return rng.pick(hard)
		var back: Dictionary = Chains.due(s, day)
		if not back.is_empty() and rng.chance(COMES_BACK):
			return back
		var found: Array = fits.filter(func(e: Dictionary) -> bool: return str(e["id"]) == "find_" + str(Finds.open(s).get("id", "")))
		if not found.is_empty() and rng.chance(float(Finds.table()["soon"])):
			return found[0]
		var stories: Array = fits.filter(func(e: Dictionary) -> bool: return str(e["id"]).begins_with("past_"))
		if not stories.is_empty() and rng.chance(STORY):
			return rng.pick(stories)
		for e: Dictionary in fits:
			if OFTEN.has(e["id"]) and rng.chance(float(OFTEN[e["id"]])):
				return e
	if not rng.chance(0.75 if urgent else CHANCE):
		return {}
	if urgent:
		return fits[0]
	# What is wrong in the base, or right with it, is told more often than what merely comes along
	var plain: Array[Dictionary] = fits.filter(func(e: Dictionary) -> bool: return not Chains.row(e["id"]).has("cast"))
	if not plain.is_empty() and rng.chance(STATE_CHANCE):
		fits = plain
	# What has been told least comes first, so that a long account hears everything once before it hears anything twice
	var least: int = fits.reduce(func(n: int, e: Dictionary) -> int: return mini(n, _times(s, e["id"])), 9999)
	return rng.pick(fits.filter(func(e: Dictionary) -> bool: return _times(s, e["id"]) == least))


static func _times(s: GameSession, id: String) -> int:
	return int((s.told.get(id, {}) as Dictionary).get("times", 0))


static func _event(subject: HeroData, friend: HeroData = null, more: Dictionary = {}) -> Dictionary:
	var v: Dictionary = {"fairy": Tables.word("fairy")}
	if subject != null:
		v["subject"] = subject.given_name()
	if friend != null:
		v["friend"] = friend.given_name()
	v.merge(more)
	return {"subject": subject.hero_id if subject != null else "", "friend": friend.hero_id if friend != null else "", "values": v}


static func _find(id: String, s: GameSession, rng: DeterministicStream) -> Dictionary:
	if House.quiets(s.citadel, id) or Revolt.quiets(s, id):
		return {}
	var people: Array = rng.shuffled(s.heroes)
	if Dilemma.IDS.has(id):
		return Dilemma.find(id, s, people)
	var row: Dictionary = Chains.row(id)
	if row.has("cast"):
		if Finds.has_all(s, row):
			return {}
		return Casting.find(s, row["cast"], people)
	match id:
		"wander":
			return Wanderer.find(s, people)
		"mutiny":
			var angry: Array = people.filter(func(h: HeroData) -> bool: return h.loyalty < ANGRY)
			if angry.size() >= 3 and not Strike.on(s):
				angry.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.loyalty < b.loyalty)
				var want: String = Strike.grievance(s, angry)
				return _event(angry[0], angry[1], {"count": angry.size(), "price": 100 * angry.size(), "want": want, "said": Strike.want(want)["said"], "demand": Strike.want(want)["demand"]})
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
		"lead_ask":
			return Regard.wants_lead(s, people)
		"fairy_alert":
			if s.citadel.rations < s.heroes.size() * 3.0:
				return _event(null, null, {"line": s.home["fairy_lines"]["low_food"]})
		"rival_letter":
			if s.citadel.rations >= s.heroes.size() * 3.0 + 8.0:
				var from: Dictionary = rng.pick(KnownMasters.three(s.root))
				return _event(null, null, {"rival": from["name"], "rank": s.rank_of(from["name"])})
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
		"rivals_race":
			for h: HeroData in people:
				var other: HeroData = s.hero(s.bonds.rival_of(h.hero_id))
				if other != null and h.persistent_injuries.is_empty() and other.persistent_injuries.is_empty():
					return _event(h, other)
		"homeland_supper":
			for h: HeroData in people:
				for id2: String in s.bonds.bonded_partners(h.hero_id):
					if s.hero(id2) != null and s.hero(id2).home_dimension_id == h.home_dimension_id:
						return _event(h, s.hero(id2), {"world": s.world_of(h).world_name})
		"buyout", "spare_people", "pupil_match", "war_table":
			return _rival_calls(id, s, people)
		"master_first", "met_again", "their_champion":
			return KnownMasters.find(id, s, people)
		"trainee_letter", "trainee_silence":
			for gone: Dictionary in s.sent_away:
				if gone["wrote"] or s.clock.day() - int(gone["day"]) < 4 or (gone["doctrine"] == "Synthesis Grinder") != (id == "trainee_silence"):
					continue
				var friend: HeroData = people[0]
				for h: HeroData in people:
					if h.hero_id == gone["friend"]:
						friend = h
				return _event(friend, null, {"who": str(gone["name"]).get_slice(" ", 0), "rival": gone["rival"]})
	return {}


## Each doctrine wants something else from you, and none of them bother with a lobby that has done nothing.
static func _rival_calls(id: String, s: GameSession, people: Array) -> Dictionary:
	if s.floors_cleared < 2 or people.size() < 4:
		return {}
	var kind: String = {"buyout": "P2W Tyrant", "spare_people": "Synthesis Grinder", "pupil_match": "One-star Purist", "war_table": "Tactician"}[id]
	var from: Dictionary = RivalMasters.one_of(s.root, kind, s.clock.day())
	var fits: Array = people.filter(func(h: HeroData) -> bool: return not h.feats.has("levied") and not h.feats.has("came_back"))
	match id:
		"buyout":
			fits = fits.filter(func(h: HeroData) -> bool: return h.star_rank >= 2 or h.level >= 8)
			fits.sort_custom(func(a: HeroData, b: HeroData) -> bool: return price_of(a) > price_of(b))
		"spare_people":
			fits = fits.filter(func(h: HeroData) -> bool: return h.star_rank == 1)
			fits.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.level < b.level)
		"pupil_match":
			fits = fits.filter(func(h: HeroData) -> bool: return h.star_rank == 1 and h.persistent_injuries.is_empty())
			fits.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.level > b.level)
		"war_table":
			fits.sort_custom(func(a: HeroData, b: HeroData) -> bool: return int(a.artisan_aptitudes["tactics"]) > int(b.artisan_aptitudes["tactics"]))
	if fits.is_empty():
		return {}
	var h: HeroData = fits[0]
	var odds: float = match_odds(h, s.clock.day())
	return _event(h, null, {"rival": from["name"], "rank": s.rank_of(from["name"]), "price": price_of(h),
		"odds": "They should win." if odds >= 0.66 else "It is close." if odds >= 0.45 else "They will probably lose."})


## What a Tyrant pays for somebody ready made.
static func price_of(h: HeroData) -> int:
	return 700 * h.star_rank + 70 * h.level


## Against a Purist's one-star, who gets better as the weeks go by and stops at level ten like everybody else.
static func match_odds(h: HeroData, day: int) -> float:
	var theirs: float = 34.0 + mini(10, 2 + day / 3) * 4.2
	var ours: float = h.strength + h.dexterity + h.stamina + h.level * 1.5 + h.skill_level(h.main_skill()) * 2.0
	return clampf(ours / (ours + theirs) + (h.composure - 50.0) * 0.003, 0.1, 0.9)


## What an answer does beyond the numbers, for the events of events.json that ask for it. values are the names in the event.
static func also(s: GameSession, e: Dictionary, subject: HeroData, friend: HeroData, values: Dictionary, id: String) -> void:
	for who: Array in [["xp_subject", subject], ["xp_friend", friend]]:
		if e.has(who[0]) and who[1] != null:
			(who[1] as HeroData).gain_xp(int(e[who[0]]))
	if e.has("hurt"):
		var hurt: HeroData = friend if e["hurt"]["who"] == "friend" else subject
		if hurt != null:
			hurt.add_injury(e["hurt"]["wound"], Wounds.LIGHT, e["hurt"]["by"])
			s._to_cot(hurt)
	if e.has("settle") and subject != null and friend != null and s.bonds.feuding(subject.hero_id, friend.hero_id) \
			and s._next_stream("EVENT_CHOICE").chance(float(e["settle"])):
		s.bonds.settle(subject.hero_id, friend.hero_id)
		s.say(str(Tables.table("events")["settled"]).format(values), "bond")
	Enough.answered(s, e, subject)
	if subject == null:
		return
	if e.has("known"):
		subject.trait_known = true
	if e.has("recall"):
		subject.origin_memory = minf(1.0, subject.origin_memory + float(e["recall"]))
	if e.has("promise"):
		Reputation.note(s, "kept" if e["promise"] == "kept" else "broke")
		subject.remember({"kind": "kept_word" if e["promise"] == "kept" else "broke_word", "day": s.clock.day(), "what": str(e["about"]).format(values), "who_id": id})
