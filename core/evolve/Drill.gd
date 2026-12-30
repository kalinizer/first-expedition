class_name Drill extends RefCounted
## What people who go up together make their own. There is no squad anywhere in here to be good at anything: every one of them
## carries how often they have fought beside whom, and which plans have gone well for them. What a squad can do is only what
## the people in it bring along. Send two of them home and take two strangers, and it is a different squad.
##   HeroData.habits.with   hero id -> fights shared
##   HeroData.habits.plans  plan of SquadMind -> how much they have come to like it, below zero for the opposite
##   CombatSimulator.mind   "known" how well this squad knows each other, "like" the plans it leans to, "held" what each plan did


static func rules() -> Dictionary:
	return Ways.table()["squad"]


## How well two people know each other in a fight, 0 to 1.
static func between(a: HeroData, b: HeroData) -> float:
	var n: float = minf(float((a.habits.get("with", {}) as Dictionary).get(b.hero_id, 0)), float((b.habits.get("with", {}) as Dictionary).get(a.hero_id, 0)))
	return n / (n + float(rules()["known"]))


## How well somebody knows the others of a squad.
static func known_by(h: HeroData, squad: Array) -> float:
	var sum: float = 0.0
	var n: int = 0
	for o: HeroData in squad:
		if o != h:
			sum += between(h, o)
			n += 1
	return sum / n if n > 0 else 0.0


static func known(squad: Array) -> float:
	var sum: float = 0.0
	for h: HeroData in squad:
		sum += known_by(h, squad)
	return sum / squad.size() if not squad.is_empty() else 0.0


## The plans this squad leans to. Strangers have none in common, whatever each of them thinks.
static func like(squad: Array) -> Dictionary:
	var out: Dictionary = {}
	var together: float = known(squad)
	for plan: String in rules()["plans"]:
		var sum: float = 0.0
		for h: HeroData in squad:
			sum += float((h.habits.get("plans", {}) as Dictionary).get(plan, 0.0))
		var v: float = Habits._round(sum / maxi(1, squad.size()) * minf(1.0, together * 1.6))
		if absf(v) >= 0.01:
			out[plan] = v
	return out


static func for_fight(squad: Array) -> Dictionary:
	if not Habits.on():
		return {}
	var out: Dictionary = {}
	var k: float = Habits._round(known(squad))
	if k > 0.0:
		out["known"] = k
	var plans: Dictionary = like(squad)
	if not plans.is_empty():
		out["like"] = plans
	return out


static func listed(names: Array) -> String:
	return str(names[0]) if names.size() == 1 else "%s and %s" % [", ".join(PackedStringArray(names.slice(0, -1))), names[-1]] if not names.is_empty() else ""


# ------------------------------------------------------------------ during a fight, see SquadMind

static func liking(sim: CombatSimulator, plan: String) -> float:
	return float((sim.mind.get("like", {}) as Dictionary).get(plan, 0.0))


## People who know each other change over sooner.
static func margin(sim: CombatSimulator) -> float:
	return float(rules()["quick"]["margin"]) * float(sim.mind.get("known", 0.0))


static func keep(sim: CombatSimulator) -> float:
	return float(rules()["quick"]["keep"]) * float(sim.mind.get("known", 0.0))


## Writes down what has been given and taken since the last look, under the plan that was held meanwhile.
static func tally(sim: CombatSimulator, seconds: float) -> void:
	var gave: float = 0.0
	var took: float = 0.0
	for u: CombatUnit in sim.units:
		if u.team == 0:
			gave += u.damage_dealt
			took += float(u.lived.get("took", 0.0))
	var last: Array = sim.mind.get("last", [0.0, 0.0])
	var held: Dictionary = sim.mind.get_or_add("held", {})
	var plan: String = SquadMind.plan_of(sim)
	var row: Array = held.get(plan, [0.0, 0.0, 0.0])
	if gave > float(last[0]) or took > float(last[1]):
		row[0] = float(row[0]) + seconds
	row[1] = float(row[1]) + gave - float(last[0])
	row[2] = float(row[2]) + took - float(last[1])
	held[plan] = row
	sim.mind["last"] = [gave, took]


# ------------------------------------------------------------------ after one

## How much better or worse the exchange was while a plan was held than over the whole fight, against what is usual for that
## plan: a squad in trouble draws together, and that is not the fault of drawing together. {} for one they hardly used.
static func results(sim: CombatSimulator) -> Dictionary:
	var out: Dictionary = {}
	var gave: float = 0.0
	var took: float = 0.0
	for plan: String in sim.mind.get("held", {}):
		gave += float(sim.mind["held"][plan][1])
		took += float(sim.mind["held"][plan][2])
	if gave + took <= 0.0:
		return out
	for plan: String in sim.mind.get("held", {}):
		var row: Array = sim.mind["held"][plan]
		if (rules()["plans"] as Dictionary).has(plan) and float(row[0]) >= float(rules()["least"]) and float(row[1]) + float(row[2]) > 0.0:
			out[plan] = float(row[1]) / (float(row[1]) + float(row[2])) - gave / (gave + took) - float(rules()["plans"][plan]["norm"])
	return out


## Everybody who came home knows the others better, and has seen how the plans went. Returns one line at most.
## here: everybody the house has now. Whoever is dead or gone makes room for somebody new first.
static func learn(sim: CombatSimulator, home: Array, day: int, here: Array = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not Habits.on():
		return out
	var most: float = float(rules()["most"])
	var before: Dictionary = like(home)
	var went: Dictionary = results(sim)
	var clear: float = Habits.telling(sim)
	var now: Array = home.map(func(h: HeroData) -> String: return h.hero_id)
	var alive: Array = here.map(func(h: HeroData) -> String: return h.hero_id)
	for h: HeroData in home:
		var with: Dictionary = h.habits.get_or_add("with", {})
		for o: HeroData in home:
			if o != h:
				with[o.hero_id] = int(with.get(o.hero_id, 0)) + 1
		while with.size() > int(Habits.rule("company")):
			var least: String = ""
			for id: String in with:
				if now.has(id):
					continue                 # they were beside each other an hour ago
				var lost: bool = not alive.is_empty() and not alive.has(id)
				var least_lost: bool = least != "" and not alive.is_empty() and not alive.has(least)
				if least == "" or lost and not least_lost or lost == least_lost and (int(with[id]) < int(with[least]) or int(with[id]) == int(with[least]) and id < least):
					least = id
			if least == "":
				break
			with.erase(least)
		var plans: Dictionary = h.habits.get_or_add("plans", {})
		for plan: String in went:
			var v: float = float(plans.get(plan, 0.0))
			var by_them: float = float(before.get(plan, 0.0))
			v = v * 0.95 + (float(went[plan]) * float(rules()["rate"]) * clear) + 0.1 * (by_them - v)
			plans[plan] = Habits._round(clampf(v, -most, most))
	var after: Dictionary = like(home)
	for plan: String in after:
		var was: float = float(before.get(plan, 0.0))
		if absf(float(after[plan])) >= 0.08 and absf(was) < 0.08:
			out.append({"id": "", "kind": "squad", "way": plan, "sort": "", "day": day, "line": "%s have come to %s: %s." % [listed(home.map(func(h: HeroData) -> String: return h.given_name())),
				"rely on one thing" if float(after[plan]) > 0.0 else "distrust one thing", rules()["plans"][plan]["name"]]})
			break
	return out


## For the squad being picked: {known, text}, {} for people who have never been up together.
static func words(squad: Array) -> Dictionary:
	var k: float = known(squad)
	if squad.size() < 2 or k <= 0.0:
		return {}
	var out: String = "They have hardly fought together" if k < 0.2 else "They are getting to know each other" if k < 0.45 else "They know each other well" if k < 0.7 else "They move like one"
	var plans: Dictionary = like(squad)
	var best: String = ""
	for p: String in plans:
		if absf(float(plans[p])) >= 0.05 and (best == "" or absf(float(plans[p])) > absf(float(plans[best]))):
			best = p
	if best != "":
		out += ". They %s: %s" % ["trust in" if float(plans[best]) > 0.0 else "do not believe in", rules()["plans"][best]["name"]]
	var new: Array = squad.filter(func(h: HeroData) -> bool: return known_by(h, squad) < k * 0.4)
	if not new.is_empty() and new.size() < squad.size():
		out += ". %s still %s to find a place" % [listed(new.map(func(h: HeroData) -> String: return h.given_name())), "has" if new.size() == 1 else "have"]
	return {"known": k, "text": out + "."}
