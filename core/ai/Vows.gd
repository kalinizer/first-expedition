class_name Vows extends RefCounted
## What somebody swears before an expedition, out of who they are and what has happened to them. It makes them stronger and it binds them: they
## do not step back while a friend stands, let nobody be killed who has given up, touch no draught, go last through the portal. The Master can
## ask them not to. Kept or broken it stays with them. Not to be mixed up with LastWish, which is what the dying ask for.
## GameSession.vows: {open: [{who, kind, other, other_name, floor, why, until}], last: {hero id: day}, day}. In a fight the ones that count lie in
## sim.mind["vows"]: [{who, kind, other, held: it has mattered, broke: what broke it or ""}]. Numbers and words: data/mechanics.json, "vow".

const STAND: String = "stand"
const SPARE: String = "spare"
const DRY: String = "dry"
const HOME: String = "home"


static func table() -> Dictionary:
	return Tables.table("mechanics")["vow"]


static func row(kind: String) -> Dictionary:
	return table()["kinds"][kind]


static func open(s: GameSession) -> Array:
	return s.vows.get("open", [])


static func of(s: GameSession, id: String) -> Dictionary:
	for v: Dictionary in open(s):
		if v["who"] == id:
			return v
	return {}


static func _say(s: GameSession, v: Dictionary, text: String) -> String:
	var h: HeroData = s.hero(v["who"])
	return text.format({"who": h.given_name() if h != null else "", "other": v["other_name"], "floor": int(v["floor"]), "until": int(v["until"])})


## For their page and for the door: what was sworn, why, and what it does both ways.
static func line(s: GameSession, id: String) -> String:
	var v: Dictionary = of(s, id)
	return "" if v.is_empty() else _say(s, v, "%s %s %s" % [row(v["kind"])["line"], v["why"], row(v["kind"])["price"]])


# ------------------------------------------------------------------ swearing

static func _has_any(h: HeroData, traits: Array) -> String:
	for t: String in traits:
		if h.has_trait(t):
			return t
	return ""


## Everything somebody here could mean today, each with the reason it is meant for. Nothing in here is rolled.
static func reasons(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var t: Dictionary = table()
	var day: int = s.clock.day()
	for h: HeroData in s.heroes:
		if not of(s, h.hero_id).is_empty() or day - int((s.vows.get("last", {}) as Dictionary).get(h.hero_id, -999)) < int(t["again"]) \
				or h.worst_wound() >= Wounds.SERIOUS or s.squad_objections([h.hero_id], "").has(h.hero_id):
			continue
		var kind_of: String = _has_any(h, row(SPARE)["traits"])
		if kind_of != "":
			out.append(_one(h, SPARE, null, 0, str(row(SPARE)["why"]).format({"trait": kind_of})))
		for m: Dictionary in h.memories:
			var ago: int = day - int(m["day"])
			if m["kind"] == "saved" and ago <= int(row(STAND)["within"]) and s.hero(m["who_id"]) != null and s.hero(m["who_id"]) != h:
				out.append(_one(h, STAND, s.hero(m["who_id"]), 0, str(row(STAND)["why"]).format({"other": s.hero(m["who_id"]).given_name(), "day": int(m["day"])})))
			if m["kind"] != "saw_die" or bool(m.get("faced", false)):
				continue
			if ago <= int(row(HOME)["within"]) and _has_any(h, row(HOME)["traits"]) != "":
				out.append(_one(h, HOME, null, 0, str(row(HOME)["why"]).format({"dead": m["who"], "day": int(m["day"])})))
			if ago <= int(row(DRY)["within"]) and _has_any(h, row(DRY)["traits"]) != "" and not SideDoors.is_door(int(m["floor"])) and int(m["floor"]) <= s.highest_open_floor():
				var v: Dictionary = _one(h, DRY, null, int(m["floor"]), str(row(DRY)["why"]).format({"dead": m["who"], "floor": int(m["floor"])}))
				v["other_name"] = m["who"]
				out.append(v)
	return out


static func _one(h: HeroData, kind: String, other: HeroData, floor_num: int, why: String) -> Dictionary:
	return {"who": h.hero_id, "kind": kind, "other": other.hero_id if other != null else "", "other_name": other.given_name() if other != null else "", "floor": floor_num, "why": why, "until": 0}


static func dawn(s: GameSession) -> void:
	var t: Dictionary = table()
	for v: Dictionary in open(s).duplicate():
		if s.hero(v["who"]) == null or v["other"] != "" and s.hero(v["other"]) == null:
			_forget(s, v)                    # whoever swore it, or whoever it was for, is not here any more
		elif s.clock.day() >= int(v["until"]):
			if v["kind"] == DRY:
				_over(s, v, false, "", {})
			else:
				_forget(s, v)
				s.say(_say(s, v, str(t["passed"])))
	if not bool(t["on"]) or s.raid != null or not open(s).is_empty() or s.clock.day() - int(s.vows.get("day", -999)) < int(t["rest"]):
		return
	var all: Array[Dictionary] = reasons(s)
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "VOW", s.clock.day())
	var fresh: Array[Dictionary] = all.filter(func(v: Dictionary) -> bool: return v["kind"] != SPARE)
	if not fresh.is_empty():             # what has happened to them comes before what they are like: that is there every day
		all = fresh
	if not all.is_empty() and rng.chance(float(t["chance"] if fresh.is_empty() else t["fresh"])):
		swear(s, rng.pick(all))


static func swear(s: GameSession, v: Dictionary) -> void:
	v["until"] = s.clock.day() + int(row(v["kind"])["days"])
	(s.vows.get_or_add("open", []) as Array).append(v)
	(s.vows.get_or_add("last", {}) as Dictionary)[v["who"]] = s.clock.day()
	s.vows["day"] = s.clock.day()
	s.say(_say(s, v, "%s %s" % [row(v["kind"])["sworn"], v["why"]]), "bond")


static func _forget(s: GameSession, v: Dictionary) -> void:
	open(s).erase(v)


# ------------------------------------------------------------------ asking them not to

## "" when they would let themselves be asked, otherwise what they say.
static func problem(s: GameSession, id: String) -> String:
	var v: Dictionary = of(s, id)
	if v.is_empty():
		return "They have sworn nothing"
	if s.busy() != "":
		return s.busy()
	return "" if s.hero(id).loyalty >= float(table()["heeds"]) else _say(s, v, str(table()["deaf"]))


static func ask_not_to(s: GameSession, id: String) -> Dictionary:
	if problem(s, id) != "":
		return GameSession.no(problem(s, id))
	var v: Dictionary = of(s, id)
	_forget(s, v)
	s.hero(id).add_stress(float(table()["asked"]["stress"]))
	s.hero(id).add_loyalty(float(table()["asked"]["loyalty"]))
	s.say(_say(s, v, str(table()["let_go"])))
	return GameSession.OK


# ------------------------------------------------------------------ what it gives

## Whether it has anything to do with a squad like this. One for a friend is empty while the friend stays at home.
static func _counts(v: Dictionary, squad: Array) -> bool:
	return v["other"] == "" or squad.is_empty() or squad.has(v["other"])


## See Bearing: the numbers for the fight and the line for the screen from one place.
static func parts(s: GameSession, h: HeroData, squad: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var v: Dictionary = of(s, h.hero_id)
	if v.is_empty() or not _counts(v, squad):
		return out
	var part: Dictionary = {}
	for k: String in Bearing.NUMBERS:
		if row(v["kind"]).has(k):
			part[k] = float(row(v["kind"])[k])
	if v["kind"] == HOME:
		part["guard"] = squad.filter(func(id: String) -> bool: return id != h.hero_id)
	part["text"] = _say(s, v, "%s: %s" % [row(v["kind"])["short"], Bearing.words(part)])
	out.append(part)
	return out


static func bring(s: GameSession) -> void:
	var here: Array = []
	for v: Dictionary in open(s):
		if s.raid.units.any(func(u: CombatUnit) -> bool: return u.hero != null and u.hero.hero_id == v["who"]) and _counts(v, s.raid_squad):
			here.append({"who": v["who"], "kind": v["kind"], "other": v["other"], "held": false, "broke": ""})
	if not here.is_empty():
		s.raid.mind["vows"] = here


# ------------------------------------------------------------------ in the fight

static func _bound(sim: CombatSimulator, u: CombatUnit, kind: String) -> Dictionary:
	if u == null or u.hero == null:
		return {}
	for v: Dictionary in sim.mind.get("vows", []):
		if v["who"] == u.hero.hero_id and v["kind"] == kind and v["broke"] == "":
			return v
	return {}


static func _friend(sim: CombatSimulator, v: Dictionary) -> CombatUnit:
	for a: CombatUnit in sim.in_it(0):
		if a.hero.hero_id == v["other"]:
			return a
	return null


static func _break(sim: CombatSimulator, v: Dictionary, how: String) -> void:
	v["broke"] = how
	for u: CombatUnit in sim.units:
		if u.hero != null and u.hero.hero_id == v["who"]:
			sim.timeline.append({"at": sim.time, "kind": "vow", "hero": v["who"], "name": u.label, "what": str(row(v["kind"])["breaks"])})
			sim.events.append({"t": "callout", "kind": "look", "uid": u.uid, "text": str(row(v["kind"])["breaks"])})


## Somebody who has sworn to stand does not get behind anybody while that friend is up, however badly hurt.
static func stands(sim: CombatSimulator, u: CombatUnit) -> bool:
	if not sim.mind.has("vows"):
		return false
	var v: Dictionary = _bound(sim, u, STAND)
	return not v.is_empty() and _friend(sim, v) != null


## An order that only leads away from them is not followed.
static func refuses(sim: CombatSimulator, u: CombatUnit, goal: Vector2) -> bool:
	if not stands(sim, u):
		return false
	var foe: CombatUnit = sim._nearest(u.pos, sim.in_it(1))
	return foe != null and foe.pos.distance_to(u.pos) < 6.0 and foe.pos.distance_to(goal) > foe.pos.distance_to(u.pos) + float(row(STAND)["back"])


static func panicked(sim: CombatSimulator, u: CombatUnit) -> void:
	if u.flees and stands(sim, u):
		_break(sim, _bound(sim, u, STAND), "ran")


## The portal is open. Whoever swore it waits beside it until the others are through. With no time left they go, and know what that means.
static func lingers(sim: CombatSimulator, u: CombatUnit) -> bool:
	if not sim.mind.has("vows"):
		return false
	var v: Dictionary = _bound(sim, u, HOME)
	if v.is_empty():
		v = _bound(sim, u, STAND)
		if v.is_empty() or _friend(sim, v) == null:
			return false
	elif sim.in_it(0).all(func(a: CombatUnit) -> bool: return a == u or not _bound(sim, a, HOME).is_empty()):
		return false
	if sim.ctl.portal_left < float(table()["last_moment"]):
		_break(sim, v, "left")
		return false
	return u.pos.distance_to(sim.ctl.portal) < float(table()["beside"])


## Those who have given up are nobody's business to somebody who swore it.
static func lets_be(sim: CombatSimulator, u: CombatUnit) -> bool:
	return sim.mind.has("vows") and not _bound(sim, u, SPARE).is_empty()


## One of theirs who was on the way out has been killed. Whoever swore that this would not happen has to have seen it.
static func slain(sim: CombatSimulator, t: CombatUnit) -> void:
	if not sim.mind.has("vows") or not t.special_cd.has("leaving") or t.boss or Mercy.cold(t):
		return
	for u: CombatUnit in sim.in_it(0):
		var v: Dictionary = _bound(sim, u, SPARE)
		if not v.is_empty() and u.pos.distance_to(t.pos) < CombatSimulator.SEES:
			_break(sim, v, "killed")


## Somebody has given up and got away: from here on there is something to have kept.
static func spared(sim: CombatSimulator, t: CombatUnit) -> void:
	if not sim.mind.has("vows") or t.boss or Mercy.cold(t):
		return
	for v: Dictionary in sim.mind["vows"]:
		if v["kind"] == SPARE:
			v["held"] = true


## No draught, nothing out of the pot.
static func dry(sim: CombatSimulator, u: CombatUnit) -> bool:
	return sim.mind.has("vows") and not _bound(sim, u, DRY).is_empty()


## The same at home.
static func fasts(s: GameSession, h: HeroData) -> bool:
	return str(of(s, h.hero_id).get("kind", "")) == DRY


# ------------------------------------------------------------------ what becomes of it

static func after(s: GameSession, r: Dictionary) -> void:
	var here: Array = r["survivors"]
	for v: Dictionary in open(s).duplicate():
		if s.hero(v["who"]) == null:
			_forget(s, v)
			continue
		var up: Dictionary = {}
		for w: Dictionary in s.raid.mind.get("vows", []):
			if w["who"] == v["who"]:
				up = w
		if v["kind"] == DRY and int(r["floor"]) == int(v["floor"]) and r["outcome"] == "clear":
			if here.has(v["who"]):
				_over(s, v, true, "", r)
			else:                            # others did it. There is nothing left to go without for, and nothing to be proud of
				_forget(s, v)
				s.say(_say(s, v, str(row(DRY)["others"])))
		elif up.is_empty() or v["kind"] == DRY or not here.has(v["who"]):
			continue
		elif up["broke"] != "":
			_over(s, v, false, up["broke"], r)
		elif v["kind"] == HOME:
			_over(s, v, (r["dead"] as Array).is_empty() and not r.has("taken"), "", r)
		elif v["kind"] == STAND or up["held"]:
			_over(s, v, true, "", r)


static func _over(s: GameSession, v: Dictionary, kept: bool, how: String, r: Dictionary) -> void:
	var t: Dictionary = table()
	var h: HeroData = s.hero(v["who"])
	var said: String = _say(s, v, str(row(v["kind"])["kept" if kept else "broken"]))
	var does: Dictionary = t["kept" if kept else "broken"]
	h.add_stress(float(does["stress"]))
	h.add_loyalty(float(does["loyalty"]))
	h.add_composure(float(does["composure"]))
	h.remember({"kind": "vow_kept" if kept else "vow_broken", "day": s.clock.day(), "floor": int(v["floor"]), "what": _say(s, v, str(row(v["kind"])["what"])), "who_id": v["kind"]})
	for id: String in ([v["other"]] if v["other"] != "" else (r.get("survivors", []) as Array)):
		if id != h.hero_id and s.hero(id) != null:       # those who were there know which of the two it was
			var key: String = SocialBondManager._key(h.hero_id, id)
			s.bonds.closeness[key] = maxf(0.0, float(s.bonds.closeness.get(key, 0.0)) + float(does["hours"]))
	_forget(s, v)
	s.say(said, "bond" if kept else "grief")
	if not r.is_empty():
		r["vow"] = {"title": str(t["title"]), "text": said, "kept": kept, "how": how}
