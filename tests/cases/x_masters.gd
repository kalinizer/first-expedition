extends TestCase
## Learning from a person: who teaches whom, what is handed on, and what is lost with either of them.


func title() -> String:
	return "Masters: lessons, a technique handed on, what the dead take with them"


func run() -> void:
	_who()
	_asking()
	_alone_together()
	_lessons()
	_trade()
	_handed_on()
	_other_road()
	_better()
	_teacher_dies()
	_too_early()
	_pupil_dies()
	_lost()
	_trial_keeps_quiet()
	_saved()
	_same_days()
	finished = true


## Six people with nothing between them. The first is good with a spear, the second has just picked one up, the rest carry other things.
func _school(seed_value: int) -> Array:
	var s: GameSession = account(seed_value, 6)
	calm(s)
	s.decision = {}
	s.bonds.ties.clear()
	s.bonds.closeness.clear()
	for i: int in s.heroes.size():
		var h: HeroData = s.heroes[i]
		var kind: String = "spear" if i < 2 else ["sword", "axe", "bow", "staff"][i - 2]
		h.weapon = {"name": "x", "kind": kind, "look": ForgeEngine.NAMES[kind][0], "quality": 1.0, "maker": "", "history": "", "bosses": 0}
		h.personality_traits.clear()
		h.fused_skills.clear()
		h.roads.clear()
		h.feats.clear()
		h.persistent_injuries.clear()
		h.skill_proficiencies = {h.main_skill(): 400 if i == 0 else 0}
		h.station = "barracks"
		h.hunger = 10.0
		h.fatigue = 10.0
	return [s, s.heroes[0], s.heroes[1]]


func _begin(seed_value: int) -> Array:
	var x: Array = _school(seed_value)
	Masters.begin(x[0], x[1], x[2], "basic_spear")
	return x


## One lesson, without the rest of the day.
func _lesson(x: Array, hours: int = 1) -> void:
	x[0].clock.hours += posmod(8 - x[0].clock.hour_of_day(), 24)
	for i: int in hours:
		Masters.hour(x[0], Masters.now(x[0]))


## As the Tower does it: written down first, then off the roster.
func _die(s: GameSession, h: HeroData) -> void:
	s.memorial.record_death(h, "Ashfall", s.clock.day(), "a goblin", 1, {"mourners": s._grieve(h, "")})
	s._remove(h)
	s.bonds.forget(h.hero_id)


func _said(s: GameSession, words: String) -> bool:
	return s.notes.any(func(n: Dictionary) -> bool: return str(n["text"]).contains(words))


func _who() -> void:
	var x: Array = _school(1101)
	var s: GameSession = x[0]
	var m: HeroData = x[1]
	var p: HeroData = x[2]
	same(Masters.subject(m, p).get("what", ""), "basic_spear", "somebody good with a spear can show it to somebody who is not")
	check(Masters.subject(p, m).is_empty() and Masters.subject(m, s.heroes[2]).is_empty() and Masters.subject(m, m).is_empty(), "not the other way round, not with another weapon, and not to themselves")
	p.skill_proficiencies["basic_spear"] = 330
	check(Masters.subject(m, p).is_empty(), "and not to somebody nearly as good")
	p.skill_proficiencies["basic_spear"] = 0
	var sub: Dictionary = Masters.subject(m, p)
	var plain: float = Masters.score(s, m, p, sub)
	m.personality_traits.assign(["Patient"])
	check(Masters.score(s, m, p, sub) > plain, "patient people like it more")
	m.personality_traits.assign(["Hollow"])
	check(Masters.score(s, m, p, sub) < plain, "hollow ones less")
	m.personality_traits.clear()
	s.bonds.bind(m, p, "bonded", "t", "t")
	check(Masters.score(s, m, p, sub) > plain, "and a friend most of all")
	same(Masters.refusal(s, m, p), "", "nothing in the way")
	s.bonds.ties[0]["type"] = "sworn_enemies"
	s.bonds.ties[0]["settled"] = false
	check(Masters.refusal(s, m, p) != "", "an enemy is not taught")
	s.bonds.ties.clear()
	m.personality_traits.assign(["Reckless"])
	p.personality_traits.assign(["Cautious"])
	check(Masters.refusal(s, m, p) != "", "nor is somebody they cannot stand")
	p.personality_traits.clear()
	m.personality_traits.assign(["Lone Wolf"])
	check(Masters.refusal(s, m, p) != "", "somebody who works alone says no to strangers")
	s.bonds.bind(m, p, "bonded", "t", "t")
	same(Masters.refusal(s, m, p), "", "and yes to a friend")


func _asking() -> void:
	var x: Array = _school(1102)
	var s: GameSession = x[0]
	same(Masters.offer(s, x[2]).get("id", ""), x[1].hero_id, "the dossier knows whom to ask")
	check(Masters.offer(s, x[1]).is_empty(), "and that nobody can show the best one anything")
	check(not s.ask_to_teach(x[1].hero_id)["ok"], "so asking for them does nothing")
	x[1].personality_traits.assign(["Reckless"])
	x[2].personality_traits.assign(["Cautious"])
	var r: Dictionary = s.ask_to_teach(x[2].hero_id)
	check(r["ok"] and not r["taken"] and x[2].lessons.is_empty(), "somebody who cannot stand them says no", str(r))
	same(Masters.refused(s, x[2]), r["line"], "the dossier goes on saying so")
	check(Masters.offer(s, x[2]).is_empty(), "and nobody is asked twice in a row")
	s.clock.hours += 24 * int(Masters.table()["ask_again"])
	x[1].personality_traits.clear()
	check(s.ask_to_teach(x[2].hero_id)["taken"], "a week later the answer can be another")
	same(Masters.pupil_of(s, x[1].hero_id), x[2], "and then they have a pupil")
	check(Masters.offer(s, x[2]).is_empty(), "one teacher at a time")


func _alone_together() -> void:
	var x: Array = _school(1103)
	var s: GameSession = x[0]
	for i: int in 12:
		s.clock.hours += 24
		Masters.dawn(s)
	check(x[2].lessons.is_empty(), "two strangers do not start by themselves")
	s.bonds.bind(x[1], x[2], "bonded", "t", "t")
	x[1].personality_traits.assign(["Patient"])
	var days: int = 0
	while x[2].lessons.is_empty() and days < 20:
		s.clock.hours += 24
		Masters.dawn(s)
		days += 1
	check(not x[2].lessons.is_empty() and days < 12, "two friends do, without anybody asking", "%d days" % days)


func _lessons() -> void:
	var x: Array = _begin(1104)
	var s: GameSession = x[0]
	s.clock.hours += posmod(8 - s.clock.hour_of_day(), 24)
	same(Masters.now(s), {x[1].hero_id: "Train", x[2].hero_id: "Train"}, "at eight both of them are in the yard")
	x[1].fatigue = 95.0
	check(Masters.now(s).is_empty(), "not when one of them can hardly stand")
	x[1].fatigue = 10.0
	x[2].add_injury("deep_gash", Wounds.SERIOUS)
	check(Masters.now(s).is_empty(), "or is badly hurt")
	x[2].persistent_injuries.clear()
	s.clock.hours += 4
	check(Masters.now(s).is_empty(), "and not all day")
	# The same day twice, once with a teacher
	var got: Array[int] = []
	for taught: bool in [true, false]:
		var y: Array = _begin(1104) if taught else _school(1104)
		y[0].advance_hour()
		while y[0].clock.hour_of_day() != 11:
			y[0].advance_hour()
			y[0].decision = {}
		got.append(int(y[2].skill_proficiencies["basic_spear"]))
	check(got[0] >= got[1] + 40, "a pupil gets further in a morning", str(got))


func _trade() -> void:
	var x: Array = _school(1105)
	var s: GameSession = x[0]
	var m: HeroData = s.heroes[2]
	var p: HeroData = s.heroes[3]
	for h: HeroData in [m, p]:
		h.station = "smithy"
		h.artisan_aptitudes["blacksmithing"] = 80 if h == m else 10
	check(Masters.subject(m, p).is_empty(), "nobody knows yet what those hands can do")
	m.feats["tried_blacksmithing"] = 8
	same(Masters.subject(m, p).get("what", ""), "blacksmithing", "a good smith can teach whoever stands beside them")
	Masters.begin(s, m, p, "blacksmithing")
	_lesson(x, 10)
	same(int(p.artisan_aptitudes["blacksmithing"]), 14, "and the hands get better")
	p.station = "mess"
	Masters.dawn(s)
	check(p.lessons.is_empty(), "until one of them works somewhere else")


func _handed_on() -> void:
	var x: Array = _begin(1106)
	var s: GameSession = x[0]
	var p: HeroData = x[2]
	x[1].fused_skills.assign(["braced_haft", "berserk"])
	x[1].roads["spear"] = "line"
	x[1].skill_proficiencies["basic_spear"] = 5000
	_lesson(x)
	same(p.lessons["art"], "", "nobody is shown a technique on the first day")
	p.skill_proficiencies["basic_spear"] = 60
	_lesson(x)
	same([p.lessons["art"], p.roads.get("spear", "")], ["braced_haft", "line"], "then the one of their teacher's road, and that is their road now")
	p.skill_proficiencies["basic_spear"] = 0
	_lesson(x, 4)
	check(not p.fused_skills.has("braced_haft") and int(p.lessons["learned"]) == 4, "it takes time")
	check(Masters.lines(s, p).any(func(l: String) -> bool: return l.contains("Braced Haft") and l.contains("4 of 10")), "the dossier says how far they are", str(Masters.lines(s, p)))
	p.skill_proficiencies["basic_spear"] = 200
	_lesson(x, 6)
	check(p.fused_skills.has("braced_haft") and int(p.feats.get("first_blows", 0)) == 0, "and is theirs without the deed it asks for")
	same(p.handed["braced_haft"], {"from": x[1].given_name(), "from_id": x[1].hero_id}, "it says whose it was")
	x[1].fused_skills.append("no_further")
	p.skill_proficiencies["basic_spear"] = 500
	_lesson(x, 14)
	check(not p.fused_skills.has("no_further") and p.lessons["art"] == "", "one technique, not all of them")
	check(not p.fused_skills.has("berserk"), "and never what only surviving teaches")


func _other_road() -> void:
	var x: Array = _begin(1107)
	x[1].fused_skills.assign(["braced_haft"])
	x[1].roads["spear"] = "line"
	x[2].roads["spear"] = "point"
	x[2].skill_proficiencies["basic_spear"] = 200
	_lesson(x, 14)
	check(not x[2].fused_skills.has("braced_haft") and x[2].roads["spear"] == "point", "nobody is taught the other road")
	check(Masters.lines(x[0], x[2]).any(func(l: String) -> bool: return l.contains("the other way")), "and the dossier says why")
	x[2].roads.clear()
	_lesson(x, 3)
	same(int(x[2].lessons["learned"]), 2, "somebody on no road yet is shown it")
	check(x[0].choose_road(x[2].hero_id, "point")["ok"], "you can still send them down the other one")
	_lesson(x)
	same(x[2].lessons["art"], "", "and then that is over")


func _better() -> void:
	for sour: bool in [false, true]:
		var x: Array = _begin(1108)
		x[1].personality_traits.assign(["Proud"] if sour else [])
		x[1].stress = 20.0
		x[2].skill_proficiencies["basic_spear"] = 395
		_lesson(x)
		check(x[2].lessons["past"], "the pupil is better one day")
		check(x[2].memories.any(func(m: Dictionary) -> bool: return m["kind"] == "surpassed" and m["who_id"] == x[1].hero_id) and x[1].memories.any(func(m: Dictionary) -> bool: return m["kind"] == "outdone"), "both remember it")
		check((x[1].stress > 20.0) == sour, "a proud teacher minds" if sour else "and most are glad")
		var said: int = x[0].notes.size()
		_lesson(x)
		same(x[0].notes.size(), said, "it is said once")
		Masters.dawn(x[0])
		check(x[2].lessons.is_empty(), "and there is nothing more to show them")


func _half(seed_value: int, hours: int) -> Array:
	var x: Array = _begin(seed_value)
	x[1].fused_skills.assign(["braced_haft"])
	x[1].roads["spear"] = "line"
	x[1].skill_proficiencies["basic_spear"] = 5000
	x[2].skill_proficiencies["basic_spear"] = 200
	_lesson(x, 1 + hours)
	return x


func _teacher_dies() -> void:
	var x: Array = _half(1109, 6)
	var s: GameSession = x[0]
	var p: HeroData = x[2]
	var words: String = x[1].teaching["saying"]
	_die(s, x[1])
	same(str(s.memorial.of(x[1].hero_id)["mourners"][0]["kind"]), "teacher", "a pupil is the first to mourn")
	check(int(s.mourning.get(p.hero_id, 0)) >= 72 and s.grief_for[p.hero_id]["id"] == x[1].hero_id, "as long as a friend would")
	check(p.lessons.is_empty() and p.kept["state"] == "alone" and p.kept["saying"] == words, "they keep the words, and half a technique")
	check(p.unshown.is_empty(), "which is not lost yet")
	check(Masters.legacy(s, s.memorial.of(x[1].hero_id)).any(func(l: String) -> bool: return l.contains(p.given_name()) and l.contains("Braced Haft")), "the Archive names who is finishing it")
	Masters.dawn(s)
	check(_said(s, "going on with Braced Haft alone"), "it is told at dawn")
	p.activity = "Train"
	for i: int in 26:
		Masters.hour(s, {})
	Masters.dawn(s)
	check(not p.fused_skills.has("braced_haft"), "alone it takes longer")
	for i: int in 4:
		Masters.hour(s, {})
	Masters.dawn(s)
	check(p.fused_skills.has("braced_haft") and p.handed["braced_haft"]["from_id"] == x[1].hero_id, "and drill finishes it")
	check(Masters.legacy(s, s.memorial.of(x[1].hero_id)).size() == 1, "so nothing of it died", str(Masters.legacy(s, s.memorial.of(x[1].hero_id))))
	var y: Array = _half(1110, 6)
	_die(y[0], y[1])
	y[2].activity = "Rest"
	for i: int in int(Masters.table()["give_up"]) + 2:
		Masters.hour(y[0], {})
		Masters.dawn(y[0])
	same(y[2].kept["state"], "dropped", "without drill they let it go")
	same(y[2].unshown, ["braced_haft"] as Array[String], "and then nobody has it")


func _too_early() -> void:
	var x: Array = _half(1111, 2)
	_die(x[0], x[1])
	check(x[2].kept["state"] == "lost" and not x[2].fused_skills.has("braced_haft"), "two hours of it are not enough to go on with")
	check(Masters.lines(x[0], x[2]).any(func(l: String) -> bool: return l.contains("That is lost")), "and the dossier says so")
	var y: Array = _begin(1112)
	_lesson(y)
	_die(y[0], y[1])
	check(y[2].kept.is_empty(), "after one hour there is nothing to keep")


func _pupil_dies() -> void:
	var no: int = 0
	var all: int = 0
	for hard: bool in [false, true]:
		var stops: int = 0
		for k: int in 12:
			var x: Array = _begin(1120 + k)
			x[1].personality_traits.assign(["Hardened"] if hard else ["Tender-Hearted"])
			_die(x[0], x[2])
			check(int(x[0].mourning.get(x[1].hero_id, 0)) >= 72, "a teacher mourns the pupil") if k == 0 else null
			if int(x[1].teaching.get("until", 0)) > 0:
				stops += 1
				var o: HeroData = x[0].heroes[1]
				o.weapon["kind"] = "spear"
				o.skill_proficiencies = {"basic_spear": 0}
				if Masters.refusal(x[0], x[1], o).contains(x[2].given_name()):
					no += 1
				all += 1
		check(stops >= 7 if not hard else stops <= 4, "the hard ones go on" if hard else "the soft ones mostly take no other", "%d of 12" % stops)
	check(all > 0 and no == all, "and whoever stops says after whom")


func _lost() -> void:
	var x: Array = _school(1113)
	var s: GameSession = x[0]
	var p: HeroData = x[2]
	x[1].fused_skills.assign(["braced_haft"])
	s.heroes[2].fused_skills.assign(["braced_haft"])
	_die(s, x[1])
	check(p.unshown.is_empty(), "what somebody else knows as well is not lost")
	var other: HeroData = s.heroes[1]
	_die(s, other)
	same(p.unshown, ["braced_haft"] as Array[String], "what only the dead knew is")
	check(Masters.legacy(s, s.memorial.of(other.hero_id)).any(func(l: String) -> bool: return l.contains("died with them")), "and the Archive says so")
	p.roads["spear"] = "line"
	p.skill_proficiencies = {"basic_spear": 200, "pain_tolerance": 100}
	p.feats["first_blows"] = 25
	SkillFusionGraph.try_fuse(p)
	check(not p.fused_skills.has("braced_haft"), "the usual deeds do not bring it back")
	p.feats["first_blows"] = 50
	SkillFusionGraph.try_fuse(p)
	check(p.fused_skills.has("braced_haft"), "twice as many do")
	Masters.dawn(s)
	check(_said(s, "found Braced Haft again") and s.heroes[2].unshown.is_empty(), "and then it is back among the living")


func _trial_keeps_quiet() -> void:
	var x: Array = _half(1114, 6)
	var before: int = x[0].notes.size()
	_die(x[0], x[1])
	same(x[0].notes.size(), before, "nothing is said on the spot: a trial shows its own ending first")
	var y: Array = _half(1115, 6)
	y[0].bonds.ties.clear()
	y[0]._remove(y[1])
	check(y[2].kept["state"] == "alone" and y[2].unshown.is_empty() and not y[0].mourning.has(y[2].hero_id), "somebody sent away leaves the same, without the grief")


func _saved() -> void:
	var x: Array = _half(1116, 6)
	var y: GameSession = GameSession.from_dict(x[0].to_dict())
	same(y.hero(x[2].hero_id).lessons, x[2].lessons, "lessons are saved")
	_die(x[0], x[1])
	var d: Dictionary = x[0].to_dict()
	same(GameSession.from_dict(d).hero(x[2].hero_id).kept, x[2].kept, "and what was kept")
	for row: Dictionary in d["heroes"]:
		for k: String in ["lessons", "kept", "handed", "teaching", "unshown"]:
			row.erase(k)
	for f: Dictionary in d["memorial"]["fallen"]:
		f.erase("arts")
	var old: GameSession = GameSession.from_dict(d)
	old.wait_until_dawn()
	check(old.heroes.size() == x[0].heroes.size() and Masters.legacy(old, old.memorial.fallen[0]).is_empty(), "an older save opens and goes on")


func _same_days() -> void:
	var runs: Array = []
	for i: int in 2:
		var s: GameSession = account(1117, 6)
		for h: HeroData in s.heroes:
			h.station = "yard"
		for day: int in 6:
			s.decision = {}
			s.wait_until_dawn()
		runs.append(bytes(s))
	same(runs[0], runs[1], "the same seed gives the same lessons")
