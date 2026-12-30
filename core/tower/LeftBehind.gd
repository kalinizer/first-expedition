class_name LeftBehind extends RefCounted
## Somebody of another Master who did not reach the light. The Tower feeds whoever fights for it, so they stand with the enemy, and your
## people do not want to kill them: they go for the others first, they hold back, and whoever is beaten puts the weapon down.
## Whom you sent away yourself is the first to be found there. What becomes of them is for the Master to say, afterwards.
## GameSession.left: {last: day} between two, else {state "up"|"down", id, name, rival, doctrine, floor, until, friend, hero: HeroData as saved}.
## CombatSimulator.guest: {uid, id, name, rival, friend, state "up"|"down"|"dead", by, hero}. Numbers and words in data/known.json.

const KIND: String = "left_one"


static func table() -> Dictionary:
	return KnownMasters.table()["left"]


static func words(key: String, s: GameSession, more: Dictionary = {}) -> String:
	return str(table()[key]).format({"who": s.left["name"], "rival": s.left["rival"], "floor": s.left["floor"]}.merged(more, true))


static func is_one(s: GameSession) -> bool:
	return s.left.has("state")


## Every dawn. Returns the morning to put to the Master, or {}.
static func dawn(s: GameSession) -> Dictionary:
	if is_one(s):
		if s.left["state"] == "down":
			return event(s, s.heroes) if not s.heroes.is_empty() else {}
		if s.clock.day() >= int(s.left["until"]):
			_lost(s)
		return {}
	if s.floors_cleared < int(table()["after_floor"]) or s.clock.day() - int(s.left.get("last", 0)) < int(table()["rest"]):
		return {}
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "REMEMBER", s.clock.day())
	var ours: Array = s.sent_away.filter(func(g: Dictionary) -> bool:
		return g.has("hero") and g["doctrine"] != "Synthesis Grinder" and s.clock.day() - int(g["day"]) >= int(table()["since"]))
	if rng.chance(float(table()["chance"] if ours.is_empty() else table()["ours"])):
		_begin(s, rng, rng.pick(ours) if not ours.is_empty() else {})
	return {}


static func _begin(s: GameSession, rng: DeterministicStream, g: Dictionary) -> void:
	var floor_num: int = s.highest_open_floor()
	if TowerGenerator.blueprint(s.root, floor_num, s.difficulty, false, "", s.tower_air).mission_mode != "Annihilation":
		floor_num = s.floors_cleared             # not in front of a boss, and not where only the clock counts
	var h: HeroData
	var from: Dictionary
	if g.is_empty():
		from = rng.pick(KnownMasters.three(s.root))
		h = MoebiusSummoner.captive(rng, s.atlas, 5000 + s.clock.day(), s.taken_names)
		h.feats.erase("freed")
		h.loyalty = 35.0
		while h.level < 2 + floor_num and not h.at_level_cap():
			h.gain_xp(h.xp_to_next())
	else:
		from = {"name": g["rival"], "doctrine": g["doctrine"]}
		h = HeroData.from_dict(g["hero"])
	s.left = {"state": "up", "id": g.get("id", ""), "name": h.given_name(), "rival": from["name"], "doctrine": from["doctrine"], "floor": floor_num,
		"until": s.clock.day() + int(table()["stay"]), "friend": g.get("friend", ""), "hero": h.to_dict()}
	s.say(words("news" if g.is_empty() else "news_ours", s), "bad")


static func _lost(s: GameSession) -> void:
	s.say(words("lost", s), "bad")
	var o: HeroData = s.hero(s.left["friend"])
	if o != null:
		o.add_stress(15.0)
		o.add_loyalty(-6.0)
	_over(s, true)


## for_good: they will not be met anywhere again.
static func _over(s: GameSession, for_good: bool = false) -> void:
	var g: Dictionary = KnownMasters.gone(s, s.left["id"])
	if for_good and not g.is_empty():
		g.erase("hero")
	s.left = {"last": s.clock.day()}


## What the floor's page says, or "".
static func line(s: GameSession, floor_num: int) -> String:
	if not is_one(s) or s.left["state"] != "up" or int(s.left["floor"]) != floor_num:
		return ""
	var days: int = maxi(1, int(s.left["until"]) - s.clock.day())
	return words("line" if s.left["id"] == "" else "line_ours", s, {"left": "One day left" if days == 1 else "%d days left" % days})


# ------------------------------------------------------------------ in the fight

static func wait_for(s: GameSession, mission: String) -> void:
	if is_one(s) and s.left["state"] == "up" and mission == "" and int(s.left["floor"]) == s.raid.bp.floor_number:
		s.raid.guest = {"uid": -1, "id": s.left["id"], "name": s.left["name"], "rival": s.left["rival"], "friend": s.left["friend"], "state": "up", "by": "",
			"hero": (s.left["hero"] as Dictionary).duplicate(true)}


static func person(sim: CombatSimulator) -> HeroData:
	if sim.guest_hero == null and not sim.guest.is_empty():
		sim.guest_hero = HeroData.from_dict(sim.guest["hero"])
	return sim.guest_hero


static func enter(sim: CombatSimulator, at: Vector2) -> void:
	var h: HeroData = person(sim)
	var m: CombatUnit = sim._spawn(KIND, (at + Vector2(1.6, -0.8)).clamp(Vector2(1, 1), sim.bp.size - Vector2(1, 1)))
	var w: Dictionary = h.weapon_row()
	m.label = h.given_name()
	m.style = w["style"]
	m.swing = w["anim"]
	m.reach = float(w["range"])
	m.interval = float(w["interval"])
	m.max_hp *= 1.0 + 0.05 * h.level
	m.hp = m.max_hp
	m.power *= 1.0 + 0.03 * h.level
	sim.guest["uid"] = m.uid
	sim.events.append({"t": "left_one", "uid": m.uid, "rival": sim.guest["rival"]})
	sim.timeline.append({"at": sim.time, "kind": "left_one", "name": m.label, "of": sim.guest["rival"]})


## Somebody who does not care who it is.
static func cold(h: HeroData) -> bool:
	return (table()["cold"] as Array).any(func(t: String) -> bool: return h.has_trait(t))


## Metres further off they seem to somebody who would rather fight anybody else.
static func apart(sim: CombatSimulator, u: CombatUnit, m: CombatUnit) -> float:
	if m.kind != KIND or cold(u.hero):
		return 0.0
	return float(table()["apart"]) + (float(table()["friend"]) if u.hero.hero_id == sim.guest.get("friend", "") else 0.0)


static func hand(u: CombatUnit, m: CombatUnit) -> float:
	return float(table()["hold"]) if m.kind == KIND and not cold(u.hero) else 1.0


## Beaten: the weapon goes down. Returns whether that is so, and then nobody strikes any more.
static func yields(sim: CombatSimulator, m: CombatUnit, by: CombatUnit) -> bool:
	if m.kind != KIND or m.gone or m.dead or cold(by.hero) or m.hp > m.max_hp * float(table()["yield"]):
		return false
	m.hp = maxf(1.0, m.hp)
	m.gone = true
	m.windup = -1.0
	m.bleed = 0.0
	m.set_state("idle", true)
	sim.guest["state"] = "down"
	sim.guest["by"] = by.hero.hero_id
	sim.events.append({"t": "yield", "uid": m.uid, "by": by.uid})
	sim.timeline.append({"at": sim.time, "kind": "yield", "name": m.label, "with": by.label, "hero": by.hero.hero_id})
	return true


static func fell(sim: CombatSimulator, m: CombatUnit, by: CombatUnit) -> void:
	if m.kind != KIND:
		return
	sim.guest["state"] = "dead"
	sim.guest["by"] = by.hero.hero_id
	sim.timeline.append({"at": sim.time, "kind": "left_killed", "name": m.label, "with": by.label, "hero": by.hero.hero_id})
	for a: CombatUnit in sim.living(0):
		if not cold(a.hero):
			a.hero.add_stress(float(table()["stress"]))
			a.hero.add_sanity(float(table()["sanity"]))


# ------------------------------------------------------------------ afterwards

static func after(s: GameSession) -> void:
	if s.raid.guest.is_empty() or not is_one(s) or int(s.raid.guest["uid"]) < 0:
		return
	match s.raid.guest["state"]:
		"dead":
			var by: HeroData = s.hero(s.raid.guest["by"])
			s.say(words("killed", s, {"by": by.given_name() if by != null else "Somebody"}), "bad")
			var o: HeroData = s.hero(s.left["friend"])
			if o != null:
				o.add_stress(20.0)
				o.add_loyalty(-12.0)
			_over(s, true)
		"down":
			if s.raid.outcome == "clear":
				s.left["state"] = "down"
			else:
				s.say(words("up_again", s), "bad")


## They are sitting in the yard. people are those who can speak for them.
static func event(s: GameSession, people: Array) -> Dictionary:
	var h: HeroData = s.hero(s.left["friend"])
	if h == null or not people.has(h):
		h = people[0]
	var out: Dictionary = CourtyardEvents._event(h, null, {"who": s.left["name"], "rival": s.left["rival"],
		"known": "%s was yours once, and is looking at the ground." % s.left["name"] if s.left["id"] != "" else "They have said their name and nothing else."})
	out["id"] = "left_behind"
	return out


static func answered(s: GameSession, e: Dictionary) -> void:
	if not e.has("left") or not is_one(s):
		return
	var g: Dictionary = KnownMasters.gone(s, s.left["id"])
	match str(e["left"]):
		"take":
			Reputation.note(s, "taken")
			if not g.is_empty():
				KnownMasters.come_home(s, g)
			else:
				var h: HeroData = HeroData.from_dict(s.left["hero"])
				s.taken_names[h.hero_name + "@" + str(h.home_dimension_id)] = true
				s._welcome(h, false)
				s.say(words("taken", s))
		"send":
			s.say(words("sent", s))
			if not g.is_empty():
				g["day"] = s.clock.day()         # they start again over there
		"go":
			s.say(words("went", s))
			if not g.is_empty():
				g.erase("hero")
	_over(s)
