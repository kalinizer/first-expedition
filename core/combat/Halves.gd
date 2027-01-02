class_name Halves extends RefCounted
## Two who know each other well: one begins a sentence in a fight and the other ends it. It says something and does nothing. The luck for it is
## a stream of its own. Words: data/halves.json. What is still to be said lies in sim.mind["half"] {at, uid, text, n}.


static func table() -> Dictionary:
	return Tables.table("halves")


static func tick(sim: CombatSimulator) -> void:
	if sim.mock or sim.outcome != "":
		return
	var h: Dictionary = sim.mind.get("half", {})
	if h.has("text"):
		if sim.time < float(h["at"]):
			return
		var who: CombatUnit = sim.unit(int(h["uid"]))
		if who != null and who.active():           # or it is never ended
			sim.events.append({"t": "callout", "kind": "look", "uid": who.uid, "text": "%s: %s" % [who.label, h["text"]]})
		sim.mind["half"] = {"at": INF, "n": int(h["n"])}
		return
	var t: Dictionary = table()
	if h.is_empty():
		sim.mind["half"] = {"at": float(t["first"]), "n": 0}
		return
	if sim.time < float(h["at"]):
		return
	h["n"] = int(h["n"]) + 1
	h["at"] = sim.time + float(t["every"])
	var rng: DeterministicStream = DeterministicStream.derive(sim.body_seed, "half", int(h["n"]))
	if not rng.chance(float(t["chance"])):
		return
	for a: CombatUnit in sim.in_it(0):
		if a.hero == null or a.panic > 0.0:
			continue
		var close: Array[String] = sim.bonds.bonded_partners(a.hero.hero_id)
		for b: CombatUnit in sim.in_it(0):
			if b == a or b.hero == null or b.panic > 0.0 or not close.has(b.hero.hero_id) or b.pos.distance_to(a.pos) > float(t["near"]):
				continue
			var line: Array = rng.pick(t["all"])
			sim.events.append({"t": "callout", "kind": "look", "uid": a.uid, "text": "%s: %s" % [a.label, line[0]]})
			sim.mind["half"] = {"at": sim.time + float(t["after"]), "uid": b.uid, "text": line[1], "n": h["n"]}
			return
