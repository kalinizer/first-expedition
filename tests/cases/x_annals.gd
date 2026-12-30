extends TestCase
## The history of a world: that it holds together, that worlds differ in more than their names, and that nothing of it moves.
## See core/world/Annals.gd.

const MANY: int = 300


func title() -> String:
	return "Every world has a history, and it holds together"


func run() -> void:
	_sound()
	_floors()
	_marks()
	finished = true


func _sound() -> void:
	var shapes: Dictionary = {}
	var acts: Dictionary = {}
	var sets: Array[Dictionary] = []
	var bad: Array[String] = []
	var tries: int = 0
	var causes: int = 0
	var events: int = 0
	var makers: Dictionary = {}
	var odd: Array[String] = []
	var began: int = Time.get_ticks_msec()
	for i: int in MANY:
		var a: Dictionary = Annals.of(5000 + i)
		tries = maxi(tries, a["tries"])
		if not Annals.faults(a).is_empty():
			bad.append("%d: %s" % [5000 + i, Annals.faults(a)])
		shapes[Annals.shape(a)] = true
		makers[a["sides"][a["who"]]["kind"]] = true
		var own: Dictionary = {}
		for e: Dictionary in a["events"]:
			acts[e["act"]] = int(acts.get(e["act"], 0)) + 1
			own["%s %s" % [e["act"], a["sides"][e["by"]]["kind"]]] = true
			causes += e["causes"].size()
			events += 1
			for k: String in ["truth", "claim", "proof", "left"]:
				if str(e[k]).contains("  ") or str(e[k]).contains("{") or e["hidden"] and str(e[k]) == "" or str(e[k]).contains("the the"):
					odd.append("%d %s %s" % [5000 + i, k, e[k]])
			if e["hidden"] and Annals.says(a, e["by"], e)["how"] != "lie":
				odd.append("%d %s: whoever hid it tells the truth" % [5000 + i, e["id"]])
		sets.append(own)
	print("      %d worlds in %d ms, at most %d tries, %.1f events and %.1f causes each; %s" % [MANY, Time.get_ticks_msec() - began, tries, float(events) / MANY, float(causes) / MANY, acts])
	check(bad.is_empty(), "every event has a cause, nobody acts after death, and nothing ends out of nowhere", "\n       ".join(bad.slice(0, 6)))
	check(odd.is_empty(), "every sentence is whole", "\n       ".join(odd.slice(0, 6)))
	same(shapes.size(), MANY, "%d worlds, and no two went the same way" % MANY)
	same(acts.size(), Annals.table()["acts"].size() + 2, "everything that can happen does somewhere")
	check(makers.size() >= 9, "anybody can have been the one", str(makers.keys()))
	# How much two worlds share, not counting names: the same act by the same kind of side
	var most: float = 0.0
	var sum: float = 0.0
	var pairs: int = 0
	for i: int in range(0, MANY, 3):
		for j: int in range(i + 1, MANY, 7):
			var both: int = sets[i].keys().filter(func(k: String) -> bool: return sets[j].has(k)).size()
			var share: float = float(both) / (sets[i].size() + sets[j].size() - both)
			most = maxf(most, share)
			sum += share
			pairs += 1
	check(sum / pairs < 0.25 and most < 0.7, "two worlds share %d%% of what happened on average, and never more than %d%%" % [roundi(sum / pairs * 100.0), roundi(most * 100.0)])
	Annals._made.clear()
	var one: Dictionary = Annals.of(5007).duplicate(true)
	Annals._made.clear()
	check(var_to_bytes(one) == var_to_bytes(Annals.of(5007)), "the same seed has the same history")
	for s: int in [5007, 5031]:
		var a: Dictionary = Annals.of(s)
		print("      -- %s, %s, %s; %s" % [OneWorld.glimpse(s)["name"], a["end"], a["src"], ", ".join((a["sides"] as Dictionary).values().map(func(x: Dictionary) -> String: return "%s (%s, %s)" % [x["name"], x["way"], x["want"]]))])
		for e: Dictionary in a["events"]:
			print("      %2d y%-2d %s <- %s  %s" % [e["n"], e["year"], e["act"], e["causes"], e["truth"]])
			if e["hidden"]:
				print("                 said: %s | found: %s" % [e["claim"], e["proof"]])


func _floors() -> void:
	var bad: Array[String] = []
	var looks: Dictionary = {}
	var bosses: Dictionary = {}
	var twists: Dictionary = {}
	var worth: Array[float] = [0.0, 0.0]
	for i: int in 60:
		var root: int = 6000 + i
		var a: Dictionary = Annals.of(root)
		var proofs: Dictionary = {}
		var bands: Array = []
		for f: int in range(1, TowerGenerator.top_floor() + 1):
			var at: Dictionary = a["floors"].get(f, {})
			if at.is_empty() or not a["people"].has(at["person"]):
				bad.append("%d/%d has nothing: %s" % [root, f, at])
				continue
			if at["role"] == "proof":
				proofs[at["event"]] = true
			var was: FloorBlueprint = TowerGenerator.blueprint(root, f, "Standard", false, "", true)
			var now: FloorBlueprint = TowerGenerator.blueprint(root, f, "Standard", false, "", true, {"hostile": false})
			twists[now.lore["twist"]] = int(twists.get(now.lore["twist"], 0)) + 1
			if now.boss_title != "":
				bosses[now.boss_title] = true
			for b: int in 2:
				for w: Dictionary in ([was, now][b] as FloorBlueprint).enemy_squad_definitions:
					for u: Dictionary in w["units"]:
						worth[b] += float(MonsterFactory.row(u["kind"]).get("threat", 0.0)) * (1.6 if u.has("elite") else 1.0) * float(u.get("worn", 1.0))
						if (u["at"] as Vector2).x < 0.0 or (u["at"] as Vector2).x > now.size.x or u.has("elite") and not MonsterFactory.elites().has(u["elite"]):
							bad.append("%d/%d %s" % [root, f, u])
			bands.append(now.enemy_squad_definitions.map(func(w: Dictionary) -> Array: return (w["units"] as Array).map(func(u: Dictionary) -> String: return str(u["kind"]) + str(u.get("elite", "")))))
		if proofs.size() != (a["events"] as Array).size():
			bad.append("%d: %d of %d events have a place" % [root, proofs.size(), a["events"].size()])
		looks[str(bands)] = true
	check(bad.is_empty(), "every floor was somewhere, and every event can be found", "\n       ".join(bad.slice(0, 6)))
	same(looks.size(), 60, "sixty worlds, sixty different Towers to fight through")
	check(bosses.size() > 380, "%d different people wait at the top of the stairs" % bosses.size())
	check(absf(worth[1] / worth[0] - 1.0) < 0.06, "and it is as dangerous as it was: %.1f%%" % (worth[1] / worth[0] * 100.0), str(twists))


func _marks() -> void:
	var known: Array = ["rise", "mend", "thorns", "drink", "dread", "hold", "first", "last", "burst", "call"]
	var bad: Array[String] = []
	var with: int = 0
	for id: String in MonsterFactory.elites():
		for k: String in (MonsterFactory.elites()[id].get("does", {}) as Dictionary):
			with += 1
			if not known.has(k):
				bad.append(id + " " + k)
	check(bad.is_empty() and with >= 25, "%d marks do something of their own" % with, str(bad))
	same(Keepers.marks().values().filter(func(m: Dictionary) -> bool: return not m.has("does")).size(), 0, "every end of a world does")
