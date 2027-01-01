class_name Aftermath extends RefCounted
## What a fight says about itself afterwards: why somebody died, what decided it, which warnings went unheard and which
## order came too late. It writes into CombatSimulator.record while the fight runs and only reads it back. Nothing in the
## fight reads the record, and nothing here uses chance, so none of it can change how a fight comes out.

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
