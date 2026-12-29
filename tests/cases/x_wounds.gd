extends TestCase
## Death that stays, wounds that take days, and the screens that say so.

var path_: String = "user://suite_wounds_%d.sav" % OS.get_process_id()


func title() -> String:
	return "Wounds, recovery, death and grief"


func run() -> void:
	_grades()
	_healing()
	_going_up_hurt()
	_marks()
	_words()
	_old_saves()
	_no_way_back()
	_grief()
	_funeral()
	IronmanSerializer.erase(path_)
	await _screens()
	finished = true


func _grades() -> void:
	var s: GameSession = account(301)
	var h: HeroData = s.heroes[0]
	h.artisan_lineage_hook = ""
	h.add_injury("maimed_arm")
	near(h.effect("power"), -0.30, "a serious wound costs exactly what the table says", 0.001)
	var by_grade: Array[float] = []
	var hours: Array[float] = []
	for g: int in [1, 2, 3]:
		var o: HeroData = HeroData.from_dict(s.heroes[1].to_dict())
		o.artisan_lineage_hook = ""
		var whole: float = o.max_hp()
		o.add_injury("fractured_rib", g)
		by_grade.append(whole - o.max_hp())
		hours.append(float(o.injury_hours["fractured_rib"]))
	check(by_grade[0] < by_grade[1] and by_grade[1] < by_grade[2] and hours[0] < hours[1] and hours[1] < hours[2], "a grave wound costs more and lasts longer than a serious one, a light one less")
	# Many rolls: the cause decides the kind, how close it was decides how bad
	var count: Dictionary = {0.33: [0, 0, 0], 0.05: [0, 0, 0]}
	var burnt: bool = true
	for low: float in count:
		for i: int in 600:
			var r: Dictionary = WoundRules.roll(s.heroes[2], low, [{"kind": "fire", "by": "Goblin Shaman"}] as Array[Dictionary], DeterministicStream.derive(9, "RAID", i))
			count[low][int(r["grade"]) - 1] += 1
			burnt = burnt and WoundRules.row(r["id"])["kind"] == "fire"
	check(burnt, "a shaman leaves burns")
	check(count[0.05][2] > count[0.33][2] * 3 and count[0.33][0] > count[0.05][0], "the closer it was, the worse the wound", str(count))
	for id: String in Tables.table("injuries"):
		if not (WoundRules.rules()["marks"] as Dictionary).has(WoundRules.row(id)["mark"]) or WoundRules.words(WoundRules.row(id)["effects"]) == "":
			check(false, "%s has a mark and an effect in words" % id)
	var post: HeroData = s.heroes[3]
	post.add_injury("broken_arm")
	var no_forge: Dictionary = s.assign_hero_to_station(post.hero_id, "smithy")
	check(not no_forge["ok"] and str(no_forge["reason"]).contains("broken arm"), "a broken arm cannot hold a hammer", str(no_forge))
	check(s.assign_hero_to_station(post.hero_id, "mess")["ok"], "but it can stir a pot")


func _healing() -> void:
	var s: GameSession = account(302, 8)
	for h: HeroData in s.heroes:
		h.artisan_lineage_hook = ""
		h.engraving_awake = false
	var a: HeroData = s.heroes[0]
	a.add_injury("fractured_rib")
	s.assign_hero_to_station(a.hero_id, "yard")
	var work: float = s.recovery_hours(a)
	s.assign_hero_to_station(a.hero_id, "barracks")
	var rest: float = s.recovery_hours(a)
	s.assign_hero_to_station(a.hero_id, "infirmary")
	var cot: float = s.recovery_hours(a)
	check(cot < rest and rest < work, "a cot is faster than a bed, and a bed is faster than work", "%s %s %s" % [cot, rest, work])
	check(s.recovery_text(a) == "2 days" and s.recovery_line(a) == "Back on their feet in 2 days", "and the time left is said in plain words", s.recovery_line(a))
	check(s.assign_hero_to_station(s.heroes[1].hero_id, "infirmary")["ok"] and s.healer() == s.heroes[1] and s.recovery_hours(a) < cot, "someone with bandages makes it faster")
	check(not s.assign_hero_to_station(s.heroes[2].hero_id, "infirmary")["ok"], "one of them is enough")
	var tended: float = s.recovery_hours(a)
	s.citadel.levels["mess"] = 3
	check(s.recovery_hours(a) < tended and s.cots() == 5, "so does a better Mess Hall, and it has more cots")
	s.citadel.levels["mess"] = 1
	# The promise holds: count the hours it really takes
	var promised: float = s.recovery_hours(a)
	var n: int = 0
	while not a.persistent_injuries.is_empty() and n < 500:
		s.decision = {}
		s.advance_hour()
		n += 1
	check(absf(n - promised) <= 1.0, "they are up in the time that was promised", "%d hours, promised %.1f" % [n, promised])
	check(a.station == "barracks" and a.lasting_marks.is_empty() and a.injury_grade.is_empty() and s.recovery_text(a) == "", "out of the cot by themselves, with nothing left of it")
	# Cots run out
	for i: int in range(2, 6):
		s.heroes[i].add_injury("deep_gash", 1 + i % 3)
		var r: Dictionary = s.assign_hero_to_station(s.heroes[i].hero_id, "infirmary")
		if i == 5:
			check(not r["ok"] and s.patients().size() == 3 and s.recovery_text(s.heroes[5]) != "", "the fourth patient finds every cot taken and heals slowly in bed", str(r))


func _going_up_hurt() -> void:
	var s: GameSession = account(303)
	calm(s)
	var h: HeroData = s.heroes[0]
	h.add_injury("torn_leg", WoundRules.GRAVE)
	near(WoundRules.risk(h), 0.45, "the warning before the door states the risk", 0.001)
	h.braced.append("torn_leg")
	near(WoundRules.risk(h), 0.35, "a brace lowers it", 0.001)
	h.braced.clear()
	check(not h.combat_ready(), "a grave wound does not count as fit to fight")
	var worse: int = 0
	var tries: int = 400
	var c: GameSession = GameSession.from_dict(s.to_dict())
	for i: int in tries:
		c.heroes[0] = HeroData.from_dict(h.to_dict())
		c.raid_start = {h.hero_id: {"wounds": ["torn_leg"]}}
		c.hero(h.hero_id).injury_hours["torn_leg"] = 5.0
		var st: Dictionary = c._strain(c.hero(h.hero_id), DeterministicStream.derive(7, "RAID", i))
		worse += int(st["worse"] == "torn_leg")
		if st["worse"] != "" and worse == 1:
			check(st["mark"] == "limp" and c.hero(h.hero_id).lasting_marks == (["limp"] as Array[String]) and float(c.hero(h.hero_id).injury_hours["torn_leg"]) > 100.0,
				"torn open, it starts over and leaves a limp")
	check(absf(worse / float(tries) - 0.45) < 0.07, "and the risk is the one that was stated", "%d of %d" % [worse, tries])
	check(s.start_expedition(1, ids(s), h.hero_id)["ok"], "the Master may still send them")


func _marks() -> void:
	var h: HeroData = account(304).heroes[0]
	h.artisan_lineage_hook = ""
	h.engraving_awake = false
	h.add_injury("broken_arm", WoundRules.GRAVE)
	h.heal_injuries(1000.0)
	check(h.lasting_marks == (["weak_grip"] as Array[String]) and is_equal_approx(h.effect("power"), -0.07 + float((h.weapon.get("effects", {}) as Dictionary).get("power", 0.0))), "a grave wound nobody treated leaves a mark for good")
	h.add_injury("concussion", WoundRules.GRAVE)
	h.see_to_wounds()
	h.heal_injuries(1000.0)
	same(h.lasting_marks.size(), 1, "a grave wound that was treated does not")
	for i: int in 3:
		h.add_injury("concussion", WoundRules.LIGHT)
		h.heal_injuries(1000.0)
	check(h.lasting_marks.has("lost_nerve"), "being hit on the head again and again does")
	var back: HeroData = HeroData.from_dict(h.to_dict())
	check(back.lasting_marks == h.lasting_marks and back.wound_count == h.wound_count, "and it is saved")


func _words() -> void:
	same(WoundRules.span(24.0), "1 day", "a day is a day")
	same(WoundRules.span(24.5), "2 days", "a little more is two")
	same(WoundRules.span(0.4), "1 hour", "the last stretch is an hour")
	var s: GameSession = account(305)
	var h: HeroData = s.heroes[0]
	h.add_injury("deep_gash", WoundRules.LIGHT, "Goblin Raider, Floor 2")
	h.add_injury("mauled_leg", WoundRules.GRAVE)
	var w: Array[Dictionary] = s.wounds_of(h)
	check(w.size() == 2 and w[0]["id"] == "mauled_leg" and w[0]["severity"] == "Grave" and w[1]["from"] == "Goblin Raider, Floor 2" and int(w[0]["days_left"]) >= 5 and not w[0]["treated"], "wounds are listed worst first, with days, cause and care", str(w))
	check(h.wound_layers() == (["grime_worn", "wound_body", "grime_blood", "wound_leg"] as Array[String]) and h.mood() == "hurt", "they show on the body and on the face", str(h.wound_layers()))
	h.see_to_wounds()
	check(not h.wound_layers().has("grime_blood"), "clean once they are bandaged")
	same(s.heroes[1].mood(), "calm", "someone well looks it")
	var grown: bool = true
	for o: HeroData in s.heroes:
		grown = grown and o.age() >= 20 and o.age() < 70 and o.arrived_day == 1
	check(grown, "everyone is grown, and the day they came is written down")


func _old_saves() -> void:
	for f: String in ["base", "raid"]:
		var d: Dictionary = IronmanSerializer.read("res://tests/fixtures/save_0_1_%s.sav" % f)["data"]
		(d["heroes"][0]["persistent_injuries"] as Array).assign(["fractured_rib"])
		d["heroes"][0]["injury_hours"] = {"fractured_rib": 30.0}
		var s: GameSession = GameSession.from_dict(d)
		var w: Array[Dictionary] = s.wounds_of(s.heroes[0])
		check(w.size() == 1 and w[0]["severity"] == "Serious" and s.recovery_line(s.heroes[0]).begins_with("Back on their feet in"), "a 0.1 %s save with a wound in it opens, and the wound counts as serious" % f)
		if s.raid != null:
			while s.raid.outcome == "":
				s.raid.tick()
			check(s.finish_expedition()["ok"], "and its fight can still be finished")


# ------------------------------------------------------------------ permadeath

static func _copy(from: String, to: String) -> void:
	var f: FileAccess = FileAccess.open(to, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(from))
	f.close()


static func _dead_in(data: Dictionary, id: String) -> bool:
	for row: Dictionary in data["memorial"]["fallen"]:
		if row["id"] == id:
			return true
	if (data["raid"] as Dictionary).is_empty():
		return not (data["heroes"] as Array).any(func(h: Dictionary) -> bool: return h["hero_id"] == id)
	for d: Dictionary in data["raid"]["drops"]:
		if d["hero"] == id:
			return true
	return false


## Every way of closing, copying and reopening that a person holding the phone could try.
func _no_way_back() -> void:
	var g: Node = suite.root.get_node("GameState")
	var kept: Array = [g.slot, g.session, g.autosave, g.paused]
	g.slot = path_
	g.autosave = true
	g.paused = false
	IronmanSerializer.erase(path_)
	g.new_account(74, "Standard")
	for i: int in 5:
		g.summon("normal")
	calm(g.session)
	g.session.floors_cleared = 2
	g.commit()
	_copy(path_, path_ + ".before")
	g.start_expedition(3, ids(g.session), g.session.heroes[0].hero_id)
	var alive_copy: String = path_ + ".alive"
	while g.session.raid.outcome == "" and g.session.raid.drops.is_empty():
		_copy(path_, alive_copy)              # the last save in which everybody still lived
		g.advance_raid(CombatSimulator.DT)
	check(not g.session.raid.drops.is_empty(), "somebody dies on Floor 3")
	var id: String = g.session.raid.drops[0]["hero"]
	check(_dead_in(IronmanSerializer.read(path_)["data"], id) and _dead_in(IronmanSerializer.read(path_ + IronmanSerializer.SEAL)["data"], id),
		"killed mid fight: the death is in both files before the screen has drawn it")

	# Killed during the save of the death: whatever is on disk, the fight goes on and ends in the same death
	var final_slot: PackedByteArray = FileAccess.get_file_as_bytes(path_)
	_copy(alive_copy, path_)
	var half: FileAccess = FileAccess.open(path_ + ".tmp", FileAccess.WRITE)
	half.store_buffer(final_slot.slice(0, final_slot.size() / 2))
	half.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path_ + IronmanSerializer.SEAL))
	g.session = null
	check(g.load_account(), "killed while the death was being written: the save opens")
	while g.session.raid.outcome == "" and g.session.raid.drops.is_empty():
		g.advance_raid(CombatSimulator.DT)
	same(g.session.raid.drops[0]["hero"] if not g.session.raid.drops.is_empty() else "", id, "and the same person falls at the same moment")

	# The old file put back over the new one
	for copy: Array in [[alive_copy, "from the moment before"], [path_ + ".before", "from before the door"]]:
		_copy(copy[0], path_)
		g.session = null
		check(g.load_account() and g.session.raid != null and _dead_in(g.session.to_dict(), id), "a save copied back %s changes nothing" % copy[1])
		check(str(g.session.notes[-1]["text"]).contains("did not take"), "and the log says so")
	# The slot thrown away or damaged
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path_))
	g.session = null
	check(g.has_save() and g.load_account() and _dead_in(g.session.to_dict(), id), "deleting the save does not help either")
	var junk: FileAccess = FileAccess.open(path_, FileAccess.WRITE)
	junk.store_string("not a save")
	junk.close()
	g.session = null
	check(g.load_account() and _dead_in(g.session.to_dict(), id), "nor does breaking it")

	# Home, and closed again in the middle of the death scene
	while g.session.raid.outcome == "":
		g.advance_raid(CombatSimulator.DT)
	g.session = null
	check(g.load_account() and g.session.raid != null and g.session.raid.outcome != "", "closed after the last blow, the finished fight is still there")
	g.finish_expedition()
	g.session = null
	check(g.load_account() and g.session.hero(id) == null and not g.session.memorial.of(id).is_empty() and not g.session.report.has("funeral"),
		"closed during the death scene: they are gone, their name is on the wall, and the scene comes back")
	_copy(alive_copy, path_)
	g.session = null
	check(g.load_account() and g.session.hero(id) == null, "and the old file still does not bring them back")
	var both: Dictionary = g.session.to_dict()
	var ghost: HeroData = HeroData.from_dict(g.session.heroes[0].to_dict()) if not g.session.heroes.is_empty() else HeroData.new()
	ghost.hero_id = id
	both["heroes"].append(ghost.to_dict())
	check(GameSession.from_dict(both).hero(id) == null, "nobody can be on the roster and on the wall at once")
	# A new account is a new account
	g.new_account(75, "Standard")
	g.session = null
	check(g.load_account() and g.session.root == 75, "registering again starts over for real")
	for tail: String in [".alive", ".before"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path_ + tail))
	g.slot = kept[0]
	g.session = kept[1]
	g.autosave = kept[2]
	g.paused = kept[3]


# ------------------------------------------------------------------ grief

## A fight on Floor 1 in which one of five falls, however the seed rolled.
static func lost_one(seed_value: int) -> GameSession:
	var s: GameSession = raid(seed_value, 1)
	for i: int in 200:
		s.raid.tick()
	if s.raid.drops.is_empty():
		s.raid._kill_hero(s.raid.living(0)[0], "Goblin Raider")
	while s.raid.outcome == "":
		s.raid.tick()
	return s


func _grief() -> void:
	var s: GameSession = account(306, 6)
	calm(s)
	s.bonds.ties.clear()
	for i: int in 6:
		s.heroes[i].home_dimension_id = s.atlas[i].dimension_id
	var dead: HeroData = s.heroes[0]
	s.bonds.bind(dead, s.heroes[1], "bonded", "Friends", "")
	s.bonds.bind(dead, s.heroes[2], "sworn_enemies", "Old Colours", "")
	s.heroes[3].home_dimension_id = dead.home_dimension_id
	s.raid_squad.assign([dead.hero_id, s.heroes[4].hero_id])
	var loyal: Array = s.heroes.map(func(h: HeroData) -> float: return h.loyalty)
	var tense: Array = s.heroes.map(func(h: HeroData) -> float: return h.stress)
	var took: Array[Dictionary] = Grief.spread(s, dead)
	same(took.map(func(r: Dictionary) -> String: return r["kind"]), ["friend", "rival", "compatriot", "squad", "settlement"], "a friend, an enemy, a countryman, a comrade and a stranger each take it their own way")
	check(loyal[1] - s.heroes[1].loyalty > loyal[5] - s.heroes[5].loyalty and s.heroes[1].stress - tense[1] > s.heroes[5].stress - tense[5], "the friend is hit hardest and blames you most")
	check(int(s.mourning[s.heroes[1].hero_id]) > int(s.mourning[s.heroes[2].hero_id]) and s.heroes[2].loyalty > s.heroes[5].loyalty, "the rival mourns least")
	check(took.all(func(r: Dictionary) -> bool: return not str(r["line"]).contains("{") and str(r["line"]).ends_with(".")), "every line is filled in")
	for i: int in 40:
		var h: HeroData = account(400 + i, 1).heroes[0]
		if Grief.last_words(h) == "":
			check(false, "everybody has last words")


func _funeral() -> void:
	var s: GameSession = lost_one(700)
	var r: Dictionary = s.finish_expedition()["report"]
	var row: Dictionary = s.memorial.of(r["dead"][0]["id"])
	check(row["how"] != "" and not str(row["how"]).contains("{") and row["last_words"] != "" and int(row["age"]) >= 20 and int(row["days"]) >= 1 and not (row["mourners"] as Array).is_empty(), "the wall knows how they died, what they said and who misses them", str(row))
	s.citadel.rations = 10.0
	var h: HeroData = s.heroes[0]
	h.stress = 50.0
	h.loyalty = 40.0
	check(s.hold_funeral("honours")["ok"] and is_equal_approx(s.citadel.rations, 6.0) and h.stress < 50.0 and h.loyalty > 40.0, "a funeral costs four rations and helps")
	check(not s.hold_funeral("honours")["ok"], "one funeral is enough")
	check(not account(307).hold_funeral("words")["ok"], "and nobody can be buried who is not dead")


# ------------------------------------------------------------------ screens

func _screens() -> void:
	pass
