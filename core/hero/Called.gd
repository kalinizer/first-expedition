class_name Called extends RefCounted
## A name the squad gives somebody after something that really happened on a floor. From the next morning it is what they are
## called, in every line that used the first name. One new one at most after a fight, and most fights give none.


static func table() -> Dictionary:
	return Tables.table("loss")["called"]


## What happened to this one that the others would name them for, or "".
static func _event(sim: CombatSimulator, u: CombatUnit) -> String:
	if u.lowest <= float(table()["low"]):
		return "nearly"
	if sim.drops.any(func(d: Dictionary) -> bool: return d.get("home", false) and int(d.get("by_body", -1)) == u.uid):
		return "carried"
	if sim.timeline.any(func(e: Dictionary) -> bool: return e["kind"] == "boss_kill" and e.get("hero", "") == u.hero.hero_id):
		return "boss"
	var best: int = 0
	var mine: int = 0
	var slew: Dictionary = sim.record.get("slew", {})
	for other: CombatUnit in sim.units:
		if other.hero != null:
			var n: int = slew.values().count(other.hero.hero_id)
			best = maxi(best, n)
			if other == u:
				mine = n
	return "most" if mine == best and mine >= int(table()["most"]) else ""


static func after(s: GameSession, r: Dictionary) -> void:
	var there: Array = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and not u.dead and (r["survivors"] as Array).has(u.hero.hero_id))
	if there.size() < 2:
		return                           # somebody else has to say it
	var taken: Dictionary = {}
	for h: HeroData in s.heroes:
		taken[h.nick] = true
		taken[h.nick_next] = true
	for f: Dictionary in s.memorial.fallen:
		taken[str(f.get("called", ""))] = true
	for u: CombatUnit in there:
		var h: HeroData = s.hero(u.hero.hero_id)
		var what: String = _event(s.raid, u)
		if h == null or h.nick != "" or h.nick_next != "" or what == "":
			continue
		var rng: DeterministicStream = DeterministicStream.derive(s.root, "LOSS", DeterministicStream.hash_text("called %s %d" % [h.hero_id, h.expeditions]))
		var free: Array = (table()["names"][what] as Array).filter(func(n: String) -> bool: return not taken.has(n))
		if free.is_empty() or not rng.chance(float(table()["chance"])):
			continue
		h.nick_next = str(rng.pick(free))       # it is talked about tonight, and by morning it has stuck
		h.nick_why = what
		return


static func dawn(s: GameSession) -> void:
	for h: HeroData in s.heroes:
		if h.nick_next == "":
			continue
		var before: String = h.given_name()
		h.nick = h.nick_next
		h.nick_next = ""
		s.say(str(table()["line"][h.nick_why]).format({"who": before, "nick": h.nick}), "bond")


static func page(h: HeroData) -> String:
	return "" if h.nick == "" else str(table()["page"][h.nick_why]).format({"who": h.hero_name.get_slice(" ", 0), "nick": h.nick})
