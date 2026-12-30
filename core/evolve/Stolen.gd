class_name Stolen extends RefCounted
## A technique one of theirs saw, and got away with. On that floor one of them, no chieftain, tries it on your people the next
## time: the first who lands a blow. It is weaker than yours and comes seldom. Kill that one, and nobody up there knows it any
## more. The page before the door says so. What can be copied and how hard it is: "stolen" in data/forms.json.
##   GameSession.evolve["folk"][floor]["form"]  {id, from, day}, goes with everything else they know there, see Folk
##   CombatSimulator.mind["shown"]              technique -> how often it was used in this fight
##   CombatSimulator.mind["stolen"]             {id, from, who}: who has it here, -1 until somebody has landed a blow


static func table() -> Dictionary:
	return Forms.table()["stolen"]


static func _den(s: GameSession, floor_num: int) -> Dictionary:
	return (s.evolve.get("folk", {}) as Dictionary).get(str(floor_num), {})


static func bring(s: GameSession, sim: CombatSimulator, floor_num: int) -> void:
	var f: Dictionary = _den(s, floor_num).get("form", {})
	if not f.is_empty() and Habits.on():
		sim.mind["stolen"] = {"id": f["id"], "from": f["from"], "who": -1}


static func shown(sim: CombatSimulator, id: String, who: String) -> void:
	var row: Array = (sim.mind.get_or_add("shown", {}) as Dictionary).get_or_add(id, [0, who])
	row[0] = int(row[0]) + 1


## One of them has hit one of yours, who still stands.
static func struck(sim: CombatSimulator, m: CombatUnit, u: CombatUnit) -> void:
	var f: Dictionary = sim.mind.get("stolen", {})
	if f.is_empty() or sim.busy_form or m.boss or m.team != 1 or not m.active() or not u.active():
		return
	if int(f["who"]) == -1:
		f["who"] = m.uid
	if int(f["who"]) != m.uid or float(m.special_cd.get("stolen", 0.0)) > 0.0:
		return
	var worth: Dictionary = table()["then"]
	var what: String = Forms.part(f["id"], 3)
	var k: float = float(worth[what])
	sim.busy_form = true
	match what:
		"again":
			sim._hurt(u, m.power * k, m, false)
		"stagger":
			u.stagger = maxf(u.stagger, k)
		"push":
			var before: Vector2 = u.pos
			u.pos += (u.pos - m.pos).normalized() * k
			sim._keep_inside(u, before)
		"topple":
			CombatRules.shake(sim, u, k)
		"chill":
			u.special_cd["chilled"] = maxf(float(u.special_cd.get("chilled", 0.0)), k)
		"mend":
			m.hp = minf(m.max_hp, m.hp + m.max_hp * k)
	sim.busy_form = false
	m.special_cd["stolen"] = float(table()["rest"])
	sim.events.append({"t": "act", "uid": m.uid, "id": "form", "name": named(f)})


static func named(f: Dictionary) -> String:
	return "%s's %s" % [f["from"], Forms.called(f["id"])]


## After a fight: whether it was won back, and what they saw this time.
static func learn(s: GameSession, sim: CombatSimulator, floor_num: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not Habits.on():
		return out
	var had: Dictionary = sim.mind.get("stolen", {})
	var den: Dictionary = _den(s, floor_num)
	if not had.is_empty() and int(had["who"]) >= 0 and sim.unit(int(had["who"])).dead and den.has("form"):
		den.erase("form")
		out.append(_line("won_back", had, floor_num))
	if den.is_empty() or den.has("form") or Folk.witnesses(sim).is_empty():
		return out
	var best: String = ""
	for id: String in sim.mind.get("shown", {}):
		if (table()["then"] as Dictionary).has(Forms.part(id, 3)) and (best == "" or int(sim.mind["shown"][id][0]) > int(sim.mind["shown"][best][0])):
			best = id
	if best != "" and int(sim.mind["shown"][best][0]) >= int(table()["seen"]) and (had.is_empty() or had["id"] != best):
		den["form"] = {"id": best, "from": sim.mind["shown"][best][1], "day": s.clock.day()}
		out.append(_line("took", den["form"], floor_num))
	return out


static func _line(key: String, f: Dictionary, floor_num: int) -> Dictionary:
	return {"id": "", "kind": "folk", "way": "", "sort": "", "line": str(table()["text"][key]).format({"form": named(f), "floor": floor_num})}


## For the page before the door, "" for nothing.
static func word(s: GameSession, floor_num: int) -> String:
	var f: Dictionary = _den(s, floor_num).get("form", {})
	return "" if f.is_empty() or not Habits.on() else str(table()["text"]["word"]).format({"form": named(f), "what": table()["does"][Forms.part(f["id"], 3)]})


static func sound(d: Variant) -> Dictionary:
	var f: Dictionary = Habits._dict(d)
	return {"id": f["id"], "from": f["from"], "day": int(f["day"])} if f.get("id") is String and Forms.sound(f["id"]) and (table()["then"] as Dictionary).has(Forms.part(f["id"], 3)) \
		and f.get("from") is String and Habits._number(f.get("day")) else {}
