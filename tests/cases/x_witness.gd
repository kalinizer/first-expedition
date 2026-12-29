extends TestCase
## The people behind the numbers, and what they each make of a death.


func title() -> String:
	return "Witnesses and natures: versions, retelling, blame, unfinished goals, saves"


func run() -> void:
	_five_witnesses()
	_same_temperament()
	_what_happened_to_them()
	_portraits()
	_natures()
	_dilemmas()
	_saves()
	_first_minutes()
	finished = true


## Everybody one temperament and one loyalty: what is left to tell them apart is what is theirs.
func _same_temperament() -> void:
	var s: GameSession = account(9001, 9)
	for h: HeroData in s.heroes:
		h.personality_traits.assign(["Stoic"])
		h.loyalty = 60.0
	s.bonds.ties.clear()
	var dead: HeroData = s.heroes[8]
	var story: Dictionary = Witness.death(s, dead.hero_id, dead.given_name(), "Goblin Raider", 1, "Mind the left side.", ids(s))
	s.bonds.forget(dead.hero_id)
	s.heroes.erase(dead)
	_all_differ(s, story, "five of one temperament")
	for h: HeroData in s.heroes.slice(0, 3):
		print("   same temper %s: %s" % [h.given_name(), Witness.text(story, story["versions"][h.hero_id])])
	Witness.supper(s)
	_all_differ(s, story, "after supper")
	Witness.funeral(s, dead.hero_id)
	same((story["versions"] as Dictionary).size(), s.heroes.size(), "a funeral reaches everyone")
	_all_differ(s, story, "after the funeral")
	for v: Dictionary in (story["versions"] as Dictionary).values():
		v["blame"] = ""
		v["many"] = 1
		v["stance"] = "standing"
		v["words"] = ""
		v["saw"] = false
		v["from"] = "Ada"
	_all_differ(s, story, "even with every other part worn down to the same")
	var back: GameSession = GameSession.from_dict(s.to_dict())
	_all_differ(back, back.stories[0], "after a save and a load")


func _all_differ(s: GameSession, story: Dictionary, when: String) -> void:
	var said: Dictionary = {}
	var holders: int = 0
	for id: String in story["versions"]:
		if s.hero(id) == null:
			continue
		holders += 1
		var line: String = Witness.text(story, story["versions"][id])
		check(not line.contains("{"), "every gap is filled, " + when, line)
		said[line] = true
	same(said.size(), holders, "no two tell it in the same words, " + when)


## The difference comes out of the fight and the tie, not out of a hat.
func _what_happened_to_them() -> void:
	var s: GameSession = raid(9001)
	var mate: HeroData = s.heroes[0]
	var dead: HeroData = s.heroes[1]
	var friend: HeroData = s.heroes[2]
	s.bonds.ties.clear()
	s.bonds.ties.append({"a": friend.hero_id, "b": dead.hero_id, "type": "rivals", "title": "t", "settled": false})
	for u: CombatUnit in s.raid.units:
		if u.hero == dead:
			u.saved_by = mate.hero_id
	var story: Dictionary = Witness.death(s, dead.hero_id, dead.given_name(), "Goblin Raider", 1, "Go.", [mate.hero_id, friend.hero_id])
	var mine: String = Witness.text(story, story["versions"][mate.hero_id])
	var theirs: String = Witness.text(story, story["versions"][friend.hero_id])
	check(mine.contains("once already"), "whoever had saved them that day says so", mine)
	check(theirs.contains("owed me"), "a rival remembers the bout", theirs)
	var late: HeroData = s.heroes[3]
	(story["knew"] as Array).erase(late.hero_id)      # as if they arrived after the death
	story["versions"].erase(late.hero_id)
	s.heroes.erase(dead)                              # as the game does before any funeral
	Witness.funeral(s, dead.hero_id)
	var after: String = Witness.text(story, story["versions"][late.hero_id])
	check(after.contains("I never met"), "somebody who came later does not claim to have known them", after)


## One death, five people who saw it. Printed, so the difference can be read and not only counted.
func _story(s: GameSession) -> Dictionary:
	var traits: Array = [["Timid"], ["Proud"], ["Protective"], ["Cautious"], ["Loyal"]]
	for i: int in 5:
		s.heroes[i].personality_traits.assign(traits[i])
		s.heroes[i].loyalty = [60.0, 70.0, 50.0, 45.0, 90.0][i]
	s.floors_cleared = 1
	var dead: HeroData = s.heroes[5]
	return Witness.death(s, dead.hero_id, dead.given_name(), "Goblin Raider", 1, "Mind the left side.", ids(s))


func _five_witnesses() -> void:
	var s: GameSession = account(9001, 6)
	var story: Dictionary = _story(s)
	var said: Dictionary = {}
	for h: HeroData in s.heroes.slice(0, 5):
		var line: String = Witness.text(story, story["versions"][h.hero_id])
		print("   witness %s: %s" % [h.given_name(), line])
		check(not line.contains("{"), "every gap in the line is filled", line)
		said[line] = true
	check(said.size() >= 4, "five witnesses tell at least four different versions", str(said.size()))
	var sentences: Dictionary = {}
	var total: int = 0
	for line: String in said:
		for one: String in line.split(". ", false):
			sentences[one.trim_suffix(".")] = true
			total += 1
	check(sentences.size() >= total - 3, "and they hardly share a sentence", "%d of %d" % [sentences.size(), total])
	var picked: Array[String] = Witness.differing(s, story, 3)
	check(picked.size() == 3, "a page takes three of them", str(picked))
	check(not Witness.blames_master(s, s.heroes[3].hero_id).is_empty(), "a cautious, doubting witness holds it against the Master")
	check(Witness.blames_master(s, s.heroes[4].hero_id).is_empty(), "a loyal one does not")
	check(Witness.parts(s, s.heroes[3], []).any(func(p: Dictionary) -> bool: return float(p.get("obey", 0.0)) < 0.0), "and takes orders worse for it")
	var plain: Dictionary = (story["versions"][s.heroes[0].hero_id] as Dictionary).duplicate()
	plain.erase("voice")                              # a version from a save made before voices
	var old_line: String = Witness.text(story, plain)
	check(old_line.begins_with("I was there.") and not old_line.contains("{"), "an older version still reads", old_line)
	var teller: Dictionary = story["versions"][s.heroes[0].hero_id]
	var rng: DeterministicStream = DeterministicStream.new(4)
	var heard: Dictionary = Witness.retold(teller, s.heroes[1], s.heroes[0].given_name(), rng)
	check(heard["from"] == s.heroes[0].given_name() and not heard["saw"], "a retelling says who it came from")
	Witness.funeral(s, story["about_id"])
	check(Witness.blames_master(s, s.heroes[3].hero_id).is_empty(), "a funeral lets someone with some faith left forgive")


func _portraits() -> void:
	var s: GameSession = account(9004, 6)
	var gone: HeroData = s.heroes[5]
	var story: Dictionary = Witness.death(s, gone.hero_id, gone.given_name(), "Goblin Raider", 1, "Go.", [])
	s.heroes.erase(gone)
	near(Witness.held(s, gone.hero_id), 1.0, "after a wipe the ones at home still know the face")
	check((story["versions"] as Dictionary).size() > 0, "and somebody has been told")
	while s.heroes.size() > 2:
		s.heroes.pop_back()
	check(Witness.held(s, gone.hero_id) < 1.0, "the drawing fades as they go")
	s.heroes.clear()
	near(Witness.held(s, gone.hero_id), 0.0, "with nobody left only the name remains")


func _natures() -> void:
	var s: GameSession = account(9002, 6)
	var h: HeroData = s.heroes[0]
	same(Nature.lines(s, h), Nature.lines(s, h), "who somebody is does not change between looks")
	var dead: HeroData = s.heroes[1]
	s.bonds.ties.append({"a": h.hero_id, "b": dead.hero_id, "type": "bonded", "title": "t", "settled": false})
	check(s.bonds.bonded_partners(dead.hero_id).has(h.hero_id), "the two are friends for this check")
	dead.feats["goal_hours"] = 3
	Nature.inherit(s, dead)
	same(str(h.taken_goal.get("from_id", "")), dead.hero_id, "a friend takes up what was left unfinished")
	same(str(Nature.goal(h)["id"]), str(Nature.goal(dead)["id"]), "and it is the same thing")
	var finished_hours: int = int(Nature.goal(h)["hours"])
	h.activity = "Rest"
	for i: int in finished_hours:
		Nature.work_on_goal(h)
	check(Nature.goal_done(h), "resting hours finish it")


func _dilemmas() -> void:
	var s: GameSession = account(9001, 6)
	var story: Dictionary = _story(s)
	s.heroes.remove_at(5)
	var doubter: HeroData = s.heroes[3]
	var found: Dictionary = Dilemma.find("why_them", s, [doubter])
	same(str(found.get("subject", "")), doubter.hero_id, "the one who blames you comes to ask")
	found["id"] = "why_them"
	s.decision = found
	for choice: Dictionary in s.decision_choices():
		check(not str(choice["label"]).contains("{") and not str(choice["hint"]).contains("{"), "the answer reads cleanly", str(choice))
	check(s.resolve_decision("truth")["ok"], "and can be answered")
	check(not Witness.blames_master(s, doubter.hero_id).has(story["about"]), "the truth lets it go")
	check(doubter.memories.any(func(m: Dictionary) -> bool: return m["kind"] == "heard"), "and is remembered")
	check(not s.memory_lines(doubter.hero_id).is_empty(), "where the Master can read it")
	var seen: Dictionary = {}
	for id: String in Dilemma.IDS:
		var one: Dictionary = Dilemma.find(id, s, s.heroes.duplicate())
		if not one.is_empty():
			seen[id] = true
	print("   dilemmas open now: ", seen.keys())


func _first_minutes() -> void:
	var s: GameSession = account(9010, 1)
	var h: HeroData = s.heroes[0]
	check(s.notes.any(func(n: Dictionary) -> bool: return str(n["text"]).begins_with(h.given_name() + " ")), "the first arrival comes with one thing about them")
	same(Onboarding.goal(s), "Tap %s and see who they are" % h.given_name(), "and the first thing asked is to look at them")
	Onboarding.read_someone(s)
	check(Onboarding.goal(s).begins_with("Summon five"), "then the rest are called")


func _saves() -> void:
	var s: GameSession = account(9003, 6)
	_story(s)
	s.heroes[0].taken_goal = {"id": "bird", "from": "X", "from_id": "x"}
	var back: GameSession = GameSession.from_dict(s.to_dict())
	same(back.stories.size(), 1, "stories survive a save")
	same(back.to_dict()["stories"], s.to_dict()["stories"], "word for word")
	same(str(back.heroes[0].taken_goal.get("id", "")), "bird", "so does a goal taken up")
	var old: Dictionary = s.to_dict()
	old.erase("stories")
	same(GameSession.from_dict(old).stories.size(), 0, "a save from before stories still loads")
