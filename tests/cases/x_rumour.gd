extends TestCase
## What the enemies of one player know, told to those of another.


func title() -> String:
	return "Word from one Tower to another, as a code"


func run() -> void:
	var a: GameSession = account(31)
	var b: GameSession = account(32)
	calm(a)
	calm(b)
	same(Rumour.code(a), "", "with nothing known there is nothing to tell")
	Folk.book(a)["folk"] = Folk.sound({"4": {"ways": {"reach_back": 0.8, "nerve": -0.4}, "why": {}, "fresh": false}, "7": {"ways": {"surround": 0.5, "keep_off": 0.3}, "why": {}, "fresh": false}})
	var code: String = Rumour.code(a)
	check(code != "" and code.length() <= 48 and CommandGate.word(code), "a code is one short word that a server takes", code)
	var got: Dictionary = Rumour.read(code)
	check(got["floors"].keys() == [4, 7] or got["floors"].keys() == [7, 4], "both floors are in it", str(got))
	near(got["floors"][4]["reach_back"], 0.8, "with how sure they are")
	near(got["floors"][4]["nerve"], -0.4, "also of what they fear", 0.06)
	Folk.book(a)["folk"] = {}
	for f: int in range(1, 11):
		a.evolve["folk"][str(f)] = {"ways": {"shield": 0.1 * f if f < 8 else 0.8, "nerve": 0.8}, "why": {}, "fresh": false}
	check(Rumour.code(a).length() <= 48 and Rumour.read(Rumour.code(a))["floors"].size() == 5, "a full one still fits: the five that know most")

	# hearing it
	check(not a.hear(code)["ok"], "nobody hears their own")
	var before: PackedByteArray = var_to_bytes(b.to_dict())
	var wrong: int = 0
	for i: int in code.length():
		for c: String in ["A", "z", "=", " ", "é"]:
			var bad: String = code.left(i) + c + code.substr(i + 1)
			if bad != code and b.hear(bad)["ok"]:
				wrong += 1
				b = GameSession.from_dict(bytes_to_var(before))
	check(wrong <= 3, "one wrong letter and it is none", "%d got through" % wrong)
	b = GameSession.from_dict(bytes_to_var(before))
	for bad: String in ["", "TR1-", "TR1-AAAA", "x".repeat(5000), code.left(20), code + "AAAA", "TR1-" + "_".repeat(40)]:
		check(not b.hear(bad)["ok"], "no code: %s" % bad.left(24))
	check(var_to_bytes(b.to_dict()) == before, "and a refusal leaves everything as it was")
	var twin: GameSession = GameSession.from_dict(bytes_to_var(before))
	check(b.hear(code)["ok"] and twin.hear(code)["ok"], "a good one is heard")
	check(var_to_bytes(b.to_dict()) == var_to_bytes(twin.to_dict()), "and does the same everywhere")
	near(Folk.for_fight(b, 4)["reach_back"], 0.8 * float(Rumour.table()["told"]), "they know it there now, a little less of it", 0.01)
	check(not Folk.for_fight(b, 4).has("nerve"), "nobody can send them fear")
	var told: Array[Dictionary] = Folk.words(b, 4)
	check(not told.is_empty() and str(told[0]["why"]).contains("the Tower of the") and str(told[0]["answer"]) != "", "and your scouts say where from, and what can be done", str(told))
	check(not b.hear(code)["ok"], "one a day")
	b.clock.hours += 24
	check(not b.hear(code)["ok"], "and nothing they know already")
	check(Rumour.lines(b).size() == 1, "the Archive has it", str(Rumour.lines(b)))
	var saved: PackedByteArray = var_to_bytes(b.to_dict())
	check(var_to_bytes(GameSession.from_dict(bytes_to_var(saved)).to_dict()) == saved, "it is in the save, byte for byte")
	for row: Dictionary in Folk.sound(b.evolve["folk"]).values():
		var sum: float = 0.0
		for way: String in row["ways"]:
			sum += float(row["ways"][way]) if way != "nerve" else 0.0
		check(sum <= float(Folk.rules()["most"]) + 0.01, "nobody can carry more for it")

	# beating it
	b.floors_cleared = 3
	b.start_expedition(4, ids(b), b.heroes[0].hero_id)
	check(not (b.raid.mind["folk"] as Dictionary).is_empty(), "they go by it in the fight")
	b.raid.outcome = "clear"
	var lines: Array[Dictionary] = Rumour.beaten(b, b.raid, 4)
	check(lines.size() == 1 and str(lines[0]["line"]).contains("told about you") and Rumour.beaten(b, b.raid, 4).is_empty(), "and beating them anyway is said, once", str(lines))
	check(Rumour.lines(b)[0].contains("cleared Floor 4"), "and written down", str(Rumour.lines(b)))
	b.raid = null
	b.raid_squad.clear()
	for i: int in 200:
		Folk.dawn(b)
	check(Folk.for_fight(b, 4).is_empty(), "in time they forget it like everything else")
	check(Rumour.sound({"x": 1, "5": {"day": "a"}, "6": {"day": 1, "floors": [99, "b", 4], "beaten": []}}) == {"6": {"day": 1, "floors": [4] as Array[int], "beaten": [] as Array[int]}}, "nonsense in a save is left out")
	var names: Dictionary = {}
	for i: int in 256:
		names[Rumour.called(i)] = true
	check(names.size() == 256, "two hundred and fifty-six Towers by name")
	finished = true
