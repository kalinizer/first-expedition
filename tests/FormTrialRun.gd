class_name FormTrialRun extends RefCounted
## The body of tests/FormTrial.gd.


func run(a: PackedStringArray) -> void:
	var stolen: bool = a.size() > 5 and a[5] == "stolen"
	for i: int in int(a[4]):
		var seed_value: int = int(a[3]) + i * 101
		for with: bool in [false, true]:
			var s: GameSession = TestCase.account(seed_value, 5)
			TestCase.calm(s)
			s.floors_cleared = int(a[0]) - 1
			var forms: Array[String] = []
			for h: HeroData in s.heroes:
				WayTrialRun.ready_for(h, int(a[1]), int(a[2]))
				if with and not stolen:
					forms.append(give(h, seed_value, a[5] if a.size() > 5 else ""))
			if with and stolen:          # one of theirs has one of yours
				var all: Array = Forms.table()["stolen"]["then"].keys()
				Folk.book(s)["folk"][a[0]] = {"ways": {}, "why": {}, "fresh": false, "form": {"id": "form:wand:fresh:%s:plain:1" % all[i % all.size()], "from": "x", "day": 1}}
			s.start_expedition(int(a[0]), TestCase.ids(s), s.heroes[0].hero_id)
			s.raid.turn = {}
			var r: Dictionary = WayTrialRun.judged(s)
			var used: int = 0
			for u: CombatUnit in s.raid.units:
				used += int(u.hero.feats.get("forms", 0)) if u.hero != null else 0
			print("FORM ", JSON.stringify({"floor": int(a[0]), "seed": seed_value, "with": with, "worth": r["worth"], "won": int(r["won"]), "dead": r["dead"], "used": used, "secs": s.raid.time, "forms": forms}))


## One that could come to somebody with a full life behind them.
static func give(h: HeroData, seed_value: int, part: String) -> String:
	var feats: Dictionary = h.feats.duplicate()
	for w: String in Forms.table()["when"]:
		h.feats[str(Forms.table()["when"][w]["feat"])] = int(Forms.table()["when"][w]["usual"])
	var id: String = ""
	for n: int in 300:
		id = Forms.make(h, DeterministicStream.derive(seed_value, "FORM", h.summon_index * 4096 + n))
		if part == "" or id.contains(":" + part + ":"):
			break
	h.feats = feats
	if part == "" or id.contains(":" + part + ":"):
		h.fused_skills.append(id)
		return id
	return ""
