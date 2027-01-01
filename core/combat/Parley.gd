class_name Parley extends RefCounted
## Words before blows. On open land a band that can think may stop in front of the squad instead of coming in. For a few seconds it can be
## paid, scared or talked round. No answer, a blow or walking on, and it is the ordinary fight. What each way is worth is the sum of the
## reasons that are shown, in percent, and that number is what is thrown for. Once a floor. Numbers and words: data/mechanics.json, "parley".
## All of it lies in sim.tour["parley"], so that it is saved with the fight and a replay needs nothing else:
## {state, bands: numbers of those who would talk, from: reasons brought from home, dear: factor on the price, asks,
## no, left, who, kin, hp, price, said: [{text, pay, scare, talk}], odds: {pay, scare, talk}, way, taken}.
## GameSession.parleys: land -> {paid: day, bluffed: day}.

const WAYS: Array[String] = ["pay", "scare", "talk"]
const WAITS: String = "Waits for an answer"
const PARTS: String = "Walks off"


static func table() -> Dictionary:
	return Tables.table("mechanics")["parley"]


static func words(key: String) -> String:
	return str(table()["text"][key])


static func _state(sim: CombatSimulator) -> String:
	return str((sim.tour["parley"] as Dictionary)["state"]) if sim.tour.has("parley") else ""


## They stand there and wait for an answer.
static func open(sim: CombatSimulator) -> bool:
	return _state(sim) == "talk" and sim.outcome == "" and not sim.ctl.evac_called


## Nobody strikes: they wait, or they have agreed and are on their way out. Not with anybody else about.
static func on(sim: CombatSimulator) -> bool:
	return open(sim) or _state(sim) == "off" and sim.outcome == "" and not sim.ctl.evac_called and _alone(sim)


static func _alone(sim: CombatSimulator) -> bool:
	return sim.in_it(1).all(func(m: CombatUnit) -> bool: return m.band == int(sim.tour["parley"]["kin"]))


## Somebody who took the money or the advice and is leaving.
static func parted(u: CombatUnit) -> bool:
	return u.special_cd.has("parted")


# ------------------------------------------------------------------ before the door opens

## Whether this band could talk at all: thinking ones only, on open ground, not at the goal, not in hiding, and with nobody of
## theirs waiting in the same place who would come after them.
static func fits(sim: CombatSimulator, w: Dictionary) -> bool:
	if w["goal"] or w["ambush"] or w["after_clear"] or (w["units"] as Array).is_empty():
		return false
	if not (w["units"] as Array).all(func(u: Dictionary) -> bool: return (table()["kinds"] as Array).has(u["kind"]) and not bool(MonsterFactory.row(u["kind"]).get("boss", false))):
		return false
	return not sim.bp.enemy_squad_definitions.any(func(o: Dictionary) -> bool: return o["after_clear"] and int(o["room"]) == int(w["room"]))


## Which bands of this floor would talk, and what they know of the Master.
static func lay(s: GameSession) -> void:
	var sim: CombatSimulator = s.raid
	if not Explore.on(sim) or not bool(table()["on"]) or Twists.has(sim, "asleep"):
		return
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "PARLEY", int(s.cursors["RAID"]))
	var paid: float = _fresh(s, "paid")
	var share: float = float(table()["share"]) * (1.0 + float(table()["asks"]) * paid)
	var bands: Array = []
	for i: int in range(sim.next_wave, sim.bp.enemy_squad_definitions.size()):
		var w: Dictionary = sim.bp.enemy_squad_definitions[i]
		if fits(sim, w) and rng.chance(share):
			bands.append(int(w["no"]))
	sim.tour["parley"] = {"state": "", "bands": bands, "from": _known(s), "dear": 1.0 + float(table()["dearer"]) * paid, "asks": paid > 0.0}


## How well a land still remembers something: 1 on the day itself, 0 once it is forgotten.
static func _fresh(s: GameSession, what: String) -> float:
	var kept: Dictionary = s.parleys.get(s.raid.bp.biome_type, {})
	return clampf(1.0 - float(s.clock.day() - int(kept[what])) / float(table()["fades"]), 0.0, 1.0) if kept.has(what) else 0.0


## A reason out of the table, worth this much of what it says there. {} when nothing is left of it.
static func _reason(r: Dictionary, v: Dictionary = {}, part: float = 1.0) -> Dictionary:
	var out: Dictionary = {"text": str(r["text"]).format(v)}
	var any: bool = false
	for way: String in WAYS:
		out[way] = roundi(float(r.get(way, 0.0)) * part)
		any = any or int(out[way]) != 0
	return out if any else {}


static func _known(s: GameSession) -> Array:
	var why: Dictionary = table()["why"]
	var out: Array = []
	for t: Dictionary in Reputation.tales(s):
		if (table()["tales"] as Dictionary).has(t["id"]):
			out.append(_reason(table()["tales"][t["id"]], {"name": Reputation.title_of(t["id"])}))
			break                        # they have heard one thing about you, the loudest
	if s.raid.mercy.get("word", "") == "grudge":
		out.append(_reason(why["grudge"]))
	elif Mercy.warned(s.raid) or s.spared.keys().any(func(f: String) -> bool: return int(s.spared[f]) > 0 and Lands.of(int(f))["name"] == s.raid.bp.biome_type):
		out.append(_reason(why["mercy"]))
	for what: String in ["paid", "bluffed"]:
		out.append(_reason(why[what], {}, _fresh(s, what)))
	return out.filter(func(r: Dictionary) -> bool: return not r.is_empty())


# ------------------------------------------------------------------ face to face

## A band has just come in. Whether it stops to talk instead.
static func meet(sim: CombatSimulator, w: Dictionary, band: Array[CombatUnit]) -> void:
	if not sim.tour.has("parley") or _state(sim) != "" or not (sim.tour["parley"]["bands"] as Array).has(int(w["no"])):
		return
	var who: CombatUnit = _speaker(sim)
	if who == null or band.is_empty() or Camp.on(sim) or sim.ctl.evac_called or sim.in_it(1).size() != band.size():
		return                           # by the fire it is a raid, and whoever has a reason of their own does not talk
	var p: Dictionary = sim.tour["parley"]
	var worth: float = 0.0
	var hp: float = 0.0
	for m: CombatUnit in band:
		worth += float(MonsterFactory.row(m.kind)["threat"])
		hp += m.hp
	var gold: float = float(sim.bp.reward["gold"]) * float(table()["price"]) * worth * float(p["dear"])
	if sim.bp.patrol:
		gold *= float(table()["patrol"])
	p.merge({"state": "talk", "no": int(w["no"]), "kin": band[0].band, "left": float(table()["waits"]), "who": who.uid, "hp": hp, "price": maxi(10, roundi(gold / 10.0) * 10),
		"said": _reasons(sim, who, band), "way": "", "taken": false}, true)
	p["odds"] = _odds(p["said"])
	_say(sim, band[0], "asks" if p["asks"] else "stops")


## The leader, or whoever has seen the most when the leader cannot.
static func _speaker(sim: CombatSimulator) -> CombatUnit:
	var best: CombatUnit = null
	for u: CombatUnit in sim.in_it(0):
		if u.panic > 0.0 or u.hidden:
			continue
		if u.leader:
			return u
		if best == null or u.hero.level > best.hero.level:
			best = u
	return best


static func _reasons(sim: CombatSimulator, who: CombatUnit, band: Array[CombatUnit]) -> Array:
	var why: Dictionary = table()["why"]
	var out: Array = [_reason(why["start"])]
	for t: String in table()["voices"]:
		if who.hero.has_trait(t):
			out.append(_reason(table()["voices"][t], {"who": who.label}))
	if out.size() == 1:
		out.append({"text": str(why["plain"]["text"]).format({"who": who.label}), "pay": 0, "scare": 0, "talk": 0})
	var ours: Array[CombatUnit] = sim.in_it(0)
	var v: Dictionary = {"ours": ours.size(), "theirs": band.size()}
	if ours.size() >= band.size() + 2:
		out.append(_reason(why["more"], v))
	elif ours.size() < band.size():
		out.append(_reason(why["fewer"], v))
	var whole: float = 0.0
	for u: CombatUnit in ours:
		whole += u.ratio() / ours.size()
	if whole >= float(why["fresh"]["from"]):
		out.append(_reason(why["fresh"]))
	elif whole < float(why["hurt"]["under"]):
		out.append(_reason(why["hurt"]))
	if band.any(func(m: CombatUnit) -> bool: return m.elite != ""):
		out.append(_reason(why["captain"]))
	var fallen: int = sim.units.filter(func(m: CombatUnit) -> bool: return m.team == 1 and m.dead and (table()["kinds"] as Array).has(m.kind)).size()
	if fallen >= int(why["blood"]["from"]):
		out.append(_reason(why["blood"], {"n": fallen}))
	if Mercy.spared(sim) > 0:
		out.append(_reason(why["mercy_now"]))
	return out + (sim.tour["parley"]["from"] as Array)


## The sum of what is listed, never quite hopeless and never quite sure. When that changes a number it is listed as well.
static func _odds(said: Array) -> Dictionary:
	var out: Dictionary = {}
	var held: bool = false
	for way: String in WAYS:
		var sum: int = 0
		for r: Dictionary in said:
			sum += int(r[way])
		out[way] = clampi(sum, int(table()["least"]), int(table()["most"]))
		held = held or int(out[way]) != sum
	if held:
		said.append({"text": words("held").format({"least": int(table()["least"]), "most": int(table()["most"])}), "pay": 0, "scare": 0, "talk": 0})
	return out


## In percent, as the button says it. This is what is thrown for.
static func chance(sim: CombatSimulator, way: String) -> int:
	return int(sim.tour["parley"]["odds"][way]) if open(sim) else 0


static func price(sim: CombatSimulator) -> int:
	return int(sim.tour["parley"]["price"]) if open(sim) else 0


## One reason as a line: "Five of you, three of them. Scare +10, talk +5."
static func line(r: Dictionary) -> String:
	var parts: PackedStringArray = []
	for way: String in WAYS:
		if int(r[way]) != 0:
			parts.append("%s %+d" % [way, int(r[way])])
	var sums: String = ", ".join(parts)
	return str(r["text"]) if sums == "" else "%s %s." % [r["text"], sums.left(1).to_upper() + sums.substr(1)]


## What happens then, for whoever has to choose.
static func terms() -> String:
	return words("terms").format({"angry": roundi((float(table()["angry"]) - 1.0) * 100.0), "word": roundi(float(table()["word"]) * 100.0)})


static func problem(sim: CombatSimulator, way: String) -> String:
	if not WAYS.has(way):
		return "Nobody knows what that is"
	return "" if open(sim) else "Nobody is waiting for an answer"


## The answer. The gold is not here: GameSession pays when r["taken"], and a replay has no purse.
static func order(sim: CombatSimulator, way: String) -> Dictionary:
	var why: String = problem(sim, way)
	if why != "":
		return {"ok": false, "reason": why}
	Rewatch.note(sim, "parley", [way])
	var p: Dictionary = sim.tour["parley"]
	var who: CombatUnit = sim.unit(int(p["who"]))
	p["way"] = way
	p["taken"] = sim.minds.chance(chance(sim, way) / 100.0)
	_say(sim, who, way)
	sim.timeline.append({"at": sim.time, "kind": "parley", "hero": who.hero.hero_id, "name": who.label, "way": way, "taken": p["taken"], "gold": int(p["price"]) if way == "pay" and p["taken"] else 0})
	var band: Array[CombatUnit] = _band(sim)
	if p["taken"]:
		p["state"] = "off"
		for m: CombatUnit in band:
			m.special_cd["parted"] = 0.0
			m.special_cd["leaving"] = float(table()["goes"])
		if not band.is_empty():
			_say(sim, band[0], way + "_yes")
		if way == "talk" and sim.minds.chance(float(table()["word"])):
			_tells(sim, who)
	else:
		p["state"] = "over"
		for m: CombatUnit in band:
			m.power *= float(table()["angry"])
		if not band.is_empty():
			_say(sim, band[0], way + "_no")
	return {"ok": true, "reason": "", "taken": p["taken"]}


static func _band(sim: CombatSimulator) -> Array[CombatUnit]:
	return sim.living(1).filter(func(m: CombatUnit) -> bool: return m.band == int(sim.tour["parley"]["kin"]))


## Whoever is talked round may say what waits further on. An ambush they know of is no surprise any more.
static func _tells(sim: CombatSimulator, who: CombatUnit) -> void:
	var hiding: bool = false
	for i: int in range(sim.next_wave, sim.bp.enemy_squad_definitions.size()):
		hiding = hiding or bool(sim.bp.enemy_squad_definitions[i]["ambush"])
	if hiding:
		sim.tour["warned"] = true
	_say(sim, who, "word" if hiding else "no_word")


static func _say(sim: CombatSimulator, u: CombatUnit, key: String) -> void:
	sim.events.append({"t": "callout", "kind": "look", "uid": u.uid, "text": str(sim.minds.pick(table()["says"][key])).format({"who": u.label})})


## A blow, an order to go somewhere, or no answer: then it is the fight it would have been.
static func broken(sim: CombatSimulator) -> void:
	if not open(sim):
		return
	sim.tour["parley"]["state"] = "over"
	var band: Array[CombatUnit] = _band(sim)
	if not band.is_empty():
		_say(sim, band[0], "enough")


static func tick(sim: CombatSimulator, dt: float) -> void:
	if _state(sim) == "off" and _band(sim).is_empty():
		sim.tour["parley"]["state"] = "over"
	if not open(sim):
		return
	var p: Dictionary = sim.tour["parley"]
	p["left"] = float(p["left"]) - dt
	var hp: float = 0.0
	for m: CombatUnit in _band(sim):
		hp += m.hp
	if float(p["left"]) <= 0.0 or hp < float(p["hp"]) - 0.01 or not _alone(sim):
		broken(sim)


## True for as long as somebody stands and listens instead of fighting. Theirs come up to where one can talk, and no nearer.
static func turn(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	if u.team == 0 and not on(sim) or u.team == 1 and (not open(sim) or u.band != int(sim.tour["parley"]["kin"])):
		return false
	var other: CombatUnit = sim._nearest(u.pos, sim.in_it(1 - u.team))
	u.target = -1
	if u.team == 1:
		u.tag = WAITS
		u.tag_left = 0.3
		if other != null and (u.pos.distance_to(other.pos) > float(table()["near"]) or not sim.bp.sees(u.pos, other.pos)):
			sim._walk(u, other.pos, dt, 1.0)
			return true
	if other != null:
		sim._face(u, other.pos)
	u.set_state("idle")
	return true


# ------------------------------------------------------------------ afterwards

## They talk to each other out there: who pays, and whose threats are empty.
static func bring_home(s: GameSession, r: Dictionary) -> void:
	if not s.raid.tour.has("parley") or str((s.raid.tour["parley"] as Dictionary).get("way", "")) == "":
		return
	var p: Dictionary = s.raid.tour["parley"]
	r["parley"] = {"way": p["way"], "taken": p["taken"], "gold": int(p["price"]) if p["way"] == "pay" and p["taken"] else 0}
	var what: String = "paid" if p["way"] == "pay" and p["taken"] else "bluffed" if p["way"] == "scare" and not p["taken"] else ""
	if what == "":
		return
	(s.parleys.get_or_add(s.raid.bp.biome_type, {}) as Dictionary)[what] = s.clock.day()
	s.say(words(what).format({"land": s.raid.bp.biome_type, "days": int(table()["fades"])}), "plain")
