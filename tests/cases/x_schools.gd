extends TestCase
## Techniques people make up for themselves, and the schools that come of them.


func title() -> String:
	return "Techniques put together out of parts, and the schools that carry them on"


func run() -> void:
	_every_one_makes_sense()
	_out_of_a_life()
	_in_a_fight()
	_a_school()
	_practice()
	_files()
	finished = true


func _account() -> GameSession:
	var s: GameSession = account(23)
	calm(s)
	for h: HeroData in s.heroes:
		h.personality_traits.clear()
		h.fused_skills.clear()
		h.weapon["kind"] = "sword"
		h.skill_proficiencies["basic_swordsmanship"] = 600
		h.expeditions = 9
	return s


func _every_one_makes_sense() -> void:
	var t: Dictionary = Forms.table()
	var n: int = 0
	var fine: bool = true
	var bad: String = ""
	var names: Dictionary = {}
	for weapon: String in t["arms"]:
		var here: int = 0
		for w: String in t["when"]:
			for d: String in t["then"]:
				for p: String in t["price"]:
					var id: String = "form:%s:%s:%s:%s:%d" % [weapon, w, d, p, n % 16]
					if not Forms.goes(weapon, w, d, p):
						fine = fine and SkillFusionGraph.fusion_row(id).is_empty()
						continue
					n += 1
					here += 1
					var r: Dictionary = SkillFusionGraph.fusion_row(id)
					names[r["name"]] = true
					if not (Forms.sound(id) and str(r["text"]).ends_with(".") and not str(r["name"]).contains("  ")):
						fine = false
						bad = id
		fine = fine and here > 100
	check(fine, "every technique that can be put together has a name and says what it does", bad)
	check(n > 5000 and names.size() > 1000, "and there are thousands of them", "%d techniques, %d names" % [n, names.size()])
	check((Tables.table("heroes")["weapons"] as Dictionary).keys().all(func(k: String) -> bool: return (t["arms"] as Dictionary).has(k)), "for every weapon there is")
	for id: String in ["form:sword:far:again:plain:1", "form:bow:block:again:plain:1", "form:sword:dodge:fly:plain:1", "form:sword:dodge:again:plain:99", "form:", "form:sword"]:
		fine = fine and not Forms.sound(id)
	check(fine, "and nonsense is none")


func _out_of_a_life() -> void:
	var s: GameSession = _account()
	var a: HeroData = s.heroes[0]
	a.feats = {"dodges": 100}
	a.personality_traits.assign(["Light-Footed"])
	var b: HeroData = s.heroes[1]
	b.feats = {"blocks": 200}
	b.personality_traits.assign(["Patient"])
	var got: Dictionary = {}
	for i: int in 200:
		var x: String = Forms.make(a, DeterministicStream.derive(i, "FORM", 1))
		var y: String = Forms.make(b, DeterministicStream.derive(i, "FORM", 1))
		got["a " + Forms.part(x, 2)] = int(got.get("a " + Forms.part(x, 2), 0)) + 1
		got["b " + Forms.part(y, 2)] = int(got.get("b " + Forms.part(y, 2), 0)) + 1
		got[x] = true
		if not Forms.sound(x) or not Forms.sound(y):
			got["bad"] = x + y
	check(not got.has("bad") and int(got.get("a dodge", 0)) > 120 and int(got.get("b block", 0)) > 120 and not got.has("a block") and not got.has("b dodge"), "what they make comes from what they have done", str(got).left(300))
	same(Forms.make(a, DeterministicStream.derive(5, "FORM", 1)), Forms.make(a, DeterministicStream.derive(5, "FORM", 1)), "the same life makes the same thing")
	var told: Array = []
	for i: int in 60:
		a.expeditions += 1
		told.append_array(Schools.learn(s, a))
	check(not told.is_empty() and Forms.of(a).size() <= 2 and str(told[0]["line"]).contains(a.given_name()), "somebody who goes up often enough makes one, and never more than two", str(told))
	var young: HeroData = s.heroes[2]
	young.expeditions = 1
	check(Schools.learn(s, young).is_empty(), "nobody does on their first day")
	a.weapon["kind"] = "bow"
	check(Forms.of(a).is_empty(), "with something else in their hands it is not there")


func _in_a_fight() -> void:
	var s: GameSession = _account()
	s.start_expedition(1, ids(s), s.heroes[0].hero_id)
	var sim: CombatSimulator = s.raid
	var u: CombatUnit = sim.living(0)[0]
	var worked: Array[String] = []
	var idle: Array[String] = []
	for w: String in Forms.table()["then"]:
		if not Forms.goes("sword", "dodge", w, "plain"):
			continue
		var id: String = "form:sword:dodge:%s:plain:0" % w
		u.hero.fused_skills.assign([id])
		u.special_cd.clear()
		u.wind = 20.0
		u.hp = u.max_hp * 0.5
		for m: CombatUnit in sim.living(1):
			m.dead = true
		var foes: Array[CombatUnit] = []
		for i: int in 3:
			sim._spawn("goblin", u.pos + Vector2(0.9, i * 0.4 - 0.4))
			foes.append(sim.units[-1])
			foes[-1].hp = 500.0
			foes[-1].max_hp = 500.0
		var friend: CombatUnit = sim.living(0)[1]
		friend.pos = u.pos + Vector2(-0.8, 0)
		friend.panic = 3.0
		Forms.on(sim, u, "dodge", foes[0])
		if float(u.special_cd.get(id, 0.0)) > 0.0:
			worked.append(w)
		else:
			idle.append(w)
		var before: float = foes[0].hp
		Forms.on(sim, u, "dodge", foes[0])
		check(foes[0].hp == before, "%s: not again before its time" % w)
		u.special_cd[id] = 0.0
		Forms.on(sim, u, "block", foes[0])
		check(float(u.special_cd[id]) == 0.0, "%s: and only when it is its moment" % w)
	check(idle.is_empty() and worked.size() >= 10, "every one of them does something", "did nothing: %s" % [idle])
	for p: String in Forms.table()["price"]:
		if p == "plain" or p == "rare":
			continue
		var was: Array = [u.wind, u.cooldown, float(u.special_cd.get("bared", 0.0)), u.hp, u.hero.equipped_weapon_durability, u.hero.stress]
		Forms._pay(sim, u, p)
		check(was != [u.wind, u.cooldown, float(u.special_cd.get("bared", 0.0)), u.hp, u.hero.equipped_weapon_durability, u.hero.stress], "%s: is really paid" % p)
	var ghost: CombatUnit = sim.living(1)[0]
	ghost.hp = 0.1
	u.hero.fused_skills.assign(["form:sword:kill:again:plain:0", "form:sword:kill:wide:plain:0"])
	u.special_cd.clear()
	sim._strike(u, ghost, 1.0)
	check(ghost.dead and not sim.busy_form, "one that ends somebody does not set off itself for ever")
	_only_in_reach(s, sim, u)
	s.raid = null
	s.raid_squad.clear()

	var whole: GameSession = _account()
	whole.floors_cleared = 2
	for i: int in 5:
		whole.heroes[i].fused_skills.assign([["form:sword:dodge:slip:wind:1", "form:sword:block:bleed:slow:2", "form:sword:friend:shelter:bare:3", "form:sword:fresh:stagger:blood:4", "form:sword:kill:wide:nerve:5"][i]])
	whole.start_expedition(2, ids(whole), whole.heroes[0].hero_id)
	for i: int in 300:
		whole.raid.tick()
	var twin: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(whole.to_dict())))
	while whole.raid.outcome == "" and whole.raid.ticks < 6000:
		whole.raid.tick()
		twin.raid.tick()
	same(Rewatch.mark(twin.raid), Rewatch.mark(whole.raid), "a fight with techniques in it goes on the same out of a save")
	check(whole.heroes.any(func(h: HeroData) -> bool: return int(h.feats.get("forms", 0)) > 0), "and they were used")


func _only_in_reach(s: GameSession, sim: CombatSimulator, u: CombatUnit) -> void:
	for m: CombatUnit in sim.living(1):
		m.dead = true
	sim._spawn("goblin", u.pos + Vector2(9.0, 0))
	var far: CombatUnit = sim.units[-1]
	for w: String in ["again", "slip", "push", "stagger", "bleed"]:
		u.hero.fused_skills.assign(["form:sword:dodge:%s:plain:0" % w])
		u.special_cd.clear()
		var was: Array = [far.hp, far.pos, far.bleed, far.stagger, u.pos]
		Forms.on(sim, u, "dodge", far)
		same([far.hp, far.pos, far.bleed, far.stagger, u.pos], was, "%s: does not reach somebody far off" % w)
	far.dead = true
	var pack: Array[CombatUnit] = []
	for i: int in 4:
		sim._spawn("goblin", u.pos + Vector2(0.9, i * 0.2 - 0.4))
		pack.append(sim.units[-1])
		pack[-1].hp = 0.1
	var kills: int = int(u.hero.feats.get("kills", 0))
	u.hero.fused_skills.assign(["form:sword:kill:wide:plain:0"])
	u.special_cd.clear()
	for m: CombatUnit in pack:
		sim._strike(u, m, 1.0)
	same(int(u.hero.feats.get("kills", 0)) - kills, 4, "four goblins die once each")


func _a_school() -> void:
	var s: GameSession = _account()
	var m: HeroData = s.heroes[0]
	var p: HeroData = s.heroes[1]
	var q: HeroData = s.heroes[2]
	for h: HeroData in s.heroes:         # too tired to practise by themselves: _practice() looks at that
		h.fatigue = 100.0
	m.habits = Habits.sound({"ways": {"swarm": {"care": 0.6, "guard": 0.1}}})
	Folk.book(s)
	Schools.lesson(s, m, p)
	check(p.forming.is_empty() and Schools.all(s).is_empty(), "nobody can show what they do not have")
	var form: String = "form:sword:block:bleed:slow:3"
	m.fused_skills.append(form)
	p.personality_traits.assign(["Loyal", "Devout"])     # who do as they are shown
	for i: int in 3:
		Schools.lesson(s, m, p)
	check(int(p.forming["hours"]) == 3 and Schools.learning(p).contains("3 of"), "it takes hours, and the page counts them", Schools.learning(p))
	var back: HeroData = HeroData.from_dict(bytes_to_var(var_to_bytes(p.to_dict())))
	same(back.forming, p.forming, "half of it is in the save")
	for i: int in 5:
		Schools.lesson(s, m, p)
	check(p.fused_skills.has(form) and Schools.all(s).size() == 1, "then it is theirs, and there is a school")
	var id: String = Schools.of(s, form)
	var r: Dictionary = Schools.all(s)[id]
	check(r["founder_id"] == m.hero_id and r["ways"] == {"swarm": {"care": 0.6}}, "with a founder, and what that founder does most", str(r))
	check(Schools.pages(s)[0]["line"].contains(p.given_name()) and Schools.whence(s, p, form).contains(r["name"]), "the Archive and the page of the pupil say so")
	for i: int in 40:
		Schools.dawn(s)
	near(Habits.value(p, "swarm", "care"), 0.6 * Schools.rule("share"), "whoever belongs to it comes to fight like its founder, never all the way")
	check(Habits.why_text(p.habits["log"][-1]).contains("how it is done in"), "and can say where they have it from", Habits.why_text(p.habits["log"][-1]))
	same(HeroData.from_dict(p.to_dict()).habits["log"], p.habits["log"], "that reason is kept in a save")

	var own: String = Forms.varied(form, q, DeterministicStream.derive(3, "FORM", 9))
	check(own != form and Forms.sound(own) and Forms.part(own, 2) == Forms.part(form, 2), "somebody else does the same thing differently", own)
	q.fused_skills.append(own)
	q.handed[own] = {"from": m.given_name(), "from_id": m.hero_id, "school": id}
	var pupil: HeroData = s.heroes[3]
	pupil.personality_traits.assign(["Loyal", "Devout"])
	for i: int in 8:
		Schools.lesson(s, q, pupil)
	var branch: Dictionary = Schools.all(s)[Schools.of(s, own)]
	check(Schools.all(s).size() == 2 and branch["from"] == id and branch["name"] != r["name"], "taught on, it is a school of its own that knows where it came from", str(branch))

	pupil.forming = {"form": "form:sword:kill:wide:plain:0", "from": "x", "from_id": "gone", "hours": 3}
	var axe: HeroData = s.heroes[4]
	axe.fused_skills.clear()
	axe.weapon["kind"] = "axe"
	axe.skill_proficiencies[axe.main_skill()] = 600
	axe.personality_traits.assign(["Loyal", "Devout"])
	var other: String = Forms.in_hands(form, "axe")
	check(Forms.sound(other) and Forms.same(other, form) and Forms.in_hands(form, "bow") == "" and Schools.shows(m, axe).has(other), "what is shown with a sword is learned with an axe, not with a bow", other)
	for i: int in 8:
		Schools.lesson(s, m, axe)
	check(Forms.of(axe).size() == 1 and Schools.of(s, other) == id and Schools.people(s, id).has(axe), "and belongs to the same school", str(axe.fused_skills))
	axe.fused_skills.clear()
	s.heroes.erase(m)
	Schools.dawn(s)
	check(pupil.forming.is_empty(), "what nobody can show any more is not waited for")
	check(int(r["over"]) == 0, "a school outlives its founder")
	s.heroes.erase(p)
	Schools.dawn(s)
	check(int(r["over"]) == s.clock.day() and Schools.pages(s)[-1]["over"] > 0 and str(s.notes[-1]["text"]).contains(r["name"]), "and is over with the last who knew it", str(s.notes[-1]))
	Schools.all(s).erase(id)
	s.heroes[1].fused_skills.assign(["form:sword:edge:mend:slow:1"])
	Schools._home(s, s.heroes[1], "form:sword:edge:mend:slow:1", DeterministicStream.derive(1, "FORM", 1))
	check(Schools.all(s).size() == 2 and Schools.all(s).has("S2") and Schools.all(s).values().any(func(x: Dictionary) -> bool: return x["name"] == branch["name"]), "no school takes the place of another")
	var n: int = s.notes.size()
	Schools.dawn(s)
	check(s.notes.size() == n, "which is said once")
	Habits.paused = true
	check(Schools.learn(s, q).is_empty(), "with learning off nobody makes anything up")
	Habits.paused = false


func _practice() -> void:
	var s: GameSession = _account()
	for h: HeroData in s.heroes:
		h.fatigue = 0.0
		h.hunger = 0.0
	s.heroes[0].fused_skills.append("form:sword:block:bleed:slow:3")
	Schools.practice(s)
	var learning: Array = s.heroes.filter(func(h: HeroData) -> bool: return not h.forming.is_empty())
	check(learning.size() == 1, "one pair a morning practises by itself", str(learning.size()))
	for i: int in 7:
		Schools.practice(s)
	check(Schools.all(s).size() == 1 and learning[0].forming.is_empty() and Forms.of(learning[0]).size() == 1, "the same pair until it is learned, and there is a school")
	for i: int in 60:
		Schools.practice(s)
	check(s.heroes.all(func(h: HeroData) -> bool: return Forms.of(h).size() <= 2) and s.heroes.filter(func(h: HeroData) -> bool: return not Forms.of(h).is_empty()).size() >= 4, "in time it goes round, and nobody has more than two")


func _files() -> void:
	var s: GameSession = _account()
	s.heroes[0].fused_skills.append("form:sword:block:bleed:slow:3")
	for i: int in 8:
		Schools.lesson(s, s.heroes[0], s.heroes[1])
	var one: PackedByteArray = var_to_bytes(s.to_dict())
	check(var_to_bytes(GameSession.from_dict(bytes_to_var(one)).to_dict()) == one, "a house with a school comes back byte for byte")
	var old: Dictionary = bytes_to_var(one)
	(old["evolve"] as Dictionary).erase("schools")
	for h: Dictionary in old["heroes"]:
		h.erase("forming")
	check(Schools.pages(GameSession.from_dict(old)).is_empty(), "a save from before there were any loads")
	check(Schools.sound({"S1": {"name": 3}, 4: {}, "S2": {"name": "x", "weapon": "sword", "forms": ["form:sword:far:x:y:1"], "founder": "a", "founder_id": "b", "from": "", "day": 1, "taught": 1, "over": 0}}).is_empty() and Schools.sound([1]).is_empty(), "nonsense is left out")
	var h: Dictionary = s.heroes[0].to_dict()
	h["fused_skills"] = ["form:nothing:at:all:x:1", "form:sword:block:bleed:slow:3"]
	h["forming"] = {"form": 4}
	var read: HeroData = HeroData.from_dict(h)
	check(read.fused_skills.size() == 1 and read.forming.is_empty(), "and so is a technique that cannot be")
