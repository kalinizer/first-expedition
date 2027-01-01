class_name Aftermath extends RefCounted
## What a fight says about itself afterwards: why somebody died, what decided it, which warnings went unheard and which
## order came too late. It writes into CombatSimulator.record while the fight runs and only reads it back. Nothing in the
## fight reads the record, and nothing here uses chance, so none of it can change how a fight comes out.

## Warnings that name a person, and so want an order that reaches that person.
const ABOUT_SOMEBODY: Array[String] = ["low", "winded", "weapon", "cold"]
## And those that only the way home answers.
const WANTS_THE_DOOR: Array[String] = ["dead", "losing", "late"]


## Orders that are for everybody at once, and so carry no names.
const TO_ALL: Array[String] = ["evac", "shift", "hold"]


static func rules() -> Dictionary:
	return Tables.table("aftermath")


static func _list(sim: CombatSimulator, key: String) -> Array:
	return sim.record.get_or_add(key, [])


# ------------------------------------------------------------------ written down while it happens

## Every order the Master gives, see Rewatch.note. uids are added by the order that knows whom it reached.
static func order(sim: CombatSimulator, what: String) -> void:
	_list(sim, "orders").append({"at": sim.time, "what": what, "uids": [], "refused": []})


static func reached(sim: CombatSimulator, uids: Array, refused: Array = []) -> void:
	var last: Dictionary = _list(sim, "orders").back()
	last["uids"] = uids.duplicate()
	last["refused"] = refused.duplicate()


static func _meant(o: Dictionary, uid: int) -> bool:
	return o["what"] in TO_ALL or (o["uids"] as Array).has(uid)


static func warned(sim: CombatSimulator, kind: String, line: String, uid: int) -> void:
	var about: CombatUnit = sim.unit(uid)           # named now: somebody dragged off is taken off the field's list later
	_list(sim, "warnings").append({"at": sim.time, "kind": kind, "line": line, "uid": uid, "hero": about.hero.hero_id if about != null and about.hero != null else ""})


## When the fairy last called each thing out, read back from what was written down. Without it she would speak again at
## once after a reload, and a reloaded fight would end with another report than the one never stopped.
static func last_warned(sim: CombatSimulator) -> Dictionary:
	var out: Dictionary = {}
	for w: Dictionary in sim.record.get("warnings", []):
		out[w["kind"]] = float(w["at"])
	return out


## Whoever is badly hurt, since when, and whether there was ever the energy to do something about it. Twice a second.
static func watch(sim: CombatSimulator) -> void:
	var peril: Dictionary = sim.record.get_or_add("peril", {})
	for u: CombatUnit in sim.in_it(0):
		var key: String = str(u.uid)
		if u.ratio() >= float(rules()["low"]):
			peril.erase(key)
			continue
		var row: Dictionary = peril.get_or_add(key, {"at": sim.time, "could": false})
		row["could"] = row["could"] or sim.order_problem() == ""


## An arrow drawn from where somebody has just died, or a flare put on them, with nobody living closer.
static func too_late(sim: CombatSimulator, at: Vector2, reach: float) -> String:
	var nearest: float = reach
	for u: CombatUnit in sim.in_it(0):
		nearest = minf(nearest, u.pos.distance_to(at))
	var out: String = ""
	for f: Dictionary in sim.record.get("fell", []):
		if sim.time - float(f["at"]) <= float(rules()["late"]) and at.distance_to(f["pos"]) <= nearest:
			out = f["name"]
	if out != "":
		sim.events.append({"t": "late", "line": str(rules()["late_line"]).format({"who": out})})
	return out


## Somebody has just fallen. Writes what hit them and what could have saved them into their death.
static func fell(sim: CombatSimulator, u: CombatUnit, death: Dictionary) -> void:
	death["hit"] = _hit(sim, u, death)
	death["save"] = _saved(sim, u, death)
	_list(sim, "fell").append({"uid": u.uid, "name": u.label, "at": sim.time, "pos": u.pos})


# ------------------------------------------------------------------ why did they die

static func _hit(sim: CombatSimulator, u: CombatUnit, death: Dictionary) -> String:
	var t: Dictionary = rules()["hit"]
	var killer: String = str(death["killer"])
	if killer == "the closing portal":
		return str(t["portal"]).format({"who": u.label})
	var by: String = killer
	if int(death.get("by", -1)) >= 0:
		var foe: CombatUnit = sim.unit(int(death["by"]))
		by = killer if foe.boss else Tables.a_or_an(killer)            # a boss has a name of his own
	by = by.left(1).to_upper() + by.substr(1)
	var part: String = str((rules()["parts"] as Dictionary).get(str(death.get("part", "")), ""))
	var line: String = "ground" if int(death.get("by", -1)) < 0 else "blow" if part != "" else "plain"
	return str(t[line]).format({"by": by, "who": u.label, "part": part})


## Only what the record holds. The first of these that is true, and if none is, it says so.
static func _saved(sim: CombatSimulator, u: CombatUnit, death: Dictionary) -> String:
	var t: Dictionary = rules()["save"]
	if str(death["killer"]) == "the closing portal":
		return str(t["paces"]).format({"n": maxi(1, roundi(u.pos.distance_to(sim.ctl.portal)))})
	var now: float = sim.time
	var can: bool = sim.order_problem() == ""
	if int(death.get("by", -1)) < 0 and can and str(death["killer"]) in ["the acid", "the magma", "the fire"]:
		return str(t["ground"])
	var given: Array = sim.record.get("orders", []).filter(func(o: Dictionary) -> bool: return _meant(o, u.uid))
	var marked: float = float(death.get("marked", 0.0))
	if marked > 0.0 and not given.any(func(o: Dictionary) -> bool: return float(o["at"]) >= now - marked):
		return str(t["marked"]).format({"n": "%.1f" % marked})
	if u.panic > 0.0 and sim.ctl.flare_cd <= 0.0 and not sim.ctl.evac_called and sim.ctl.ce >= InterferenceController.FLARE_COST:
		return str(t["panic"])
	if not given.is_empty() and now - float(given.back()["at"]) <= float(rules()["late"]):
		return str(t["late"])
	var peril: Dictionary = (sim.record.get("peril", {}) as Dictionary).get(str(u.uid), {})
	if not peril.is_empty() and now - float(peril["at"]) >= float(rules()["peril_worth_saying"]):
		var since: float = float(peril["at"])
		var n: Dictionary = {"n": roundi(now - since)}
		var tried: Array = sim.record.get("orders", []).filter(func(o: Dictionary) -> bool: return float(o["at"]) >= since)
		if tried.any(func(o: Dictionary) -> bool: return (o["refused"] as Array).has(u.uid)):
			return str(t["refused"]).format(n)
		if bool(peril["could"]) and not tried.any(func(o: Dictionary) -> bool: return _meant(o, u.uid)):
			return str(t["no_order"]).format(n)
		if sim.ctl.can_retreat() and not sim.mock:
			return str(t["no_door"]).format(n)
	return str(t["one_blow" if float(death.get("was", 0.0)) >= 0.9 else "nothing"])


# ------------------------------------------------------------------ what decided it

## One sentence out of the figures of this fight. With only one kind of enemy, "most of the harm came from it" says nothing.
static func decided(sim: CombatSimulator) -> String:
	var t: Dictionary = rules()["decided"]
	var deaths: Array = sim.timeline.filter(func(e: Dictionary) -> bool: return e["kind"] == "death")
	var met: int = 0
	var slain: int = 0
	var all: float = 0.0
	var best: CombatUnit = null
	for u: CombatUnit in sim.units:
		if u.team == 1:
			met += 1
			slain += int(u.dead)
		else:
			all += u.damage_dealt
			if best == null or u.damage_dealt > best.damage_dealt:
				best = u
	if sim.outcome == "clear" and deaths.is_empty():
		if sim.bp.mission_mode == "Survival":
			return str(t["held"]).format({"at": _clock(sim.time)})
		var share: float = best.damage_dealt / maxf(1.0, all) if best != null else 0.0
		return str(t["one" if share >= float(rules()["share_of_damage"]) else "spread"]).format({"who": best.label if best != null else "", "p": roundi(share * 100.0)})
	if not deaths.is_empty():
		var harm: Dictionary = sim.record.get("harm", {})
		var taken: float = 0.0
		var worst: String = ""
		for who: String in harm:
			taken += float(harm[who])
			if worst == "" or float(harm[who]) > float(harm[worst]):
				worst = who
		if harm.size() > 1 and float(harm[worst]) / taken >= float(rules()["share_of_harm"]):
			return str(t["harm"]).format({"foe": worst, "p": roundi(float(harm[worst]) / taken * 100.0)})
		if deaths.size() > 1:
			return str(t["fell"]).format({"who": deaths[0]["name"], "at": _clock(float(deaths[0]["at"])), "n": deaths.size() - 1})
	if sim.outcome == "evacuated":
		return str(t["left"]).format({"at": _clock(sim.time), "n": met - slain, "m": met})
	return str(t["count"]).format({"n": deaths.size(), "k": slain, "m": met})


static func _clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


# ------------------------------------------------------------------ what was missed

## Warnings no order answered, the ones that something followed first. Rows of {at, line}.
static func missed(sim: CombatSimulator) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var deaths: Array = sim.timeline.filter(func(e: Dictionary) -> bool: return e["kind"] == "death")
	var t: Dictionary = rules()["missed"]
	for w: Dictionary in sim.record.get("warnings", []):
		if _answered(sim, w):
			continue
		var after: Array = deaths.filter(func(e: Dictionary) -> bool: return float(e["at"]) >= float(w["at"]) and float(e["at"]) - float(w["at"]) <= float(rules()["followed"]))
		var tail: String = ""
		if int(w["uid"]) >= 0:
			for e: Dictionary in after:
				if e["hero"] == w["hero"]:
					tail = str(t["then"]).format({"who": e["name"], "n": maxi(1, roundi(float(e["at"]) - float(w["at"])))})
		elif not after.is_empty():
			tail = str(t["more"]).format({"n": after.size()})
		rows.append({"at": float(w["at"]), "line": str(w["line"]) + tail, "followed": tail != ""})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["followed"] if a["followed"] != b["followed"] else float(a["at"]) < float(b["at"]))
	rows = rows.slice(0, int(rules()["missed_most"]))
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) < float(b["at"]))
	return rows


static func _answered(sim: CombatSimulator, w: Dictionary) -> bool:
	var kind: String = w["kind"]
	for o: Dictionary in sim.record.get("orders", []):
		var since: float = float(o["at"]) - float(w["at"])
		if since < 0.0 or since > float(rules()["answer"]):
			continue
		if o["what"] == "evac":
			return true
		if kind in WANTS_THE_DOOR:
			continue
		if kind in ABOUT_SOMEBODY:
			if (o["uids"] as Array).has(int(w["uid"])):
				return true
		elif kind == "panic":
			if o["what"] == "flare":
				return true
		else:
			return true
	return false
