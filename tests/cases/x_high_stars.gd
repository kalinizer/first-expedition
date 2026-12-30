extends TestCase
## Five and six stars: one condition, one act of their own, and a weapon that belongs to somebody.


func title() -> String:
	return "High stars: a will, an act, a weapon of their own"


func run() -> void:
	_terms()
	_settled()
	_acts()
	_asleep()
	_weapon()
	finished = true


func _base(people: int = 5) -> GameSession:
	var s: GameSession = account(2201, people)
	calm(s)
	s.decision = {}
	s.citadel.rations = 60.0
	for h: HeroData in s.heroes:
		raise_to(h, 12)
		h.stress = 0.0
		h.persistent_injuries.clear()
	return s


func _five(h: HeroData, trauma: String, kind: String = "") -> void:
	h.star_rank = 5
	h.trauma = trauma
	if kind != "":
		h.weapon["kind"] = kind


func _terms() -> void:
	var s: GameSession = _base()
	var h: HeroData = s.heroes[0]
	var o: HeroData = s.heroes[1]
	var all: Array[HeroData] = s.heroes.duplicate()
	h.trauma = "Plague-marked"
	o.add_injury("broken_arm") if Tables.table("injuries").has("broken_arm") else o.persistent_injuries.append(Tables.table("injuries").keys()[-1])
	same(HighStars.broken_by(h, all, h.hero_id), "", "somebody under five stars asks for nothing")
	_five(h, "Plague-marked")
	check(HighStars.broken_by(h, all, h.hero_id).contains(o.given_name()), "somebody hurt breaks the word of one who asked for that")
	o.persistent_injuries.clear()
	same(HighStars.broken_by(h, all, h.hero_id), "", "and nobody hurt keeps it")
	_five(h, "Mentor")
	o.level = 5
	check(HighStars.broken_by(h, all, h.hero_id) != "", "level 5 beside level 12 is not ready")
	o.level = 6
	same(HighStars.broken_by(h, all, h.hero_id), "", "level 6 is")
	_five(h, "Buried")
	o.stress = 61.0
	check(HighStars.broken_by(h, all, h.hero_id) != "", "stress over 60 is worn out")
	o.stress = 60.0
	same(HighStars.broken_by(h, all, h.hero_id), "", "60 is not")
	_five(h, "Orphaned")
	same(HighStars.broken_by(h, all, h.hero_id), "", "five go")
	check(HighStars.broken_by(h, all.slice(0, 4), h.hero_id).contains("4"), "four do not")
	_five(h, "Oathbroken")
	o.star_rank = 3
	check(HighStars.broken_by(h, all, o.hero_id) != "", "they follow nobody two stars below them")
	o.star_rank = 4
	same(HighStars.broken_by(h, all, o.hero_id), "", "one star below will do")
	h.trauma = "none of these"
	same(HighStars.term(h), HighStars.term(h), "without such a past it is still always the same one")
	for kind: String in Tables.table("heroes")["weapons"]:
		h.weapon["kind"] = kind
		check(HighStars.sign_id(h) != "", "there is an act for %s" % kind)


func _settled() -> void:
	var s: GameSession = _base()
	var h: HeroData = s.heroes[0]
	_five(h, "Orphaned")
	h.loyalty = 50.0
	h.stress = 10.0
	var some: Array[HeroData] = [h]
	same(HighStars.settle(some, []).size(), 0, "a word that was kept needs no words")
	check(h.loyalty > 50.0 and h.stress == 10.0, "and it is worth some loyalty")
	h.loyalty = 50.0
	same(HighStars.settle(some, [h.hero_id]).size(), 1, "a broken one is said aloud")
	check(h.loyalty < 50.0 and h.stress > 10.0, "and costs loyalty and sleep")


func _fight(kind: String, broken: bool = false) -> GameSession:
	var s: GameSession = _base()
	_five(s.heroes[0], "Orphaned", kind)
	var squad: Array[String] = ids(s)
	if broken:
		squad = squad.slice(0, 4)
	check(s.start_expedition(1, squad, squad[0])["ok"], "%s: they go" % kind)
	return s


func _acts() -> void:
	for kind: String in ["sword", "axe", "bow", "satchel"]:
		var s: GameSession = _fight(kind)
		var sim: CombatSimulator = s.raid
		var u: CombatUnit = sim.living(0).filter(func(x: CombatUnit) -> bool: return x.hero == s.heroes[0])[0]
		var foes: Array[CombatUnit] = sim.living(1)
		if foes.is_empty():
			check(false, "%s: there is somebody to fight" % kind)
			continue
		foes[0].pos = u.pos + Vector2(1.0, 0.0)
		check(not HighStars.act(sim, u, foes), "%s: not while all is well" % kind)
		for a: CombatUnit in sim.living(0).slice(1, 3):
			a.hp = a.max_hp * 0.3
		var other: CombatUnit = sim.living(0)[1]
		var before: float = foes[0].hp
		check(HighStars.act(sim, u, foes), "%s: when two are badly hurt" % kind)
		match kind:
			"sword":
				check(float(other.special_cd["walled"]) > 0.0 and not u.special_cd.has("walled"), "the others are behind the wall, the wall is not")
			"axe":
				check(foes[0].hp < before or foes[0].dead, "whoever is near is hit")
			"bow":
				check(foes.all(func(m: CombatUnit) -> bool: return m.stagger >= 0.8), "everybody stops")
			"satchel":
				near(other.hp / other.max_hp, 0.5, "a fifth of their health comes back", 0.03)
		u.special_cd["sign"] = 0.0
		check(not HighStars.act(sim, u, foes), "%s: and never twice in one fight" % kind)


func _asleep() -> void:
	var s: GameSession = _fight("sword", true)
	same(s.raid.slighted, [s.heroes[0].hero_id] as Array[String], "four went although they asked for five")
	var u: CombatUnit = s.raid.living(0).filter(func(x: CombatUnit) -> bool: return x.hero == s.heroes[0])[0]
	u.hp = u.max_hp * 0.2
	check(not HighStars.act(s.raid, u, s.raid.living(1)), "so their act stays asleep")
	var again: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	same(again.raid.slighted, s.raid.slighted, "a save in the middle of the fight remembers it")


func _weapon() -> void:
	var s: GameSession = _base()
	var h: HeroData = s.heroes[0]
	var o: HeroData = s.heroes[1]
	var bare: float = h.effect("power")
	same(HighStars.killed_with(h), "", "one boss is not enough")
	HighStars.killed_with(h)
	same(HighStars.killed_with(h), "own", "three make it theirs")
	near(h.effect("power") - bare, 0.06, "and it gives them a little more")
	same(HighStars.killed_with(h), "", "that is said once")
	var plain: float = o.effect("power")
	var was: Dictionary = o.weapon
	o.weapon = h.weapon
	check(HighStars.weapon_line(o).contains("does not know them"), "in another hand it sleeps")
	near(HighStars.weapon_effect(o, "power"), 0.0, "and gives nothing")
	same(HighStars.killed_with(o), "wakes", "until it has killed a boss there too")
	near(HighStars.weapon_effect(o, "power"), 0.06, "then it does")
	o.weapon = was
	near(o.effect("power"), plain, "their old one is as it was")
	same(HighStars.weapon_line(o), "", "and there is nothing to say about it")
