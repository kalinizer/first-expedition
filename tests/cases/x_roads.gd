extends TestCase
## Eleven weapons, two roads for each, and techniques that change a fight.


func title() -> String:
	return "Weapons and roads: tables, choices, techniques in a fight"


func run() -> void:
	_tables()
	_every_effect_is_read()
	_choosing()
	_fusing()
	_blows()
	_company()
	_acts()
	_hands()
	_saves()
	finished = true


func _tables() -> void:
	var kinds: Dictionary = Tables.table("heroes")["weapons"]
	var skills: Dictionary = Tables.table("skills")["skills"]
	var wrong: Array[String] = []
	var techniques: Dictionary = {}
	for k: String in kinds:
		if not skills.has(kinds[k]["skill"]) or not Tables.table("heroes")["class_by_weapon"].has(k) or not Tables.table("heroes")["acts"].has(k):
			wrong.append(k + " has no skill, class or act")
		if not ForgeEngine.NAMES.has(k) or not RuinEngine.table()["blueprints"].has(k):
			wrong.append(k + " cannot be forged, plainly or from a plate")
		else:
			if not ModularSpriteAssembler.sheet_meta("sprites")["variants"].has("main_" + str(ForgeEngine.NAMES[k][0])):
				wrong.append(k + " has no picture")
		if UiKit.icon_texture(k) == null or Sound.versions(ArenaView.BLOWS.get(k, "nothing")).is_empty():
			wrong.append(k + " has no sound")
		if Roads.both(k).size() != 2:
			wrong.append(k + " does not have two roads")
		for r: Dictionary in Roads.both(k):
			if str(r.get("gives", "")) == "":
				wrong.append("%s does not say what it does" % r["id"])
			for id: String in [r["first"], r["second"]]:
				var f: Dictionary = SkillFusionGraph.fusion_row(id)
				techniques[id] = true
				if f.is_empty() or f["road"] != "%s/%s" % [k, r["id"]]:
					wrong.append("%s is not on %s/%s" % [id, k, r["id"]])
				for s: String in f.get("needs", {}):
					if not skills.has(s):
						wrong.append("%s needs %s" % [id, s])
			if not r["stat"] in ["strength", "dexterity", "intelligence", "stamina"]:
				wrong.append("%s leans on something that is not measured like the others" % r["id"])
			for t: String in r["traits"]:
				if Traits.row(t).is_empty():
					wrong.append("no trait " + t)
	check(wrong.is_empty(), "every weapon has a skill, a class, an act, a picture, a sound and two whole roads", "; ".join(wrong))
	check(kinds.size() == 11 and techniques.size() == 44, "11 weapons, 22 roads, %d techniques on them" % techniques.size())
	var seen: Dictionary = {}
	for star: int in 4:
		for job: Dictionary in Tables.table("heroes")["professions"][star]:
			seen[job["weapon"]] = true
	same(seen.size(), 11, "somebody arrives with each of them")


func _every_effect_is_read() -> void:
	var code: String = ""
	for dir: String in ["res://core", "res://core/hero", "res://core/combat", "res://core/citadel"]:
		for f: String in DirAccess.get_files_at(dir):
			if f.get_extension() == "gd":
				code += FileAccess.get_file_as_string(dir.path_join(f))
	var idle: Dictionary = {}
	var all: Array = []
	for f: Dictionary in Tables.table("skills")["fusions"]:
		all.append(f["effects"])
		if not code.contains("\"%s\"" % f["feat"]):
			idle[f["feat"]] = true
	for k: String in Roads.table()["roads"]:
		for r: Dictionary in Roads.both(k):
			all.append(r["effects"])
	for e: Dictionary in all:
		for key: String in e:
			if not code.contains("effect(\"%s\")" % key) and not code.contains("_from_company(u, \"%s\")" % key) and not code.contains("_from_company(t, \"%s\")" % key):
				idle[key] = true
	check(idle.is_empty(), "every effect and every deed in the tables is one the game knows", str(idle.keys()))


## Somebody with a weapon in hand and a known character.
func _with(s: GameSession, i: int, kind: String, points: int = 200) -> HeroData:
	var h: HeroData = s.heroes[i]
	h.weapon = {"name": "x", "kind": kind, "look": ForgeEngine.NAMES[kind][0], "quality": 1.0, "maker": "", "history": "", "bosses": 0}
	h.equipped_weapon_durability = 100.0
	h.skill_proficiencies = {h.main_skill(): points}
	h.roads.clear()
	h.fused_skills.clear()
	h.feats.clear()
	h.personality_traits.clear()
	h.artisan_lineage_hook = ""
	h.engraving_awake = false
	return h


func _choosing() -> void:
	var s: GameSession = account(801, 5)
	var h: HeroData = _with(s, 0, "hammer", 0)
	check(not s.choose_road(h.hero_id, "anvil")["ok"], "nobody can be sent down a road with a weapon they have never used")
	h.skill_proficiencies["basic_hammer"] = 40
	h.personality_traits.assign(["Stoic"])
	same(Roads.leaning(h), "anvil", "the stoic lean toward standing still")
	h.personality_traits.assign(["Hot-Blooded"])
	same(Roads.leaning(h), "breaker", "the hot-blooded do not")
	h.loyalty = 50.0
	check(s.choose_road(h.hero_id, "anvil")["ok"] and h.loyalty < 50.0, "being sent the other way costs a little loyalty")
	check(h.effect("damage_taken") < 0.0, "and the road counts at once")
	check(s.choose_road(h.hero_id, "breaker")["ok"], "minds can still be changed")
	h.fused_skills.append("crack_the_shell")
	check(not s.choose_road(h.hero_id, "anvil")["ok"], "until the first technique has woken")
	check(not s.choose_road(h.hero_id, "wall")["ok"], "and a hammer has no shield road")
	var o: HeroData = _with(s, 1, "wand", 100)
	SkillFusionGraph.practise(o, "lesser_charms", 60)
	check(not Roads.taken(o).is_empty(), "left alone, they decide for themselves")
	var power: float = o.effect("chill") + o.effect("crit")
	o.weapon["kind"] = "axe"
	check(Roads.taken(o).is_empty() and o.effect("chill") + o.effect("crit") < power, "a road belongs to one weapon")


func _fusing() -> void:
	var s: GameSession = account(802, 5)
	var a: HeroData = _with(s, 0, "sword")
	var b: HeroData = _with(s, 1, "sword")
	for h: HeroData in [a, b]:
		h.skill_proficiencies["basic_shield"] = 200
		h.skill_proficiencies["combat_instinct"] = 100
		h.feats = {"blocks": 99, "crits": 99}
	a.roads["sword"] = "wall"
	b.roads["sword"] = "edge"
	SkillFusionGraph.try_fuse(a)
	SkillFusionGraph.try_fuse(b)
	same([a.fused_skills, b.fused_skills], [["sword_shield_technique"] as Array[String], ["answering_cut"] as Array[String]], "two swordsmen who did the same things are not the same swordsman")
	var old: HeroData = _with(s, 2, "bow")
	old.fused_skills.append("gale_sniping")
	Roads.settle(old)
	same(old.roads["bow"], "hunt", "somebody from an older save is put on the road of what they already know")


func _fight(seed_value: int, kind: String, effects: Dictionary) -> GameSession:
	var s: GameSession = raid(seed_value)
	var u: CombatUnit = s.raid.living(0)[0]
	_with(s, s.heroes.find(u.hero), kind)
	u.hero.weapon["effects"] = effects
	s.raid._refresh(u)
	u.pos = Vector2(5, 4)
	return s


## Average of many blows on somebody who cannot die of them.
func _worth(kind: String, effects: Dictionary, setup: Callable) -> float:
	var s: GameSession = _fight(803, kind, effects)
	var u: CombatUnit = s.raid.living(0)[0]
	var m: CombatUnit = s.raid._spawn("goblin", Vector2(6, 4))
	var total: float = 0.0
	for i: int in 300:
		m.max_hp = 1000000.0
		m.hp = m.max_hp * 0.8
		m.pos = Vector2(6, 4)
		m.facing = Vector2.LEFT
		setup.call(s, u, m)
		var before: float = m.hp
		s.raid._strike(u, m, 1.0)
		total += before - m.hp
	return total / 300.0


func _blows() -> void:
	var still: Callable = func(_s: GameSession, _u: CombatUnit, _m: CombatUnit) -> void: pass
	var fresh: Callable = func(_s: GameSession, _u: CombatUnit, m: CombatUnit) -> void: m.hp = m.max_hp
	var failing: Callable = func(_s: GameSession, _u: CombatUnit, m: CombatUnit) -> void: m.hp = m.max_hp * 0.3
	var behind: Callable = func(_s: GameSession, _u: CombatUnit, m: CombatUnit) -> void: m.facing = Vector2.RIGHT
	var far: Callable = func(_s: GameSession, _u: CombatUnit, m: CombatUnit) -> void: m.pos = Vector2(11.5, 4)
	near(_worth("sword", {"first_blow": 0.33}, fresh) / _worth("sword", {}, fresh), 1.33, "the first cut is a third harder", 0.12)
	near(_worth("sword", {"first_blow": 0.33}, still) / _worth("sword", {}, still), 1.0, "and only the first", 0.09)
	near(_worth("axe", {"finish": 0.33}, failing) / _worth("axe", {}, failing), 1.33, "what is leaning goes down faster", 0.12)
	check(_worth("dagger", {"flank": 0.25}, behind) > _worth("dagger", {}, behind) * 1.08, "from behind counts for more")
	near(_worth("bow", {"far_power": 0.5}, far) / _worth("bow", {}, far), 1.5, "a long shot is a long shot", 0.15)
	check(_worth("sword", {"duel": 0.5}, still) > _worth("sword", {}, still) * 1.3, "one opponent at a time")

	var n: GameSession = _fight(803, "bow", {"near_power": 0.2})
	var archer: CombatUnit = n.raid.living(0)[0]
	var mark: CombatUnit = n.raid._spawn("goblin", Vector2(12, 4))
	check(n.raid._slot_pos(archer, mark, 0).distance_to(mark.pos) < 3.5, "an archer on the near road goes near")

	var s: GameSession = _fight(804, "dagger", {"bleed": 0.5})
	var u: CombatUnit = s.raid.living(0)[0]
	var m: CombatUnit = s.raid._spawn("goblin", Vector2(6, 4))
	m.max_hp = 500.0
	m.hp = 500.0
	s.raid._strike(u, m, 1.0)
	var after: float = m.hp
	var owed: float = m.bleed
	for i: int in 200:
		s.raid._tick_timers(m, 0.05)
	near(after - m.hp, owed, "an open cut costs exactly what it was worth", 0.01)
	near(owed / (500.0 - after), 0.5, "which is half of this one", 0.01)
	m.hp = 0.5
	m.bleed = 5.0
	var kills: int = u.hero.kills
	for i: int in 20:
		if m.active():
			s.raid._tick_timers(m, 0.05)
	check(m.dead and u.hero.kills == kills + 1, "and somebody who dies of it was killed by whoever made it")

	var w: CombatUnit = s.raid._spawn("goblin", Vector2(9, 4))
	var c: CombatUnit = s.raid._spawn("goblin", Vector2(9, 6))
	c.special_cd["chilled"] = 9.0
	for i: int in 10:
		s.raid._walk(w, Vector2(1, 4), 0.05, 1.0)
		s.raid._walk(c, Vector2(1, 6), 0.05, 1.0)
	check(9.0 - c.pos.x < (9.0 - w.pos.x) * 0.75, "the cold slows them")

	var f: GameSession = _fight(805, "fists", {})
	var b: CombatUnit = f.raid.living(0)[0]
	f.raid._wear(b, 500.0)
	near(b.hero.equipped_weapon_durability, 100.0, "fists do not wear out")
	check(CombatSimulator.finds_weak_point("hammer", "axe") and not CombatSimulator.finds_weak_point("fists", "axe"), "a hammer finds the cracked knee as well as an axe does")


func _company() -> void:
	var s: GameSession = raid(806)
	var a: CombatUnit = s.raid.living(0)[0]
	var b: CombatUnit = s.raid.living(0)[1]
	_with(s, s.heroes.find(a.hero), "staff")
	a.hero.weapon["effects"] = {"cover": 0.2, "lead": 0.1}
	a.pos = Vector2(5, 4)
	b.pos = Vector2(6, 4)
	for u: CombatUnit in s.raid.living(0).slice(2):
		u.pos = Vector2(5, 10)
	near(s.raid._from_company(b, "cover"), 0.2, "somebody beside them is covered")
	near(s.raid._from_company(a, "cover"), 0.0, "nobody covers themselves")
	b.pos = Vector2(12, 4)
	near(s.raid._from_company(b, "lead"), 0.0, "and it does not reach across the field")


func _acts() -> void:
	for kind: String in ["hammer", "twin", "crossbow", "wand", "fists"]:
		var s: GameSession = _fight(807, kind, {})
		var u: CombatUnit = s.raid.living(0)[0]
		for m: CombatUnit in s.raid.living(1):
			m.dead = true
		var foes: Array[CombatUnit] = []
		for at: Vector2 in [Vector2(6, 4), Vector2(6.9, 4.1)]:
			var m: CombatUnit = s.raid._spawn("goblin", at)
			m.max_hp = 900.0
			m.hp = 900.0
			foes.append(m)
		u.cooldown = 0.0
		u.special_cd["act"] = 0.0
		var did: bool = s.raid._act(u, foes[0], foes)
		var felt: bool = foes[0].hp < 900.0 or float(foes[0].special_cd.get("pinned", 0.0)) > 0.0
		check(did and felt, "%s: %s does something to somebody" % [kind, CombatSimulator.act_of(u.hero)["name"]])
		if kind in ["hammer", "fists"]:
			check(foes[0].stagger > 1.0, "and they are not going to answer at once")
		if kind == "crossbow":
			check(foes[1].hp < 900.0, "the bolt goes on into the next one")


func _hands() -> void:
	var s: GameSession = account(808, 5)
	var h: HeroData = s.heroes[0]
	s.citadel.armory.clear()
	for k: String in ["twin", "sword", "hammer"]:
		s.citadel.armory.append({"name": "x", "kind": k, "look": ForgeEngine.NAMES[k][0], "quality": 1.0, "maker": "", "history": "", "bosses": 0, "durability": 100.0})
	var held: Array[String] = []
	for i: int in 3:
		s.equip(h.hero_id, 0)
		held.append(h.visual["off"].left(9))
	check(held[0] == "off_sabre" and held[1] in ["off_round", "off_kite"] and held[2] == "", "a second blade, a shield, and both hands on the shaft", str(held))


func _saves() -> void:
	var s: GameSession = account(809, 5)
	s.heroes[0].roads["sword"] = "edge"
	var d: Dictionary = s.to_dict()
	same(GameSession.from_dict(d).heroes[0].roads, {"sword": "edge"}, "the road is saved")
	for h: Dictionary in d["heroes"]:
		h.erase("roads")
	check(GameSession.from_dict(d).heroes[0].roads.is_empty(), "an older save has nobody on one yet")
