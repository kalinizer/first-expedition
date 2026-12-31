extends RefCounted
## For pictures and for x_salin_hud: a squad with copies of a word, and a word being carried out, written by hand in the format of
## docs/SALIN.md. In a plan of tests/Drive.gd: do rules("tests/SalinDev.gd").prepare(g, 1)

const HOW: Array[String] = ["did", "heard", "heard", "saw", ""]
const CHANGE: Array[Dictionary] = [{}, {"kind": "side", "beat": 1}, {"kind": "order", "beat": 1}, {}, {}]


static func prepare(g: Node, floor_num: int) -> void:
	var s: GameSession = g.session
	squad(s)
	s.salin_switch("all", true)
	s.salin_switch("theft", true)
	copies(s)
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


## The ready word, and somebody who did it, two who only heard of it, one who saw it and one who knows nothing.
static func copies(s: GameSession) -> void:
	var b: Dictionary = Salin.book(s)
	SalinCore.add(b, Salin.table()["ready"])
	for i: int in mini(5, s.heroes.size()):
		var id: String = s.heroes[i].hero_id
		(b["carriers"].get(id, {}) as Dictionary).erase("well")
		if HOW[i] == "":
			continue
		var v: String = SalinCore.true_version("well")
		if not CHANGE[i].is_empty():
			v = "well:0>%d" % (i + 90)
			b["versions"][v] = {"id": v, "moment": "well", "parent": "well:0", "change": CHANGE[i]}
		SalinCore.give(b, id, v, HOW[i], s.heroes[0].hero_id if HOW[i] == "heard" else "", 1.0, 0)


static func words(sim: CombatSimulator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.assign(sim.mind["salin"].get("fight", {}).get("words", []))
	return out


## more: how many words. The last of them is one nobody here knows.
static func fight(sim: CombatSimulator, s: GameSession, more: int = 1) -> void:
	var b: Dictionary = Salin.book(s)
	var all: Array = []
	for w: Array in ([["well", "Well!"], ["gate", "Hold the gate!"], ["ash", "Ash!"]] as Array).slice(0, more):
		var carriers: Dictionary = {}
		for u: CombatUnit in sim.living(0):
			var c: Dictionary = SalinCore.of(b, u.hero.hero_id, "well")
			if not c.is_empty() and (w[0] != "ash"):
				carriers[u.hero.hero_id] = {"how": c["how"], "version": c["version"], "from": c["from"], "right": SalinCore.right(b, c["version"]), "beats": SalinCore.beats(b, c["version"])}
		all.append({"id": w[0], "word": w[1], "carriers": carriers})
	sim.mind["salin"]["fight"] = {"words": all, "now": {}, "tired": {}, "heard": {}, "last": ""}
	sim.mind["salin"]["theft"] = {"knows": ["well"]}


## The word is out: a holds their eye in front, b goes round and strikes. b heard it, and goes round on the wrong side.
static func shout(sim: CombatSimulator, seconds: float = 4.0, side: float = 1.2) -> void:
	var ours: Array[CombatUnit] = sim.living(0)
	var a: CombatUnit = ours[0]
	var b: CombatUnit = ours[1]
	var mark: CombatUnit = null
	for u: CombatUnit in sim.living(1):
		if mark == null or u.pos.distance_to(a.pos) < mark.pos.distance_to(a.pos):
			mark = u
	var at: Vector2 = mark.pos if mark != null else a.pos + Vector2(6, 0)
	var way: Vector2 = (a.pos - at).normalized()
	sim.mind["salin"]["fight"]["now"] = {"id": "well", "bluff": false, "target": mark.uid if mark != null else -1, "since": sim.time, "wait": seconds,
		"cast": {"a": a.hero.hero_id, "b": b.hero.hero_id}, "why": "", "does": {
			a.uid: [{"does": "bait", "to": "target", "side": "front", "when": 0, "at": at + way * 2.2, "done": false}],
			b.uid: [{"does": "round", "to": "target", "side": "front", "when": 0, "at": at + way.rotated(side) * 3.2, "done": false},
				{"does": "strike", "to": "target", "side": "", "when": 1, "at": at + way.rotated(side) * 1.3, "done": false}]}}


static func say(sim: CombatSimulator, text: String) -> void:
	sim.mind["salin"]["fight"]["last"] = text


## On a screen: the words come from what was written by hand, whether SalinFight is there or not.
static func show(m: Node, s: GameSession, more: int = 1) -> void:
	fight(s.raid, s, more)
	m.combat_hud._salin.ask = words
