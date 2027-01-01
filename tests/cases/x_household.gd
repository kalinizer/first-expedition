extends TestCase
## What goes on at home beside the posts. Everything said is so, nothing is lost on the way, and nobody from outside is ever in a list.


func run() -> void:
	_carried()
	_ways()
	_dog()
	_kitchen()
	_wall()
	_washing()
	_breaks()
	_guests()
	_odd()
	_kept()
	finished = true


func _home(root: int, people: int = 6) -> GameSession:
	var s: GameSession = GameSession.create(root, "Standard")
	HomeDimension.begin(s)
	s.citadel.gems = 99999
	s.citadel.gold = 99999
	s.citadel.levels["barracks"] = 4
	while s.heroes.size() < people:
		if not s.summon("normal")["ok"]:
			break
	for h: HeroData in s.heroes:
		h.activity = "Talk"
		h.stress = 20.0
		h.fatigue = 10.0
	s.citadel.rations = 20.0
	return s


func _at(s: GameSession, day: int, hour: int) -> void:
	s.clock.hours = (day - 1) * 24 + hour


func _bury(s: GameSession, h: HeroData) -> void:
	s.memorial.record_death(h, "w", s.clock.day(), "x", 3)
	s.heroes.erase(h)


func _carried() -> void:
	var s: GameSession = _home(501, 3)
	_at(s, 3, 6)
	Household.put(s, "sacks", 20.0)
	same(s.citadel.rations, 20.0, "what stands at the gate is not in the kitchen yet")
	Household._haul(s, 6)
	same([s.citadel.rations, Household.lying(s, "sacks")], [32.0, 8.0], "three people, four each")
	check(Hearth.seen(s).values().filter(func(r: Dictionary) -> bool: return r["at"] == "carry").size() == 3, "and one sees them do it")
	for h: HeroData in s.heroes:
		h.activity = "Train"
	Household._haul(s, 7)
	same(Household.lying(s, "sacks"), 8.0, "nobody idle, nothing moves")
	Household._haul(s, 17)
	same([s.citadel.rations, Household.lying(s, "sacks")], [40.0, 0.0], "before supper it is all in")
	Household.put(s, "pots", 3.0, 1.0)
	s.citadel.fare = 0.2
	Household._haul(s, 9)
	check(s.citadel.rations == 43.0 and absf(s.citadel.fare - (0.2 * 40.0 + 3.0) / 43.0) < 0.001, "a cook who is alone carries the pots, and nothing of their art is lost")


func _ways() -> void:
	var s: GameSession = _home(502, 2)
	var h: HeroData = s.heroes[0]
	s.heroes[1].activity = "Own"
	for i: int in 80:
		h.activity = "Train" if i % 2 == 0 else "Eat"
		Household._walk(s)
	var worn: float = Household.trodden(s)["mess>yard"]
	check(worn > 0.7 and worn < 1.0, "a way that is walked is worn", str(worn))
	h.activity = "Talk"
	Household._walk(s)
	for i: int in 30:
		Household._fade(s)
	check(Household.trodden(s).get("mess>yard", 0.0) < worn * 0.6, "and grows over when nobody takes it")
	_at(s, 20, 12)
	Household._walk(s)
	check(Household.grown_over(s).has("yard") and not Household.grown_over(s).has("plaza"), "grass where nobody has been")
	h.activity = "Cook"
	check(Household.in_use(s).has("mess") and not Household.in_use(s).has("smithy"), "one can tell which house is in use")


func _dog() -> void:
	var s: GameSession = _home(503)
	var came: int = 0
	for d: int in range(1, 30):
		_at(s, d, 6)
		Household._dog(s)
		if came == 0 and not Household.dog(s).is_empty():
			came = d
	check(came >= 5 and came <= 15, "it comes by itself", str(came))
	var h: HeroData = s.hero(Household.dog(s)["likes"])
	check(h != null, "and decides on somebody")
	_at(s, 30, 10)
	same(Household.dog_at(s), {"at": "with", "id": h.hero_id}, "it goes where they go")
	_bury(s, h)
	_at(s, 31, 6)
	Household._dog(s)
	same(Household.dog_at(s), {"at": "lantern", "id": h.hero_id}, "and lies at their lantern")
	_at(s, 34, 6)
	Household._dog(s)
	same(Household.dog_at(s)["at"], "lantern", "for days")
	_at(s, 37, 6)
	Household._dog(s)
	check(s.hero(Household.dog(s)["likes"]) != null and Household.dog_at(s)["at"] != "lantern", "until it comes to breakfast again")
	check(Household.dog_name(s.heroes[0].hero_id) == Household.dog_name(s.heroes[0].hero_id) and Household.dog_lines(s).size() == 4, "everybody calls it something")


func _kitchen() -> void:
	var s: GameSession = _home(504, 2)
	s.citadel.fare = 0.9
	var rich: Dictionary = Household.smell(s)
	s.citadel.fare = 0.1
	var thin: Dictionary = Household.smell(s)
	s.citadel.rations = 0.0
	check(rich["word"] != thin["word"] and rich["pot"] != thin["pot"] and Household.smell(s)["word"] == "Smells of cold ash", "one smells what there is")


func _wall() -> void:
	var s: GameSession = _home(505)
	s.bonds.bind(s.heroes[0], s.heroes[1], "bonded", "x", "x")
	s.heroes[2].last_lost = "Old Tom"
	var kinds: Dictionary = {}
	for d: int in range(3, 90):
		_at(s, d, 20)
		Household._write(s)
	for n: Dictionary in Household.wall(s):
		kinds[n["kind"]] = true
		check(not str(n["text"]).contains("{") and not str(n["back"]).contains("{") and n["name"] != "", "no gaps", str(n)) if str(n["text"] + n["back"]).contains("{") or n["name"] == "" else null
	check(kinds.size() >= 2 and Household.wall(s).size() <= 16, "about more than one thing, and it does not grow for ever", str(kinds.keys()))
	var texts: Array = Household.wall(s).map(func(n: Dictionary) -> String: return n["text"])
	var once: Dictionary = {}
	for t: String in texts:
		once[t] = true
	same(once.size(), texts.size(), "nothing hangs there twice")
	check(not kinds.has("debt") and (not kinds.has("feud") or s.bonds.ties.any(func(t: Dictionary) -> bool: return t["type"] == "sworn_enemies")), "nobody writes of debts and quarrels there are not")


func _washing() -> void:
	var s: GameSession = _home(506, 4)
	var days: Dictionary = {}
	for d: int in range(1, 9):
		_at(s, d, 6)
		Household._wash(s)
		for id: String in s.hearth["wash"]["who"]:
			days[id] = int(days.get(id, 0)) + 1
	same(days.values(), [2, 2, 2, 2], "everybody has their day")
	while (s.hearth["wash"]["who"] as Array).is_empty():
		_at(s, s.clock.day() + 1, 6)
		Household._wash(s)
	var h: HeroData = s.hero(s.hearth["wash"]["who"][0])
	_bury(s, h)
	_at(s, s.clock.day() + 1, 6)
	Household._wash(s)
	check(Household.on_the_line(s).has(h.hero_id), "what the dead hung up still hangs there")
	_at(s, s.clock.day() + 3, 6)
	Household._wash(s)
	check(not Household.on_the_line(s).has(h.hero_id) and str(s.notes[-1]["text"]).contains(h.given_name()), "until somebody takes it down")


func _breaks() -> void:
	var s: GameSession = _home(507, 3)
	s.heroes[1].equipped_weapon_durability = 12.0
	s.heroes[0].station = "smithy"
	_at(s, 4, 8)
	var n: int = s.notes.size()
	Household._notice(s)
	check(s.notes.size() == n + 1 and str(s.notes[-1]["text"]).contains(s.heroes[0].given_name()) and str(s.notes[-1]["text"]).contains(s.heroes[1].given_name()), "the smith sees it", str(s.notes[-1]["text"]))
	Household._notice(s)
	same(s.notes.size(), n + 1, "and says it once")
	s.heroes[2].activity = "Cook"
	for i: int in 90:
		Household._use(s)
	Household._notice(s)
	check(s.hearth.has("broke") and s.hearth["broke"]["at"] == "mess", "what is used breaks")
	_at(s, 6, 8)
	Household._notice(s)
	check(not s.hearth.has("broke"), "and somebody mends it")


func _guests() -> void:
	var s: GameSession = _home(508, 4)
	_at(s, 3, 16)
	Household._guest(s)
	check(Household.guest(s) == null, "no village, no visitors")
	s.village["x"] = {"name": "Hollis", "founder": "x", "who": "X", "world": s.atlas[0].dimension_id, "folk": 4, "day": 1, "mourns": 0}
	var names: int = s.taken_names.size()
	var days: Array = []
	for d: int in range(4, 60):
		_at(s, d, 16)
		Household._guest(s)
		if Household.guest(s) != null:
			days.append(d)
			_at(s, d, 18)
			check(s.hero(Household.guest(s).hero_id) == null and Household.guest(s).hero_name == Household.guest(s).hero_name, "they live somewhere else") if days.size() == 1 else null
	check(days.size() >= 3 and days.size() <= 10, "now and then", str(days))
	same([s.heroes.size(), s.taken_names.size(), int(s.village["x"]["folk"])], [4, names, 4], "and nobody is counted for it")
	var rare: int = 0
	var said: int = s.notes.size()
	for d: int in range(60, 460):
		_at(s, d, 6)
		Household._outside(s)
		if s.hearth.has("stranger"):
			rare += 1
			_at(s, d, int(s.hearth["stranger"]["hour"]))
			check(Household.stranger(s) != null, "somebody stands there") if rare == 1 else null
	check(rare > 4 and rare < 30 and s.notes.size() == said, "a rare day, and nobody is told", str(rare))


func _odd() -> void:
	var s: GameSession = _home(509, 5)
	s.citadel.garden.append(Garden.thing("chair", 0, PackedVector2Array([Vector2(2, 9)])))
	var said: Array = []
	for d: int in range(2, 40):
		_at(s, d, 12)
		var n: int = s.notes.size()
		Household._odd(s)
		for i: int in range(n, s.notes.size()):
			said.append(s.notes[i]["text"])
	same(said.size(), 4, "four things come of it")
	check(not said.any(func(t: String) -> bool: return t.contains("{")) and str(said[3]).contains("next"), "nobody has died: it is for whoever comes next", str(said))
	s.citadel.garden.clear()
	Household._odd(s)
	check((s.hearth["odd"] as Dictionary).is_empty(), "and when it is gone it is gone")
	for kind: String in Household.odd_kinds():
		check(Garden.kinds().has(kind), "%s can be put down" % kind)


func _kept() -> void:
	var a: GameSession = _home(510, 6)
	var b: GameSession = _home(510, 6)
	for i: int in 24 * 9:
		a.advance_hour()
		b.advance_hour()
		if i == 100:
			b = GameSession.from_dict(bytes_to_var(var_to_bytes(b.to_dict())))
	check(var_to_bytes(a.hearth) == var_to_bytes(b.hearth) and a.citadel.rations == b.citadel.rations, "saved or not, the same days")
