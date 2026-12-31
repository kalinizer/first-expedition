extends RefCounted
## For pictures and for x_salin_hud: a squad with copies of a word, and a word being carried out, written by hand in the format of
## docs/SALIN.md. In a plan of tests/Drive.gd: do rules("tests/SalinDev.gd").prepare(g, 1, 1)

const HOW: Array[String] = ["heard", "did", "heard", "saw", ""]
const CHANGE: Array[Dictionary] = [{"kind": "order", "beat": 1}, {}, {"kind": "side", "beat": 1}, {}, {}]
const MORE: Array[String] = ["Hold the gate!", "Ash!", "Again!", "The cart!", "Low bridge!"]


## An account with everything on, whose Floor floor_num knows "Well!".
static func prepare(g: Node, floor_num: int, count: int = 1) -> void:
	var s: GameSession = g.session
	squad(s)
	s.salin_switch("all", true)
	s.salin_switch("theft", true)
	copies(s, count)
	stolen(s, floor_num)
	s.floors_cleared = maxi(s.floors_cleared, floor_num - 1)
	g.commit()


## Five people who are willing.
static func squad(s: GameSession) -> void:
	s.citadel.gold = maxi(s.citadel.gold, 9000)
	while s.heroes.size() < 5:
		if not s.summon("normal")["ok"]:
			break
	for h: HeroData in s.heroes:
		h.loyalty = 60.0
		h.stress = 10.0
	for t: Dictionary in s.bonds.ties:
		t["settled"] = true


static func stolen(s: GameSession, floor_num: int) -> void:
	s.salin["theft"] = {"floors": {str(floor_num): ["well"]}, "day": {str(floor_num): {"well": s.clock.day()}}, "told": [str(floor_num)], "taught": s.clock.day()}


## The ready word, and somebody who did it, two who only heard of it, one who saw it and one who knows nothing. count: how many words
## there are; the second of them is one that nobody knows any more, and it fits anybody.
static func copies(s: GameSession, count: int = 1) -> void:
	var b: Dictionary = Salin.book(s)
	var ready: Dictionary = (Salin.table()["ready"] as Dictionary).duplicate(true)
	ready["fits"] = ""
	ready["who"] = {"a": s.heroes[1].hero_id, "b": s.heroes[2].hero_id}
	b["moments"].erase("well")
	SalinCore.add(b, ready)
	for i: int in mini(5, s.heroes.size()):
		var id: String = s.heroes[i].hero_id
		(b["carriers"].get(id, {}) as Dictionary).erase("well")
		if HOW[i] == "":
			continue
		var v: String = SalinCore.true_version("well")
		if not CHANGE[i].is_empty():
			v = "well:0>%d" % (i + 90)
			b["versions"][v] = {"id": v, "moment": "well", "parent": "well:0", "change": CHANGE[i]}
		SalinCore.give(b, id, v, HOW[i], s.heroes[1].hero_id if HOW[i] == "heard" else "", 1.0, 0)
	for i: int in count - 1:
		var m: Dictionary = ready.duplicate(true)
		m["id"] = "more%d" % i
		m["word"] = MORE[i]
		SalinCore.add(b, m)
		if i > 0:
			SalinCore.give(b, s.heroes[i % 5].hero_id, m["id"] + ":0", "did", "", 1.0, 0)


## The word is out, written by hand: a holds their eye in front, b goes round and strikes.
static func shout(sim: CombatSimulator) -> void:
	var a: CombatUnit = sim.living(0)[1]
	var b: CombatUnit = sim.living(0)[2]
	var mark: CombatUnit = sim.living(1)[0]
	var way: Vector2 = (a.pos - mark.pos).normalized()
	sim.mind["salin"]["fight"]["now"] = {"id": "well", "bluff": false, "target": mark.uid, "since": sim.time, "wait": 0.9,
		"cast": {"a": a.hero.hero_id, "b": b.hero.hero_id}, "why": "", "does": {
			a.uid: [{"does": "bait", "to": "target", "side": "front", "when": 0, "at": mark.pos + way * 2.2, "done": false}],
			b.uid: [{"does": "round", "to": "target", "side": "front", "when": 0, "at": mark.pos + way.rotated(1.2) * 3.2, "done": false},
				{"does": "strike", "to": "target", "side": "", "when": 1, "at": mark.pos + way.rotated(1.2) * 1.3, "done": false}]}}
