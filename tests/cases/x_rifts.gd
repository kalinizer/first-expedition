extends TestCase
## A crack to another Master's yard: asked first, a door for one day, people on the other side, and what it does to everybody.


func title() -> String:
	return "A crack opens to another Master, and the people behind it are people"


func run() -> void:
	_asked()
	_left_open()
	_through()
	_dead()
	_saved()
	finished = true


func _account(seed_value: int = 61) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	s.lived = true
	s.floors_cleared = 8
	s.citadel.gold = 4000
	for h: HeroData in s.heroes:
		raise_to(h, 16)
	return s


func _crack(s: GameSession, open: bool = true) -> Dictionary:
	s.rift = {"last": s.clock.day()}
	for i: int in 80:
		s.clock.hours += 24
		var ask: Dictionary = RiftRaidManager.asks(s)
		if not ask.is_empty():
			s._ask(ask)
			s.resolve_decision("open" if open else "shut")
			return ask
	return {}


func _asked() -> void:
	var s: GameSession = _account()
	s.floors_cleared = 3
	check(_crack(s).is_empty(), "nobody finds you before Floor 5")
	s = _account()
	var from: int = s.clock.day()
	var ask: Dictionary = _crack(s, false)
	check(ask.get("id", "") == "rift" and s.clock.day() - from >= 10, "it takes its time", str(s.clock.day() - from))
	check(not SideDoors.open(s).has("rift") and s.rift["open"] == 0, "shut is shut")
	var again: GameSession = _account()
	same(_crack(again, false), ask, "the same account meets the same Master on the same day")


func _left_open() -> void:
	var s: GameSession = _account()
	_crack(s)
	check(SideDoors.open(s).has("rift"), "left open, it is with the side doors")
	for h: HeroData in s.heroes:
		h.level = 1
		raise_to(h, 16)
	s.heroes.resize(3)
	var gold: int = s.citadel.gold
	s.clock.hours += 24
	RiftRaidManager.dawn(s)
	check(s.citadel.gold < gold and s.citadel.gold >= gold * 0.89, "nobody went, too few were home: a tenth of the gold is gone", "%d, %d" % [gold, s.citadel.gold])
	check(not SideDoors.open(s).has("rift"), "and it is shut again")
	gold = s.citadel.gold
	s.clock.hours += 24
	RiftRaidManager.dawn(s)
	check(s.citadel.gold == gold, "they come once")
	var t: GameSession = _account(62)
	_crack(t)
	gold = t.citadel.gold
	t.clock.hours += 24
	RiftRaidManager.dawn(t)
	check(t.citadel.gold == gold, "with five of yours awake they look, and go home")


func _go(s: GameSession) -> void:
	for h: HeroData in s.heroes:
		h.fatigue = 0.0
		h.hunger = 0.0
	var r: Dictionary = s.start_expedition(SideDoors.number(s, "rift"), ids(s), s.heroes[0].hero_id)
	check(r["ok"], "a squad can go through", str(r.get("reason", "")))


func _through() -> void:
	var s: GameSession = _account(63)
	_crack(s)
	var master: String = s.rift["master"]
	s.sent_away.append({"id": "gone1", "name": "Somebody Else", "rival": master, "doctrine": s.rift["doctrine"], "day": 2, "friend": "", "wrote": false,
		"hero": HeroData.from_dict(s.heroes[4].to_dict().merged({"hero_id": "gone1", "hero_name": "Somebody Else"}, true)).to_dict()})
	_go(s)
	if s.raid == null:
		return
	var met: Dictionary = {}
	var twin: GameSession = null
	for i: int in 30 * 200:
		if s.raid.outcome != "":
			break
		s.raid.tick()
		if i == 300:
			twin = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
		elif i > 300 and i < 500:
			twin.raid.tick()
			if i == 499:
				check(bytes(twin) == bytes(s), "a fight out of a save goes on the same")
		for m: CombatUnit in s.raid.units:
			if m.team == 1:
				met[m.uid] = [m.kind, m.label, RiftRaidManager.person(s.raid, m.uid) != null]
	check(met.size() >= 5 and met.values().all(func(m: Array) -> bool: return RiftRaidManager.is_person(m[0]) and m[2]), "everybody over there is somebody", str(met.values().slice(0, 4)))
	var names: Dictionary = {}
	for m: Array in met.values():
		names[m[1]] = true
	check(names.size() >= met.size() - 1, "with a name of their own", str(names.keys()))
	for m: CombatUnit in s.raid.units:
		if m.team == 1:
			m.dead = false
	s.raid.outcome = "clear"
	var people: int = s.heroes.size()
	for u: CombatUnit in s.raid.units:       # whoever of ours fell in this fight is not what is asked here
		people -= int(u.hero != null and u.dead)
	s.finish_expedition()
	check(s.heroes.size() == people + 1 and s.hero("gone1") != null, "whoever you had sent there comes home with you", "%d, %d" % [people, s.heroes.size()])
	check(not s.sent_away.any(func(g: Dictionary) -> bool: return g["id"] == "gone1" and g.has("hero") and s.hero("gone1") == null), "once")
	check(not SideDoors.open(s).has("rift"), "it opens once")
	var gold: int = s.citadel.gold
	s.clock.hours += 24
	RiftRaidManager.dawn(s)
	check(s.citadel.gold == gold, "and whoever has been there is not visited")


func _dead() -> void:
	var s: GameSession = _account(64)
	_crack(s)
	s.rift["master"] = KnownMasters.three(s.root)[0]["name"]
	_go(s)
	if s.raid == null:
		return
	for i: int in 3:
		s.raid._spawn("rival_blade", Vector2(5, 5)).dead = true
	for h: HeroData in s.heroes:
		h.stress = 20.0
	var regard: int = KnownMasters.regard(s, s.rift["master"])
	RiftRaidManager.after(s, {"survivors": ids(s)})
	check(KnownMasters.regard(s, s.rift["master"]) < regard and s.heroes.any(func(h: HeroData) -> bool: return h.stress > 20.0), "three dead people are held against you, at home as well")


func _saved() -> void:
	var s: GameSession = _account(65)
	_crack(s)
	var t: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	check(SideDoors.open(t).has("rift") and bytes(t) == bytes(s), "an open crack goes into a save")
	var d: Dictionary = s.to_dict()
	d.erase("rift")
	var old: GameSession = GameSession.from_dict(d)
	RiftRaidManager.dawn(old)
	check(not SideDoors.open(old).has("rift") and RiftRaidManager.asks(old).is_empty(), "an account from before has none")
