class_name Mercy extends RefCounted
## The order to hold back: blows are pulled, and whoever is badly hurt may give up and go. See data/mercy.json.
## CombatSimulator asks. What there is to keep lies in sim.mercy: {on, spared, word}.


static func rules() -> Dictionary:
	return Tables.table("mercy")


static func on(sim: CombatSimulator) -> bool:
	return bool(sim.mercy.get("on", false))


static func spared(sim: CombatSimulator) -> int:
	return int(sim.mercy.get("spared", 0))


## "" when the order can be given now, otherwise why not.
static func problem(sim: CombatSimulator) -> String:
	if sim.outcome != "" or sim.ctl.evac_called:
		return "Too late for that"
	if sim.mock_side == "monsters":
		return "Painted goblins do not hold back"
	if not sim.night.is_empty():
		return "Not in the dark. One shout is enough"
	return "" if sim.ctl.ce >= float(rules()["energy"]) else "Not enough Command Energy"


static func order(sim: CombatSimulator, hold: bool) -> Dictionary:
	if hold == on(sim):
		return {"ok": true, "reason": "", "line": ""}
	if problem(sim) != "":
		return {"ok": false, "reason": problem(sim)}
	Rewatch.note(sim, "hold", [hold])
	sim.ctl.spend(float(rules()["energy"]))
	sim.mercy["on"] = hold
	var deaf: PackedStringArray = []
	for u: CombatUnit in sim.in_it(0):
		if not listens(u):
			deaf.append(u.label)
	var text: Dictionary = rules()["text"]
	return {"ok": true, "reason": "", "line": text["off"] if not hold else text["on"] if deaf.is_empty() else str(text["deaf"]).format({"names": " and ".join(deaf)})}


static func listens(u: CombatUnit) -> bool:
	return not (rules()["deaf"] as Array).any(func(t: String) -> bool: return u.hero.has_trait(t))


static func blow(sim: CombatSimulator, u: CombatUnit) -> float:
	return float(rules()["blow"]) if on(sim) and listens(u) else 1.0


## Whom somebody still goes for: not those who are already on their way out.
static func foes(sim: CombatSimulator, u: CombatUnit) -> Array[CombatUnit]:
	var all: Array[CombatUnit] = sim.in_sight()
	if (not on(sim) or not listens(u)) and not Vows.lets_be(sim, u):
		return all
	return all.filter(func(m: CombatUnit) -> bool: return not m.special_cd.has("leaving"))


## Whether a blow that would have killed lets them go instead.
static func spares(sim: CombatSimulator, t: CombatUnit, by: CombatUnit) -> bool:
	if t.boss or cold(t) or by == null or by.hero == null or (not on(sim) or not listens(by)) and not (t.special_cd.has("leaving") and Vows.lets_be(sim, by)):
		return false
	_let_go(sim, t)
	return true


static func tick(sim: CombatSimulator) -> void:
	if not on(sim):
		return
	for m: CombatUnit in sim.in_it(1):
		if not m.boss and not cold(m) and m.ratio() < float(rules()["yields"]) and not m.special_cd.has("leaving"):
			_let_go(sim, m)


static func _let_go(sim: CombatSimulator, t: CombatUnit) -> void:
	t.hp = maxf(t.hp, 1.0)
	t.bleed = 0.0
	if not t.special_cd.has("leaving"):
		WarBand._go(sim, t)
	if t.special_cd.has("spared"):
		return
	t.special_cd["spared"] = 0.0
	sim.mercy["spared"] = spared(sim) + 1
	for u: CombatUnit in sim.in_it(0):
		for trait_name: String in rules()["kind"]:
			if u.hero.has_trait(trait_name):
				u.hero.add_stress(float(rules()["kind"][trait_name]))


# ------------------------------------------------------------------ the next time

## Whoever was let go remembers it, once.
static func remember(s: GameSession, stream: DeterministicStream) -> void:
	var floor_num: String = str(s.raid.bp.floor_number)
	if int(s.spared.get(floor_num, 0)) < int(rules()["from"]) or s.raid.bp.mission != "":
		return
	s.spared.erase(floor_num)
	s.raid.mercy["word"] = "warned" if stream.chance(float(rules()["warned"])) else "grudge"
	s.say(str(rules()["text"][s.raid.mercy["word"]]), "good" if s.raid.mercy["word"] == "warned" else "bad")


## Kept for the next visit, and told at home.
static func bring_home(s: GameSession, r: Dictionary) -> void:
	var n: int = spared(s.raid)
	if n == 0:
		return
	r["spared"] = n
	var floor_num: String = str(s.raid.bp.floor_number)
	if not SideDoors.is_door(s.raid.bp.floor_number):
		s.spared[floor_num] = int(s.spared.get(floor_num, 0)) + n
	r["timeline"].append({"at": s.raid.time, "kind": "spared", "n": n})
	s.say(str(rules()["text"]["home_one" if n == 1 else "home"]).format({"n": n}))


static func warned(sim: CombatSimulator) -> bool:
	return sim.mercy.get("word", "") == "warned"


## A band as it really turns up: one short after a good word, one more after a bad one.
static func who_comes(sim: CombatSimulator, band: Array) -> Array:
	if sim.next_wave != sim.bp.enemy_squad_definitions.size() - 1 or not sim.mercy.has("word") or band.is_empty():
		return band
	var plain: Array = band.filter(func(m: Dictionary) -> bool: return not m.has("elite"))
	if plain.is_empty():
		return band
	var one: Dictionary = plain[-1]
	if warned(sim):
		return band.filter(func(m: Dictionary) -> bool: return not is_same(m, one)) if band.size() > 1 else band
	return band + [{"kind": one["kind"], "at": (one["at"] as Vector2) + Vector2(0.0, 1.0 if (one["at"] as Vector2).y < sim.bp.size.y * 0.5 else -1.0)}]


## The drowned are past giving up, and there is nothing left to spare.
static func cold(u: CombatUnit) -> bool:
	return bool(MonsterFactory.row(u.kind).get("drowned", false))
