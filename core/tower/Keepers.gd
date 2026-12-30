class_name Keepers extends RefCounted
## What the truth of a world does to the Tower. Whoever lied about its end pays people to stand on some of the floors: a name, always on
## the same floors of an account, instead of others who are as dangerous together. Each has a page of it on them. And some of the elites
## carry the mark of how the world ended. Words and numbers in data/saga.json, "keepers" and "marks".
## GameSession.saga.kept: floor -> day it was won. CombatSimulator.keeper: {uid, kind, name, killer}.


static func table() -> Dictionary:
	return Saga.table()["keepers"]


static func _kinds(floor_num: int) -> Array[String]:
	var row: Dictionary = (Tables.table("floors_1_20")["floors"] as Dictionary).get(str(floor_num), {})
	var out: Array[String] = []
	if row.get("mode", "Boss") == "Boss":
		return out
	for w: Dictionary in row["waves"]:
		for band: Array in w.get("any", [w.get("spawn", [])]):
			for pair: Array in band:
				if (table()["kinds"] as Array).has(pair[0]) and not out.has(pair[0]):
					out.append(pair[0])
	return out


## floor -> {kind, name}, from the seed alone. So many in every ten floors.
static func plan(root: int, w: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var used: Dictionary = {}
	for ten: int in ceili(TowerGenerator.top_floor() / 10.0):
		var rng: DeterministicStream = DeterministicStream.derive(root, "SAGA", 1000 + ten)
		var fit: Array = range(maxi(int(table()["from_floor"]), ten * 10 + 1), ten * 10 + 11).filter(func(f: int) -> bool: return not _kinds(f).is_empty())
		for f: int in rng.shuffled(fit).slice(0, int(table()["in_ten"])):
			var name: String = Saga._person(w, rng.pick(w["towns"]), rng)
			while used.has(name):
				name = Saga._person(w, rng.pick(w["towns"]), rng)
			used[name] = true
			out[f] = {"kind": rng.pick(_kinds(f)), "name": name}
	return out


static func kept(s: GameSession) -> Dictionary:
	return s.saga.get("kept", {})


## Who stands there now, or {}. Once the truth has been said aloud there is nothing left to be paid for.
static func on(s: GameSession, floor_num: int, mission: String = "") -> Dictionary:
	if not s.one_world or not s.tower_air or mission != "" or kept(s).has(str(floor_num)) or _aloud(s):
		return {}
	return (Saga.of(s)["keepers"] as Dictionary).get(floor_num, {})


## Whether the long story ended in front of everybody.
static func _aloud(s: GameSession) -> bool:
	var chose: int = int(Saga.state(s, Saga.MAIN).get("chose", -1))
	return bool(Saga.state(s, Saga.MAIN).get("whole", false)) or Lore.unpaid(s) or chose >= 0 and bool(Saga.of(s)["stories"][Saga.MAIN]["ends"][chose].get("aloud", false))


## Said once, on the morning it was answered.
static func told(s: GameSession) -> void:
	if _aloud(s) and (Saga.of(s)["keepers"] as Dictionary).keys().any(func(f: int) -> bool: return not kept(s).has(str(f))):
		s.say(str(table()["gone"]), "good")


static func line(s: GameSession, floor_num: int, mission: String) -> String:
	var k: Dictionary = on(s, floor_num, mission)
	# By name only once it has come out who pays, in the long story or on the pay sheet
	var open: bool = kept(s).size() >= 3 or int(Saga.state(s, Saga.MAIN).get("at", 0)) >= 3
	return "" if k.is_empty() else str(table()["line" if open else "line_before"]).format({"name": k["name"], "liar": Saga.of(s)["truth"]["liar"]})


# ------------------------------------------------------------------ in the fight

## Not beside somebody who is there for one of yours: one story at a time.
static func wait_for(s: GameSession, mission: String) -> void:
	var k: Dictionary = on(s, s.raid.bp.floor_number, mission)
	if not k.is_empty() and s.raid.hunter.is_empty() and s.raid.grudge.is_empty() and s.raid.guest.is_empty() and s.raid.keeper.is_empty():
		s.raid.keeper = {"uid": -1, "kind": k["kind"], "name": k["name"], "killer": ""}


static func due(sim: CombatSimulator) -> bool:
	return int(sim.keeper.get("uid", 0)) == -1


static func enter(sim: CombatSimulator, at: Vector2) -> void:
	var m: CombatUnit = sim._spawn(sim.keeper["kind"], (at + Vector2(0.9, -1.2)).clamp(Vector2(1, 1), sim.bp.size - Vector2(1, 1)), str(table()["elite"]))
	m.label = sim.keeper["name"]
	sim.keeper["uid"] = m.uid
	sim.events.append({"t": "keeper", "uid": m.uid})
	sim.timeline.append({"at": sim.time, "kind": "keeper", "name": m.label})


static func fell(sim: CombatSimulator, m: CombatUnit, by: CombatUnit) -> void:
	if m.uid == int(sim.keeper.get("uid", -1)):
		sim.keeper["killer"] = by.hero.hero_id if by != null and by.hero != null else ""


## Dead or let go, the page stays here, if anybody came home with it.
static func after(s: GameSession, r: Dictionary) -> void:
	if s.raid.keeper.has("errand"):
		return                             # somebody else, see Errands.after
	if int(s.raid.keeper.get("uid", -1)) < 0 or (r["survivors"] as Array).is_empty() or s.raid.outcome != "clear":
		return
	var m: CombatUnit = s.raid.unit(int(s.raid.keeper["uid"]))
	if m == null or not (m.dead or m.gone):
		return
	var all: Dictionary = kept(s)
	var pages: Array = table()["pages"]
	var v: Dictionary = (Saga.of(s)["truth"] as Dictionary).merged({"keeper": m.label, "floor": s.raid.bp.floor_number}, true)
	var page: String = str(pages[mini(all.size(), pages.size() - 1)]).format(v)
	if s.lived:
		page = str(Lore.guards(s, s.raid.bp.floor_number)["proof"])
		if not m.dead:
			Lore.ran(s, m.label, m.kind)
	all[str(s.raid.bp.floor_number)] = {"day": s.clock.day(), "who": m.label, "text": page}
	s.saga["kept"] = all
	s.citadel.gems += int(table()["gems"])
	var by: HeroData = s.hero(str(s.raid.keeper["killer"]))
	s.say("%s %s" % [str(table()["won" if m.dead else "let_go"]).format({"name": m.label, "by": by.given_name() if by != null else "Somebody"}), page], "good")
	if s.lived:
		Lore.prove(s, Lore.guards(s, s.raid.bp.floor_number)["n"], r)


# ------------------------------------------------------------------ the mark

static func marks() -> Dictionary:
	var out: Dictionary = {}
	for end: String in Saga.table()["marks"]:
		out["mark_" + end] = Saga.table()["marks"][end]
	return out


## Two of the six kinds of elite are the world's own. Drawn apart, so that nothing else on a floor moves.
static func mark(b: FloorBlueprint, root: int) -> void:
	var ids: Array = DeterministicStream.derive(root, "SAGA", 900).shuffled((Tables.table("floors_1_20")["elites"] as Dictionary).keys()).slice(0, 2)
	for w: Dictionary in b.enemy_squad_definitions:
		for u: Dictionary in w["units"]:
			if ids.has(u.get("elite", "")):
				u["elite"] = "mark_" + str(OneWorld.glimpse(root)["end"])
