class_name Lasting extends RefCounted
## What goes on for days after a small scene, and what the house does every evening without being asked. Everything in it is small.
##
## GameSession.hearth, all of it optional:
##   straw      {id, until}            who sleeps with the goat for a week
##   barred     {day, id, had: {id: day}}   who shut the gate this evening: never the same one twice running
##   prints     {day, id}              who was in the kitchen in the night. Only snow tells
##   bargained  day                    until then the traders give way a little

const BARS: int = 21
const SLIPS: int = 2                     # the hour somebody is hungry
const HUNGRY: float = 0.45
const STRAW_DAYS: int = 7
const BARGAIN_DAYS: int = 3
const BARGAIN: float = 0.93


static func hour(s: GameSession) -> void:
	match s.clock.hour_of_day():
		BARS:
			_bar(s)
		SLIPS:
			_slip(s)
		6:
			_straw_ends(s)


## What is left of a scene, see "does" in data/scenes.json.
static func after(s: GameSession, what: String, who: Array, rng: DeterministicStream) -> void:
	match what:
		"straw":
			s.hearth["straw"] = {"id": who[0], "until": s.clock.day() + STRAW_DAYS}
		"bargain":
			s.hearth["bargained"] = s.clock.day() + BARGAIN_DAYS
		"feast":
			for h: HeroData in s.heroes:
				if h.activity != "Tower":
					h.add_stress(-3.0)
		"brace":                                   # whoever learns to live with it is hurt by it less
			var h: HeroData = s.hero(who[0])
			for w: String in h.persistent_injuries:
				if Wounds.part_of(w).begins_with("arm") and not h.braced.has(w):
					h.braced.append(w)
			h.forget_sums()
		"steel":                                   # one good piece of it, and three who want it
			var won: int = rng.range_i(0, 2)
			var h: HeroData = s.hero(who[won])
			if won == 0:
				h.equipped_weapon_durability = 100.0
			elif won == 1:
				s.citadel.scrap += 3
			else:
				s.citadel.rations += 3.0
			s.say(["It was not a pan. {a} has a new edge on the weapon.", "It is a hinge now. What was left of it went on the heap.", "It is a pan now, and there is more in it than before."][won].format({"a": h.given_name()}))


# ------------------------------------------------------------------ the gate

static func _bar(s: GameSession) -> void:
	var had: Dictionary = (s.hearth.get("barred", {}) as Dictionary).get("had", {})
	for id: String in had.keys():
		if s.hero(id) == null:
			had.erase(id)
	var best: HeroData = null
	for h: HeroData in s.heroes:
		if Visits._can(s, h) and Hearth.LEISURE.has(h.activity) and (best == null or int(had.get(h.hero_id, 0)) < int(had.get(best.hero_id, 0))):
			best = h
	if best == null:
		s.hearth.erase("barred")
		return
	had[best.hero_id] = s.clock.day()
	s.hearth["barred"] = {"day": s.clock.day(), "id": best.hero_id, "had": had}


## The lamp at the gate burns as long as somebody is out there.
static func lamp(s: GameSession) -> bool:
	return s.raid != null and (s.clock.hour_of_day() >= 19 or s.clock.hour_of_day() < 6)


## Whether the village has begun to answer the bell.
static func answered(s: GameSession) -> bool:
	return ((s.hearth.get("scenes", {}) as Dictionary).get("had", {}) as Dictionary).has("bell_answers")


# ------------------------------------------------------------------ the night

## On a night with snow on the ground one sees in the morning who was hungry.
static func _slip(s: GameSession) -> void:
	s.hearth.erase("prints")
	if float(SkyOver.over(s)["snowed"]) < Hearth.rule("snowed") or s.citadel.rations < 5.0:
		return
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "HEARTH", DeterministicStream.hash_text("slips %d" % s.clock.day()))
	var can: Array = s.heroes.filter(func(h: HeroData) -> bool: return Visits._can(s, h) and h.activity == "Rest")
	if can.is_empty() or not rng.chance(HUNGRY):
		return
	s.hearth["prints"] = {"day": s.clock.day(), "id": (rng.pick(can) as HeroData).hero_id}
	s.citadel.rations -= 0.5


## Who left the tracks that are seen this morning, or "". By noon they are trodden over.
static func prints(s: GameSession) -> String:
	var p: Dictionary = s.hearth.get("prints", {})
	return str(p["id"]) if not p.is_empty() and int(p["day"]) == s.clock.day() and s.clock.hour_of_day() >= 5 and s.clock.hour_of_day() < 12 else ""


static func in_straw(s: GameSession) -> HeroData:
	var w: Dictionary = s.hearth.get("straw", {})
	return s.hero(w["id"]) if not w.is_empty() else null


static func _straw_ends(s: GameSession) -> void:
	var w: Dictionary = s.hearth.get("straw", {})
	if w.is_empty():
		return
	var h: HeroData = s.hero(w["id"])
	if h == null:
		s.hearth.erase("straw")
	elif s.clock.day() >= int(w["until"]):
		s.hearth.erase("straw")
		h.add_loyalty(1.0)
		s.say("%s is back in the dormitory. They say that it was too quiet." % h.given_name(), "plain", true)
	elif Visits._can(s, h):
		h.add_stress(-1.0)                       # nobody snores there


# ------------------------------------------------------------------ the market, and what comes back

static func haggled(s: GameSession) -> float:
	return BARGAIN if int(s.hearth.get("bargained", 0)) >= s.clock.day() else 1.0


## Somebody here made what the dead had in their hand, and finds their own mark on it.
static func mark_found(s: GameSession, dead: HeroData) -> void:
	var by: String = str(dead.weapon.get("maker", ""))
	for h: HeroData in s.heroes:
		if by != "" and h.hero_name == by and h != dead:
			h.add_stress(4.0)
			s.say("%s found their own mark on what was left of %s's %s." % [h.given_name(), dead.given_name(), str(dead.weapon.get("kind", "weapon"))], "bad")
			return


static func add_seen(s: GameSession, put_in: Callable) -> void:
	var t: int = s.clock.hour_of_day()
	var b: Dictionary = s.hearth.get("barred", {})
	if t == BARS and not b.is_empty() and int(b["day"]) == s.clock.day():
		put_in.call(b["id"], _row("gate", "Barring the gate", "Everybody is in who is coming.", "stand"))
	var h: HeroData = in_straw(s)
	if h != null and LobbyLife.night(t) and h.activity == "Rest":
		put_in.call(h.hero_id, _row("stable", "Sleeping in the straw", "The goat does not talk in its sleep.", "sleep_rough"))


static func _row(where: String, what: String, why: String, pose: String) -> Dictionary:
	return {"at": "scene", "n": 0, "do": what, "why": why, "with": "", "what": "scene", "where": where, "pose": pose, "of": 1}
