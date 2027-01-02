class_name BossMemory extends RefCounted
## What a chieftain keeps from a fight it lived through: who hurt it most, how often you have met, and a wound that takes days to close.
## Its floor already learns how you fight (Folk). This is about persons. It goes for whoever hurt it, a few metres' worth, so a shield
## still stands in its way; and whoever comes back soon meets it hurt. When it dies, its memory dies with it. The floor's page says all of
## it beforehand. Numbers and words: data/mechanics.json, "boss_memory".
##   GameSession.bosses       floor -> {kind, name, met, by, by_id, lost, day}
##   CombatSimulator.mind["knows"]  {by, by_id, met, scar, uid}, for the fight


static func table() -> Dictionary:
	return Tables.table("mechanics")["boss_memory"]


static func _row(s: GameSession, floor_num: int) -> Dictionary:
	return s.bosses.get(str(floor_num), {})


## The share of its strength it is still missing.
static func scar(s: GameSession, floor_num: int) -> float:
	var row: Dictionary = _row(s, floor_num)
	if row.is_empty():
		return 0.0
	return clampf(float(row["lost"]) * float(table()["keeps"]) - (s.clock.day() - int(row["day"])) * float(table()["heals"]), 0.0, float(table()["most"]))


static func dawn(s: GameSession) -> void:
	for f: String in s.bosses.keys():
		if s.clock.day() - int(s.bosses[f]["day"]) > int(table()["days"]):
			s.bosses.erase(f)


static func line(s: GameSession, floor_num: int, mission: String) -> String:
	var row: Dictionary = _row(s, floor_num)
	if row.is_empty() or mission != "":
		return ""
	var out: String = str(table()["text"]["times" if int(row["met"]) > 1 else "once"]).format(row)
	if s.hero(row["by_id"]) != null:
		out += " " + str(table()["text"]["wants"]).format(row)
	if scar(s, floor_num) >= 0.02:
		out += " " + str(table()["text"]["hurt"]).format({"share": roundi(scar(s, floor_num) * 100.0)})
	if not (row.get("broken", {}) as Dictionary).is_empty():
		out += " " + str(table()["text"]["broken"]).format({"what": " and ".join((row["broken"] as Dictionary).values()).to_lower()})
	return out


# ------------------------------------------------------------------ in the fight

static func wait_for(s: GameSession, mission: String) -> void:
	var floor_num: int = s.raid.bp.floor_number
	var row: Dictionary = _row(s, floor_num)
	if row.is_empty() or mission != "":
		return
	s.raid.mind["knows"] = {"kind": row["kind"], "by": row["by"], "by_id": row["by_id"] if s.raid_squad.has(row["by_id"]) else "", "met": row["met"], "scar": scar(s, floor_num), "uid": -1, "broken": (row.get("broken", {}) as Dictionary).keys()}
	for m: CombatUnit in s.raid.units:          # on some floors it is there from the start
		if m.boss and m.team == 1:
			enter(s.raid, m)


static func enter(sim: CombatSimulator, m: CombatUnit) -> void:
	var b: Dictionary = sim.mind.get("knows", {})
	if b.is_empty() or int(b["uid"]) >= 0 or b["kind"] != m.kind:
		return
	b["uid"] = m.uid
	m.hp *= 1.0 - float(b["scar"])
	for p: Dictionary in sim.boss_parts:          # what was broken last time has not grown back
		if (b.get("broken", []) as Array).has(p["id"]):
			p["hp"] = 0.0
			p["broken"] = true
			m.power *= float((p["effect"] as Dictionary).get("power", 1.0))
	if b["by_id"] != "":
		sim.events.append({"t": "boss_knows", "uid": m.uid, "by": b["by"]})
		sim.timeline.append({"at": sim.time, "kind": "boss_knows", "name": m.label, "with": b["by"]})


## Metres nearer somebody seems to it because it has not forgotten them.
static func pull(sim: CombatSimulator, u: CombatUnit, h: CombatUnit) -> float:
	if not u.boss or not sim.mind.has("knows") or h.hero == null:
		return 0.0
	var b: Dictionary = sim.mind["knows"]
	return float(table()["pull"]) if int(b["uid"]) == u.uid and h.hero.hero_id == b["by_id"] else 0.0


# ------------------------------------------------------------------ afterwards

static func after(s: GameSession) -> void:
	var f: String = str(s.raid.bp.floor_number)
	for m: CombatUnit in s.raid.units:
		if not m.boss or m.team != 1:
			continue
		if m.dead:
			if s.bosses.has(f):
				ReverseHeavenQuest.advance(s, "boss")
			s.bosses.erase(f)
			return
		var worst: CombatUnit = null
		for u: CombatUnit in s.raid.units:
			if u.team == 0 and u.hero != null and Lived.count(u, "harm", Ways.BOSS) > (Lived.count(worst, "harm", Ways.BOSS) if worst != null else 0.0):
				worst = u
		if worst == null:
			return                               # nobody laid a hand on it: nothing to remember
		var was: Dictionary = s.bosses.get(f, {})
		var broken: Dictionary = {}
		for p: Dictionary in s.raid.boss_parts:       # a shield can be picked up again, an arm cannot
			if p["broken"] and p["hit"] != "guard":
				broken[p["id"]] = p["name"]
		s.bosses[f] = {"kind": m.kind, "name": m.label, "met": int(was.get("met", 0)) + 1, "by": worst.hero.given_name(), "by_id": worst.hero.hero_id,
			"lost": 1.0 - m.ratio(), "day": s.clock.day(), "broken": broken}
		return
