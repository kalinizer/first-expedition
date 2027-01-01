class_name Plea extends RefCounted
## With half the squad down, one of those left asks the Master to let the others live. It is asked once. Calling them home
## after that is remembered, and so is going on. Words: data/loss.json "plea".


static func table() -> Dictionary:
	return Tables.table("loss")["plea"]


## Somebody has just fallen.
static func fell(sim: CombatSimulator) -> void:
	if sim.mock or sim.mind.has("plea") or sim.ctl.evac_called:
		return
	var all: int = 0
	var down: int = 0
	for u: CombatUnit in sim.units:
		if u.hero != null:
			all += 1
			down += int(u.dead)
	var left: Array[CombatUnit] = sim.in_it(0)
	if all < 3 or down * 2 < all or left.is_empty():
		return
	var who: CombatUnit = left[0]
	for u: CombatUnit in left:
		if u.ratio() < who.ratio():
			who = u                           # the worst hurt is the one who says it
	var lines: Array = table()["lines"]
	var text: String = str(lines[posmod(DeterministicStream.hash_text("%s %d" % [who.hero.hero_id, sim.ticks]), lines.size())])
	sim.mind["plea"] = {"by": who.hero.hero_id, "at": sim.time, "down": down, "text": text}
	sim.events.append({"t": "callout", "kind": "plea", "uid": who.uid, "text": text})


## The fight is over.
static func after(s: GameSession, r: Dictionary) -> void:
	var p: Dictionary = s.raid.mind.get("plea", {})
	if p.is_empty():
		return
	var h: HeroData = s.hero(p["by"])
	if h == null or not (r["survivors"] as Array).has(p["by"]):
		return
	var heard: bool = s.raid.ctl.evac_called
	var more: bool = (r["dead"] as Array).size() > int(p["down"])
	if not heard and not more:
		return                               # it was over before anybody had to choose
	var row: Dictionary = table()["heard" if heard else "not"]
	h.add_loyalty(float(row["loyalty"]))
	h.add_stress(float(row["stress"]))
	s.say(str(row["line"]).format({"who": h.given_name()}), "bond" if heard else "grief")
