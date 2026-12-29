extends TestCase
## Thirty and more ways to be, people who clash or suit each other, and lives that change somebody.


func title() -> String:
	return "Traits: what each does, pairs, and how they change"


func run() -> void:
	_table()
	_every_one_does_something()
	_numbers()
	_pairs()
	_arrivals()
	_changes()
	_saves()
	finished = true


func _one(s: GameSession, i: int, traits: Array) -> HeroData:
	s.heroes[i].personality_traits.assign(traits)
	s.heroes[i].trait_known = true
	return s.heroes[i]


func _table() -> void:
	var t: Dictionary = Traits.table()
	var all: Dictionary = t["traits"]
	check(all.size() >= 30 and Traits.common().size() >= 25, "%d traits, %d of them people arrive with" % [all.size(), Traits.common().size()])
	var wrong: Array[String] = []
	for id: String in all:
		for o: String in all[id].get("against", []):
			if not all.has(o):
				wrong.append("%s against %s" % [id, o])
		if (Tables.table("farewell")["last_words"] as Dictionary).get(id, []).is_empty():
			wrong.append(id + " has no last words")
		if not (Tables.table("people")["mourning_ways"] as Dictionary).has(id):
			wrong.append(id + " does not know how to mourn")
	for kind: String in ["clashing", "suiting"]:
		for p: Array in t[kind]:
			if not all.has(p[0]) or not all.has(p[1]) or not str(p[2]).contains("{a}") or not str(p[2]).contains("{b}"):
				wrong.append(str(p))
	for c: Dictionary in t["changes"]:
		if not all.has(c["from"]) or not all.has(c["to"]):
			wrong.append("%s to %s" % [c["from"], c["to"]])
	for id: String in all:
		if all[id].has("earned") and not (t["changes"] as Array).any(func(c: Dictionary) -> bool: return c["to"] == id):
			wrong.append("nothing leads to " + id)
	check(wrong.is_empty(), "every name in the table is a trait, and everybody can mourn and say goodbye", ", ".join(wrong))


## A word that changes nothing is decoration. Each number in the table has to be read by somebody.
func _every_one_does_something() -> void:
	var code: String = ""
	for dir: String in ["res://core", "res://core/hero", "res://core/ai", "res://core/combat", "res://core/citadel"]:
		for f: String in DirAccess.get_files_at(dir):
			if f.get_extension() == "gd":
				code += FileAccess.get_file_as_string(dir.path_join(f))
	var idle: Array[String] = []
	for id: String in Traits.table()["traits"]:
		var row: Dictionary = Traits.row(id)
		var keys: Array = row.keys().filter(func(k: String) -> bool: return not k in ["text", "against", "earned", "like", "effects"])
		for k: String in keys:
			if not code.contains("\"%s\"" % k):
				idle.append("%s: %s" % [id, k])
		for k: String in row.get("effects", {}):
			if not code.contains("effect(\"%s\")" % k):
				idle.append("%s: effect %s" % [id, k])
		if keys.is_empty() and not row.has("effects") and not code.contains("has_trait(\"%s\")" % id):
			idle.append(id)
	check(idle.is_empty(), "every trait changes something the game reads", ", ".join(idle))


func _numbers() -> void:
	var s: GameSession = account(701, 5)
	calm(s)
	var h: HeroData = _one(s, 0, [])
	var plain: float = h.max_hp()
	_one(s, 0, ["Big Eater"])
	near(h.max_hp() / plain, 1.08, "a big eater has more to lose", 0.001)
	h.stress = 20.0
	_one(s, 0, [])
	h.add_stress(10.0)
	var normal: float = h.stress - 20.0
	h.stress = 20.0
	_one(s, 0, ["Grumbler"])
	h.add_stress(10.0)
	near((h.stress - 20.0) / normal, 0.85, "a grumbler wears down more slowly", 0.001)
	h.loyalty = 50.0
	_one(s, 0, ["Grudge-Bearer"])
	h.add_loyalty(-4.0)
	h.add_loyalty(4.0)
	near(h.loyalty, 48.0, "a wrong weighs more than a kindness to somebody who bears grudges", 0.001)
	var ctx: Dictionary = {"hour": 23, "panic": 0.0, "rations": 10.0, "overcrowded": false, "has_friend": false, "has_feud": false, "grieving": false, "order": ""}
	h.station = "smithy"
	_one(s, 0, [])
	var tired: float = LobbyUtilityAI.scores(h, ctx)["Craft"]
	_one(s, 0, ["Night Owl"])
	check(float(LobbyUtilityAI.scores(h, ctx)["Craft"]) > tired * 1.5, "a night owl still has work in them at eleven")
	h.station = "barracks"
	var squad: Array = ids(s)
	_one(s, 0, ["Superstitious"])
	var clean: float = Bearing.sway(s, h, squad, 2)["fear"]
	s.memorial.record_death(s.heroes[4], "Somewhere", 2, "Killed by Goblin, Floor 2", 2)
	var lost: float = Bearing.sway(s, h, squad, 2)["fear"]
	near(lost - clean, 13.0, "somebody superstitious knows which floors have taken people", 0.01)
	_one(s, 0, ["Ambitious"])
	var led: float = Bearing.sway(s, h, squad, 1, s.heroes[1].hero_id)["obey"]
	var leads: float = Bearing.sway(s, h, squad, 1, h.hero_id)["obey"]
	check(leads > led + 10.0, "the ambitious would rather lead", "%.1f and %.1f" % [leads, led])
	h.trait_known = false
	check(not Bearing.parts(s, h, squad, 1, h.hero_id).any(func(p: Dictionary) -> bool: return str(p["text"]).contains("Ambitious")), "and until it is known the doors do not name it")


func _pairs() -> void:
	var s: GameSession = account(702, 5)
	calm(s)
	for i: int in 5:
		_one(s, i, [])
	s.bonds.ties.clear()
	var a: HeroData = _one(s, 0, ["Reckless"])
	var b: HeroData = _one(s, 1, ["Cautious"])
	var squad: Array = ids(s)
	same(Traits.pair(a, b)["kind"], "clash", "the reckless and the cautious do not get on")
	same(Traits.pair(a, b)["line"], Traits.pair(b, a)["line"], "whoever is asked first")
	check(Bearing.parts(s, b, squad).any(func(p: Dictionary) -> bool: return p.get("pair", "") == a.hero_id and float(p["fear"]) > 0.0), "and it goes into the Tower with them")
	check(Traits.quarrel(s, squad).contains(a.given_name()) and Traits.quarrel(s, squad.slice(1)) == "", "the door names the two who do not get on, and only when both go")
	var hours: float = s.bonds._hours_for(a, b, false)
	_one(s, 1, ["Protective"])
	near(hours / s.bonds._hours_for(a, b, false), 2.0, "a friendship between them takes twice as long", 0.01)
	_one(s, 0, ["Timid"])
	check(float(Bearing.sway(s, a, squad, 0)["fear"]) < 0.0, "the timid are braver behind somebody protective")
	a.trait_known = false
	check(not str(Traits.pair(a, b)["line"]).contains("braver"), "a pair whose traits are not known only shows that there is something")
	_one(s, 0, ["Reckless"])
	for i: int in range(1, 5):
		_one(s, i, ["Cautious"])
	var most: float = 0.0
	for p: Dictionary in Traits.parts(s, a, squad, 0, ""):
		most += float(p.get("fear", 0.0))
	near(most, float(Traits.table()["clash"]["most"]), "four people who disagree with you are not four times as bad", 0.001)


func _arrivals() -> void:
	var seen: Dictionary = {}
	var earned: int = 0
	var both: int = 0
	for k: int in 12:
		var s: GameSession = account(710 + k, 12)
		for h: HeroData in s.heroes:
			for t: String in h.personality_traits:
				seen[t] = true
				earned += int(Traits.row(t).has("earned"))
			var hold: Array[String] = h.personality_traits.duplicate()
			for i: int in 6:
				var more: Array = Traits.common().filter(func(t: String) -> bool: return Traits.fits(h, t))
				h.personality_traits.append(more[(k * 7 + i * 5) % more.size()])
			for t: String in h.personality_traits:
				both += (Traits.row(t).get("against", []) as Array).filter(func(o: String) -> bool: return h.has_trait(o)).size()
			h.personality_traits.assign(hold)
	check(seen.size() >= 24, "%d different traits among 144 arrivals" % seen.size())
	same([earned, both], [0, 0], "nobody arrives with what only a life gives, and nobody ends up with two opposites")


func _changes() -> void:
	var s: GameSession = account(720, 5)
	calm(s)
	for i: int in 5:
		_one(s, i, [])
	same(Traits.dawn(s), {}, "nobody changes without a reason")
	var h: HeroData = _one(s, 0, ["Timid"])
	h.feats["edge_held"] = 2
	same(Traits.dawn(s), {}, "holding twice is not enough")
	h.feats["edge_held"] = 3
	var got: Dictionary = Traits.dawn(s)
	same([got.get("to", ""), h.has_trait("Unbowed"), h.has_trait("Timid")], ["Unbowed", true, false], "holding a third time makes somebody else of the timid")
	same(Traits.this_morning(s), got["line"], "it is the first thing said that morning")
	check(Traits.history(h, "Unbowed").contains("Timid"), "and the dossier remembers who they were")
	h.personality_traits.assign(["Reckless"])
	h.wound_count = {"burn": 9}
	same(Traits.dawn(s), {}, "but nobody changes twice in ten days")
	var a: HeroData = _one(s, 1, ["Gallows Humour"])
	var b: HeroData = _one(s, 2, ["Loyal"])
	b.loyalty = 10.0
	var gone: HeroData = s.heroes[3]
	s.bonds.ties.clear()
	s.bonds.bind(a, gone, "bonded", "Shared Work", "x")
	Grief.mourn(s, a, gone, "friend")
	var first: Dictionary = Traits.dawn(s)
	check(first["to"] == "Stoic" and str(first["line"]).contains(gone.given_name()), "the jokes stop when a friend dies, and it is said for whom", str(first))
	same(b.personality_traits, ["Loyal"] as Array[String], "one person a day")
	same(Traits.dawn(s).get("to", ""), "Disillusioned", "the next one waits for the next day")
	var every: Array[String] = []
	for c: Dictionary in Traits.table()["changes"]:
		var o: HeroData = _one(s, 4, [c["from"]])
		o.changes.clear()
		o.loyalty = 90.0 if c["when"] == "loyalty_over" else 5.0 if c["when"] == "loyalty_under" else 50.0
		o.arrived_day = -40
		o.feats = {"edge_held": 9, "friends_lost": 9}
		o.wound_count = {"burn": 9}
		o.kills = 999
		o.last_lost = "Ada"
		o.memories.clear()
		for i: int in 3:
			o.memories.append({"kind": "saw_die", "day": 1, "floor": 1, "who": "Ada", "who_id": str(i), "faced": true})
		o.memories.append({"kind": "saved", "day": 1, "floor": 1, "who": "Ada", "who_id": "z"})
		s.bonds.ties.clear()
		s.bonds.bind(o, a, "bonded", "x", "x")
		s.bonds.bind(o, b, "bonded", "x", "x")
		s.bonds.bind(o, gone, "sworn_enemies", "x", "x")
		s.bonds.settle(o.hero_id, gone.hero_id)
		for x: HeroData in [a, b, h]:
			x.personality_traits.clear()
		var r: Dictionary = Traits.dawn(s)
		if r.get("from", "") != c["from"] or str(r["line"]).contains("{"):
			every.append("%s to %s: %s" % [c["from"], c["to"], r])
	check(every.is_empty(), "every change in the table can happen, and its words are whole", "; ".join(every))


func _saves() -> void:
	var s: GameSession = account(730, 5)
	s.heroes[0].changes.append({"day": 3, "from": "Timid", "to": "Unbowed", "line": "x"})
	var d: Dictionary = s.to_dict()
	same(GameSession.from_dict(d).heroes[0].changes, s.heroes[0].changes, "what changed somebody is saved")
	for h: Dictionary in d["heroes"]:
		h.erase("changes")
		h.erase("last_lost")
	var back: GameSession = GameSession.from_dict(d)
	check(back.heroes[0].changes.is_empty() and back.heroes[0].personality_traits == s.heroes[0].personality_traits, "a save from before has the same people in it")
