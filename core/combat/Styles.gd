class_name Styles extends RefCounted
## What a way of fighting does besides hurting. A throw throws, a sweep takes the feet away, a spear keeps somebody at the length of a spear, two
## blades catch one. It goes by the weapon and by the blow that is seen (Strings), never by what somebody wears. Every chance is drawn from a
## stream of its own, as in Mishaps, so that none of it moves anybody else's luck. Numbers: data/styles.json.
## What is going on is kept in special_cd, and who has seen how many blows of whom in sim.mind["counted"]; both are saved with the fight.

static var on: bool = true            # a test turns it off to compare


static func table() -> Dictionary:
	return Tables.table("styles")


static func _chance(sim: CombatSimulator, tag: String, who: int, p: float) -> bool:
	return DeterministicStream.derive(sim.body_seed, "style_" + tag, sim.ticks * 512 + who).chance(p)


static func _can_move(t: CombatUnit) -> bool:
	return t.active() and not t.boss and t.elite == "" and t.speed > 0.0


## How much more of a shield this blow takes.
static func against_guard(u: CombatUnit) -> float:
	return float((table()["blows"] as Dictionary).get(u.blow, {}).get("guard", 1.0)) if on else 1.0


## After a blow of ours has landed.
static func landed(sim: CombatSimulator, u: CombatUnit, t: CombatUnit) -> void:
	if not on or u.hero == null or u.style != "melee" or not t.active():
		return
	var does: Dictionary = (table()["blows"] as Dictionary).get(u.blow, {})
	if does.is_empty() or not _can_move(t):
		return
	if does.has("wait") and t.windup < 0.0:
		t.cooldown += float(does["wait"])
	if float(t.special_cd.get("styled", 0.0)) > 0.0:
		return
	if does.has("push") and push(sim, u, t, float(does["push"])):
		t.special_cd["styled"] = float(table()["each"])
		sim.events.append({"t": "pushed", "uid": t.uid, "by": u.uid, "far": does["push"]})
	elif does.has("trip") and _chance(sim, "trip", t.uid, float(does["trip"]) * (1.0 if t.footing < 70.0 else 1.0 / float(table()["trip"]["steady"]))):
		t.special_cd["styled"] = float(table()["each"])
		t.stagger = maxf(t.stagger, float(table()["trip"]["seconds"]))
		t.windup = -1.0
		sim.events.append({"t": "tripped", "uid": t.uid, "by": u.uid})


## Away from whoever did it, as far as there is room. Nobody is pushed through a wall or into a fire.
static func push(sim: CombatSimulator, u: CombatUnit, t: CombatUnit, far: float) -> bool:
	var way: Vector2 = u.pos.direction_to(t.pos)
	var before: Vector2 = t.pos
	var goal: Vector2 = (t.pos + way * far).clamp(Vector2(0.8, 0.8), sim.bp.size - Vector2(0.8, 0.8))
	if way == Vector2.ZERO or not sim.burning(goal).is_empty() or not sim.bp.together(before, goal):
		return false
	t.pos = goal
	sim._keep_inside(t, before)
	return t.pos.distance_to(before) > 0.05


## Two blades catch one: nothing of the blow is left, and whoever swung stands open. True when it happened.
static func catches(sim: CombatSimulator, t: CombatUnit, by: CombatUnit, heavy: bool) -> bool:
	var r: Dictionary = table()["catch"]
	if not on or heavy or t.hero == null or by.boss or by.style != "melee" or t.stagger > 0.0 or t.panic > 0.0 or t.winded or float(t.special_cd.get("caught_one", 0.0)) > 0.0 \
			or not (r["kinds"] as Array).has(CombatSimulator.hand_kind(t)) or t.facing.dot(t.pos.direction_to(by.pos)) < 0.25 or not _chance(sim, "catch", t.uid, float(r["chance"])):
		return false
	t.special_cd["caught_one"] = float(r["each"])
	by.special_cd["open"] = float(r["open"])
	by.windup = -1.0
	sim.events.append({"t": "crossed", "uid": t.uid, "by": by.uid, "from": Anatomy.way_from(by, t)})
	_say(sim, t, "catch")
	return true


## Somebody who has done this for long sees the third one coming, from the same hand. True when they are not there any more.
static func sees_third(sim: CombatSimulator, t: CombatUnit, by: CombatUnit, heavy: bool) -> bool:
	var r: Dictionary = table()["third"]
	if not on or heavy or t.hero == null or by.boss or by.style != "melee" or t.hero.skill_level(t.hero.main_skill()) < int(r["level"]):
		return false
	var seen: Dictionary = sim.mind.get_or_add("counted", {})
	var key: String = "%d:%d" % [t.uid, by.uid]
	seen[key] = int(seen.get(key, 0)) + 1
	if seen[key] % int(r["every"]) != 0 or t.panic > 0.0 or t.stagger > 0.0 or not _chance(sim, "third", t.uid, float(r["chance"])):
		return false
	sim.events.append({"t": "dodge", "uid": t.uid, "by": by.uid})
	Mishaps.overreaches(sim, by)
	if seen[key] == int(r["every"]):
		_say(sim, t, "third")
	return true


## What is left of a blow for somebody whose side is looked after: by one who fights as they do and knows where it is open, or by the only
## other one still standing.
static func covered(sim: CombatSimulator, t: CombatUnit, by: CombatUnit) -> float:
	if not on or t.hero == null or by.style != "melee" or t.panic > 0.0:
		return 1.0
	var us: Array[CombatUnit] = sim.in_it(0)
	var backs: Dictionary = table()["backs"]
	if us.size() == 2 and sim.in_it(1).size() >= int(backs["foes"]):
		var other: CombatUnit = us[0] if us[1] == t else us[1]
		if _steady(other) and other.pos.distance_to(t.pos) <= float(backs["within"]) and not CombatSimulator._estranged(t, other):
			if float(t.special_cd.get("backed", 0.0)) <= 0.0:
				sim.events.append({"t": "backs", "uid": t.uid, "with": other.uid})
				_say(sim, t, "backs")
				other.special_cd["backed"] = float(backs["each"])
			t.special_cd["backed"] = float(backs["each"])
			return float(backs["taken"])
	var same: Dictionary = table()["same"]
	if t.facing.dot(t.pos.direction_to(by.pos)) <= 0.0:          # the side they do not see
		var kind: String = CombatSimulator.hand_kind(t)
		for a: CombatUnit in us:
			if a != t and kind != "none" and _steady(a) and CombatSimulator.hand_kind(a) == kind and a.pos.distance_to(t.pos) <= float(same["within"]) and not CombatSimulator._estranged(a, t):
				return float(same["taken"])
	return 1.0


static func _steady(a: CombatUnit) -> bool:
	return a.panic <= 0.0 and a.stagger <= 0.0 and not a.hidden and not a.winded


## The blade is caught in a shield and the shield is right there: a boot against it.
static func kicks_free(sim: CombatSimulator, u: CombatUnit, holder: CombatUnit) -> void:
	var r: Dictionary = table()["kick"]
	if not on or u.hero == null or holder.boss or not _chance(sim, "kick", u.uid, float(r["chance"])) or not push(sim, u, holder, float(r["push"])):
		return
	u.special_cd["stuck"] = float(r["left"])
	sim.events.append({"t": "kicked", "uid": holder.uid, "by": u.uid})


static func _say(sim: CombatSimulator, u: CombatUnit, what: String) -> void:
	var words: Array = table()["says"][what]
	sim.events.append({"t": "callout", "kind": "look", "uid": u.uid, "text": str(words[posmod(sim.ticks + u.uid, words.size())]).format({"a": u.label})})
