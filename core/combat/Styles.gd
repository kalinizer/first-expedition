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
	if not on:
		return 1.0
	var both: bool = u.hero != null and CombatSimulator.hand_kind(u) == "sword" and u.gave.has("arm_l")      # the shield arm hangs: both hands on the hilt
	return float((table()["blows"] as Dictionary).get(u.blow, {}).get("guard", 1.0)) * (float(table()["both_hands"]) if both else 1.0)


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
		t.special_cd["felled"] = float(table()["trip"]["seconds"])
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
	if not on or heavy or t.hero == null or t.special_cd.has("one_blade") or by.boss or by.style != "melee" or t.stagger > 0.0 or t.panic > 0.0 or t.winded or float(t.special_cd.get("caught_one", 0.0)) > 0.0 \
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


# ------------------------------------------------------------------ what is between them and the one they strike

## How much more a blow of ours is worth, from what has just gone on.
static func worth(sim: CombatSimulator, u: CombatUnit, t: CombatUnit) -> float:
	if not on or u.hero == null or u.style != "melee":
		return 1.0
	return _drawn(sim, u) * _counted(sim, u, t) * _on_the_ground(sim, u, t) * (float(table()["throws"]["one_hand"]) if u.special_cd.has("one_blade") else 1.0)


## Whoever has two blades may send the second one ahead, once. After that it lies there, and they have one until they have fetched it.
## True when this turn of theirs went into it. Where it lies: sim.mind["blades"] {uid: [x, y]}.
static func throws(sim: CombatSimulator, u: CombatUnit, t: CombatUnit, gap: float) -> bool:
	var r: Dictionary = table()["throws"]
	if not on or u.hero == null or u.special_cd.has("threw_one") or u.cooldown > 0.0 or gap < float(r["least"]) or gap > float(r["far"]) or u.scavenged != "" or u.hero.weapon_broken() \
			or not (r["kinds"] as Array).has(CombatSimulator.hand_kind(u)) or u.panic > 0.0 or not sim.bp.sees(u.pos, t.pos):
		return false
	u.special_cd["threw_one"] = Mishaps.EVER          # asked once in a fight, whatever the answer is
	if not _chance(sim, "throws", u.uid, float(r["chance"])):
		return false
	u.special_cd["one_blade"] = Mishaps.EVER
	u.cooldown = maxf(u.cooldown, 0.7)
	sim._face(u, t.pos)
	u.set_state("weapon_swing", true)
	sim.events.append({"t": "blade_thrown", "uid": u.uid, "to": t.uid, "from": u.pos, "at": t.pos})
	_say(sim, u, "throws")
	(sim.mind.get_or_add("blades", {}) as Dictionary)[str(u.uid)] = [t.pos.x, t.pos.y]
	sim._strike(u, t, float(r["harm"]))
	if t.active() and not t.boss:
		t.stagger = maxf(t.stagger, float(r["stagger"]))
	return true


## Back in the hand when they come past where it lies, or when it is quiet.
static func fetches(sim: CombatSimulator) -> void:
	var lie: Dictionary = sim.mind.get("blades", {})
	for key: String in lie.keys():
		var u: CombatUnit = sim.unit(int(key))
		if u == null or not u.active():
			continue
		if u.pos.distance_to(Vector2(lie[key][0], lie[key][1])) <= float(table()["throws"]["fetch"]) and u.windup < 0.0 and sim.time > 1.0 or sim.quiet > float(table()["throws"]["calm"]):
			lie.erase(key)
			u.special_cd.erase("one_blade")
			sim.events.append({"t": "blade_back", "uid": u.uid})
			_say(sim, u, "fetched")


## An ambush nobody saw: whoever has a blade at the hip draws and cuts in one movement.
static func surprised(sim: CombatSimulator) -> void:
	for u: CombatUnit in sim.in_it(0):
		if (table()["draw"]["kinds"] as Array).has(CombatSimulator.hand_kind(u)) and u.scavenged == "":
			u.special_cd["draws"] = float(table()["draw"]["within"])


static func _drawn(sim: CombatSimulator, u: CombatUnit) -> float:
	if float(u.special_cd.get("draws", 0.0)) <= 0.0:
		return 1.0
	u.special_cd["draws"] = 0.0
	sim.events.append({"t": "draws", "uid": u.uid})
	return float(table()["draw"]["worth"])


## Somebody with a head for it counts the breaths of a big one aloud, and every third blow of all of them falls together.
static func _counted(sim: CombatSimulator, u: CombatUnit, t: CombatUnit) -> float:
	var r: Dictionary = table()["breaths"]
	if not t.boss and t.elite == "":
		return 1.0
	var c: Dictionary = sim.mind.get("breaths", {})
	if c.is_empty() or int(c["of"]) != t.uid or sim.time > float(c["until"]):
		if not c.is_empty() and sim.time < float(c["until"]) + float(r["rest"]):
			return 1.0
		var near: Array = sim.in_it(0).filter(func(a: CombatUnit) -> bool: return a.target == t.uid and _steady(a) and a.pos.distance_to(t.pos) < float(r["within"]) + t.radius)
		var who: Array = near.filter(func(a: CombatUnit) -> bool: return int(a.hero.artisan_aptitudes.get("tactics", 0)) >= int(r["tactics"]))
		if near.size() < int(r["hands"]) or who.is_empty():
			return 1.0
		c = {"of": t.uid, "until": sim.time + float(r["long"]), "n": 0}
		sim.mind["breaths"] = c
		_say(sim, who[0], "breaths")
	c["n"] = int(c["n"]) + 1
	return float(r["worth"]) if int(c["n"]) % 3 == 0 else 1.0


## Nobody of a school of bare hands or of the long shaft strikes at one who lies there for his own good. Some do. The others have seen it.
static func _on_the_ground(sim: CombatSimulator, u: CombatUnit, t: CombatUnit) -> float:
	var r: Dictionary = table()["ground"]
	if float(t.special_cd.get("felled", 0.0)) <= 0.0 or not (r["breaks"] as Array).any(func(x: String) -> bool: return u.hero.has_trait(x)):
		return 1.0
	var kind: String = CombatSimulator.hand_kind(u)
	if (r["kinds"] as Array).has(kind) and not u.special_cd.has("broke_rule"):
		u.special_cd["broke_rule"] = Mishaps.EVER
		for a: CombatUnit in sim.in_it(0):
			if a != u and CombatSimulator.hand_kind(a) == kind and a.pos.distance_to(u.pos) < float(r["sees"]):
				a.hero.add_composure(-float(r["composure"]))
				_say(sim, a, "ground")
				break
	return float(r["worth"])


## One of theirs who has fought us before knows the longest blow, and is not there any more. True when the blow met nothing.
static func steps_back(sim: CombatSimulator, u: CombatUnit, t: CombatUnit) -> bool:
	var r: Dictionary = table()["knows"]
	if not on or u.hero == null or u.style != "melee" or t.boss or t.stagger > 0.0 or u.tempo < float(r["tempo"]) or not [int(sim.hunter.get("uid", 0)), int(sim.grudge.get("uid", 0))].has(t.uid) \
			or not _chance(sim, "knows", t.uid, float(r["chance"])):
		return false
	sim.events.append({"t": "dodge", "uid": t.uid, "by": u.uid})
	if not t.special_cd.has("knew"):
		t.special_cd["knew"] = Mishaps.EVER
		_say(sim, u, "knows")
	return true


## A feint. It works on those who watch the blade, which is every second one, and never twice on the same.
static func feints(sim: CombatSimulator, u: CombatUnit, t: CombatUnit) -> void:
	var r: Dictionary = table()["feint"]
	if not on or u.hero == null or not _can_move(t) or t.special_cd.has("feinted") or t.windup < 0.0 or not (r["kinds"] as Array).has(CombatSimulator.hand_kind(u)) or u.hero.skill_level(u.hero.main_skill()) < int(r["level"]) \
			or not _chance(sim, "feint", u.uid, float(r["chance"])):
		return
	t.special_cd["feinted"] = Mishaps.EVER
	if t.uid % 2 == 0:
		return                                   # watches the feet
	t.windup = -1.0
	t.special_cd["open"] = float(r["open"])
	sim.events.append({"t": "feint", "uid": u.uid, "on": t.uid})


## What a body changes by itself: the shaft of a broken spear is still a staff; with a hurt arm the other hand goes to the front, with a hurt
## leg the weight to the other one. Called whenever what they can do is worked out anew.
static func makes_do(u: CombatUnit) -> void:
	if not on:
		return
	var r: Dictionary = table()["makes_do"]
	if u.hero.weapon_broken() and u.scavenged == "" and (r["shafts"] as Array).has(str(u.hero.weapon["kind"])):
		u.reach *= float(r["shaft_reach"])
		u.power *= float(r["shaft_power"])
	if u.gave.has("arm_r") and u.style == "melee":
		u.power *= float(r["grip"])
	if u.gave.has("leg_l") or u.gave.has("leg_r"):
		u.dodge += float(r["stance"])


## The last two, of one school, before a single one who leads the others: they salute, and he lets them. Once.
static func salute(sim: CombatSimulator) -> void:
	if not on or sim.mind.has("saluted"):
		return
	var us: Array[CombatUnit] = sim.in_it(0)
	if us.size() != 2:
		return
	var them: Array[CombatUnit] = sim.in_it(1)
	if them.size() != 1 or not them[0].boss and them[0].elite == "" or not sim.units.any(func(u: CombatUnit) -> bool: return u.team == 0 and u.dead):
		return
	var kind: String = CombatSimulator.hand_kind(us[0])
	if kind == "none" or CombatSimulator.hand_kind(us[1]) != kind or not _steady(us[0]) or not _steady(us[1]) or us[0].pos.distance_to(them[0].pos) < float(table()["salute"]["least"]):
		return
	sim.mind["saluted"] = true
	them[0].windup = -1.0
	them[0].cooldown = maxf(them[0].cooldown, float(table()["salute"]["seconds"]))
	for u: CombatUnit in us:
		u.hero.add_composure(float(table()["salute"]["composure"]))
		u.cooldown = maxf(u.cooldown, float(table()["salute"]["seconds"]) * 0.6)
		sim.events.append({"t": "salutes", "uid": u.uid, "to": them[0].uid})
	_say(sim, us[0], "salute")


static func _say(sim: CombatSimulator, u: CombatUnit, what: String) -> void:
	var words: Array = table()["says"][what]
	sim.events.append({"t": "callout", "kind": "look", "uid": u.uid, "text": str(words[posmod(sim.ticks + u.uid, words.size())]).format({"a": u.label})})
