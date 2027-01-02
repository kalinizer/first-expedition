extends "res://tests/cases/x_home.gd"
## Loss that stays: the body, who speaks, the name on the list, and what comes of it later.


func title() -> String:
	return "Loss: what stays after a death, and who remembers"


func run() -> void:
	Sound.muted = true
	_carried()
	_carried_in_a_fight()
	_speaking()
	_names()
	_left_behind()
	_carrying_it()
	_marking()
	_blaming()
	_nearly()
	_pleading()
	_tomorrow()
	_one_person()
	_named()
	_bound()
	Sound.muted = false
	finished = true


## A fight in which the first of the squad has just fallen.
func _fallen(seed_value: int) -> GameSession:
	var s: GameSession = raid(seed_value)
	for i: int in 20:
		s.raid.tick()
	var first: CombatUnit = s.raid.in_it(0)[0]
	s.raid._kill_hero(first, "goblin")
	return s


func _carried() -> void:
	var s: GameSession = _fallen(93)
	var dead: String = s.raid.drops[0]["hero"]
	for u: CombatUnit in s.raid.in_it(1):
		u.dead = true
	s.raid.next_wave = s.raid.bp.enemy_squad_definitions.size()
	for i: int in 900:
		if s.raid.outcome != "":
			break
		s.raid.tick()
	same(s.raid.outcome, "clear", "the floor is won")
	s.finish_expedition()
	var f: Dictionary = s.memorial.of(dead)
	check(f.get("home", false) and s.hero(str(f.get("carried_by", ""))) != null, "with nobody left to chase them the body comes home, and one of them carried it")
	check(Burial.body_line(s, f).contains(str(f["carried_name"])), "the page says who", Burial.body_line(s, f))


func _carried_in_a_fight() -> void:
	var s: GameSession = _fallen(93)
	var d: Dictionary = s.raid.drops[0]
	var u: CombatUnit = s.raid.in_it(0)[0]
	u.pos = d["at"]
	for m: CombatUnit in s.raid.in_it(1):
		m.pos = u.pos + Vector2(40, 0)
	s.raid.ctl.portal = u.pos + Vector2(6, 0)
	s.raid.ctl.portal_left = 30.0
	var took: int = 0
	while Carry.turn(s.raid, u, 0.1, true) and took < 40:
		took += 1
	check(float(d["lift"]) <= 0.0 and int(d["by_body"]) == u.uid, "with the door open one of them stops to lift", str(d))
	var dead: CombatUnit = s.raid.units.filter(func(x: CombatUnit) -> bool: return x.dead and x.hero != null and x.hero.hero_id == d["hero"])[0]
	check(Carry.arms(s.raid, dead) == u, "and has them in their arms, where the fight is drawn too")
	var from: Vector2 = u.pos
	Carry.turn(s.raid, u, 1.0, true)
	var slow: float = from.distance_to(u.pos)
	check(slow > 0.0 and slow < u.speed * CombatSimulator.PORTAL_PACE * 0.8, "and walks slower with them", "%.2f of %.2f a second" % [slow, u.speed * CombatSimulator.PORTAL_PACE])
	var m: CombatUnit = s.raid.in_it(1)[0]
	m.pos = u.pos + Vector2(2, 0)
	check(not Carry.turn(s.raid, u, 0.1, true) and int(d["by_body"]) == -1, "an enemy that comes near makes them put the body down")
	m.pos = u.pos + Vector2(40, 0)
	check(not Carry.turn(s.raid, u, 0.1, true), "and nobody is asked again")
	var t: GameSession = _fallen(94)
	var v: CombatUnit = t.raid.in_it(0)[0]
	v.pos = t.raid.drops[0]["at"]
	for e: CombatUnit in t.raid.in_it(1):
		e.pos = v.pos + Vector2(40, 0)
	t.raid.ctl.portal = v.pos + Vector2(6, 0)
	t.raid.ctl.portal_left = 1.0
	check(not Carry.turn(t.raid, v, 0.1, true), "nobody starts when the door would shut on them")
	_carried_on_open_land()


## Where there is still a way to go they walk it with what they carry. They once stood there until the time was up.
func _carried_on_open_land() -> void:
	var s: GameSession = account(9701313, 5)
	calm(s)
	s.maps = true
	s.floors_cleared = 21
	s.start_expedition(22, ids(s), s.heroes[0].hero_id)
	var sim: CombatSimulator = s.raid
	check(Explore.on(sim), "a floor to explore")
	sim.units = sim.units.filter(func(m: CombatUnit) -> bool: return m.team == 0)
	var u: CombatUnit = sim.in_it(0)[0]
	var d: Dictionary = {"hero": "x", "at": u.pos, "taken": true, "by_body": u.uid, "lift": 0.0}
	sim.drops.append(d)
	sim.tour["aim"] = 0
	sim.tour.erase("surprise")
	var from: Vector2 = u.pos
	for i: int in 20:
		Carry.turn(sim, u, 0.1, false)
	check(u.pos.distance_to(from) > 0.4 and d["at"] == u.pos, "on open land whoever carries somebody goes on with them", "%.2f" % u.pos.distance_to(from))


func _dead_at_home(seed_value: int) -> GameSession:
	var s: GameSession = _fallen(seed_value)
	for u: CombatUnit in s.raid.in_it(1):
		u.dead = true
	s.raid.next_wave = s.raid.bp.enemy_squad_definitions.size()
	for i: int in 900:
		if s.raid.outcome != "":
			break
		s.raid.tick()
	s.finish_expedition()
	return s


func _speaking() -> void:
	var s: GameSession = _dead_at_home(93)
	var dead: String = s.memorial.fallen.back()["id"]
	var who: Array[String] = Burial.speakers(s, dead)
	check(not who.is_empty(), "those who saw it or heard of it can speak")
	var words: String = Burial.words_of(s, who[0], dead)
	check(words.contains(Witness.text(Witness.of(s, dead), Witness.of(s, dead)["versions"][who[0]])), "what they say is what they hold of it", words)
	var before: float = s.hero(who[0]).stress
	check(s.speak_for(dead, who[0])["ok"], "one of them is chosen")
	same(s.memorial.of(dead)["speech"], words, "and the words stay with the dead")
	check(s.hero(who[0]).stress < before or before == 0.0, "it eases whoever said it")
	check(not s.speak_for(dead, who[0])["ok"], "once")
	var old: GameSession = _dead_at_home(94)
	old.clock.hours += 24 * 5
	check(Burial.speakers(old, old.memorial.fallen.back()["id"]).is_empty(), "and not a week later")


func _names() -> void:
	var s: GameSession = _dead_at_home(93)
	var dead: String = s.memorial.fallen.back()["id"]
	check(Burial.listed(s).size() >= 1, "the name stays on the work list")
	var again: GameSession = GameSession.from_dict(s.to_dict())
	same(Burial.listed(again).size(), Burial.listed(s).size(), "also after loading")
	check(s.strike_name(dead)["ok"] and not Burial.listed(s).any(func(f: Dictionary) -> bool: return f["id"] == dead), "until the Master strikes it out")
	check(not s.strike_name(dead)["ok"], "once")
	again.memorial.fallen.back().erase("struck")
	check(not Burial.listed(again).any(func(f: Dictionary) -> bool: return f["id"] == again.memorial.fallen.back()["id"]), "the dead of an older save are not on it")


func _left_behind() -> void:
	var s: GameSession = _home(4401, 12)
	var dead: HeroData = s.heroes[3]
	var friend: HeroData = s.heroes[4]
	dead.station = "workshop"
	friend.station = "workshop"
	s.memorial.record_death(dead, "Ashfall", s.clock.day(), "a goblin", 2, {"mourners": [{"id": friend.hero_id, "name": friend.given_name(), "kind": "friend"}]})
	s.heroes.erase(dead)
	Keepsake.buried(s, dead)
	var f: Dictionary = s.memorial.of(dead.hero_id)
	check(Keepsake.standing(s).size() == 1 and Keepsake.work_line(f) != "", "what they were at stands unfinished", Keepsake.work_line(f))
	var said: int = s.notes.size()
	for day: int in 13:
		s.clock.hours += 24
		Keepsake.dawn(s)
	check(friend.wears.get("id", "") == dead.hero_id, "the friend wears something of theirs", Keepsake.wears_line(friend))
	same(HeroData.from_dict(friend.to_dict()).wears, friend.wears, "and still does after loading")
	check(f["work"]["by"] == friend.hero_id or f["work"]["by"] == "", "whoever finishes it works there", str(f["work"]))
	var done: int = 0
	var letters: Array[String] = []
	for i: int in 30:
		var t: GameSession = _home(7000 + i, 4)
		var d: HeroData = t.heroes[0]
		d.station = "smithy"
		t.heroes[1].station = "smithy"
		t.memorial.record_death(d, "Ashfall", t.clock.day(), "a goblin", 2, {})
		t.heroes.erase(d)
		Keepsake.buried(t, d)
		for day: int in 14:
			t.clock.hours += 24
			Keepsake.dawn(t)
		done += int(t.memorial.of(d.hero_id)["work"]["by"] != "")
		if Keepsake.letter_of(t.memorial.of(d.hero_id)) != "":
			letters.append(Keepsake.letter_of(t.memorial.of(d.hero_id)))
	check(done > 10 and done < 30, "some work is finished and some never is", "%d of 30" % done)
	check(letters.size() > 8 and letters.size() < 30, "some of them left a letter, and it turns up", "%d of 30" % letters.size())
	var own: Dictionary = {}
	for l: String in letters:
		own[l] = true
	check(own.size() >= letters.size() - 1, "hardly two alike", "%d of %d" % [own.size(), letters.size()])


func _carrying_it() -> void:
	var s: GameSession = _home(5520, 16)
	var dead: HeroData = s.heroes[0]
	var wants: Dictionary = {}
	for h: HeroData in s.heroes.slice(1):
		wants[Mourning.need(s, h)] = h
	check(wants.has("talk") and wants.has("work"), "some want to talk and some to work", str(wants.keys()))
	var talker: HeroData = wants["talk"]
	var worker: HeroData = wants["work"]
	for h: HeroData in [talker, worker]:
		Grief.mourn(s, h, dead, "friend")
		h.stress = 40.0
		h.loyalty = 50.0
		h.station = "yard"
	s.memorial.record_death(dead, "Ashfall", s.clock.day(), "a goblin", 2, {"mourners": [{"id": talker.hero_id, "name": talker.given_name(), "kind": "friend"}]})
	s.heroes.erase(dead)
	Mourning.dawn(s)
	check(talker.stress > 40.0 and talker.loyalty < 50.0, "put to work, the one who wanted to talk pays for it", "%.1f %.1f" % [talker.stress, talker.loyalty])
	check(worker.stress < 40.0, "and the one who wanted work is eased", "%.1f" % worker.stress)
	var said: int = s.notes.size()
	Mourning.dawn(s)
	same(s.notes.size(), said, "it is said once")
	check(Mourning.page(s, talker) != "", "their page says what they want")
	s.clock.hours += 24 * 30
	s.mourning.clear()
	Mourning.dawn(s)
	same(s.memorial.of(dead.hero_id).get("month", ""), talker.hero_id, "a month on, their friend goes to the lantern")
	while s.clock.hour_of_day() != 19:
		s.clock.hours += 1
	var v: Array[Dictionary] = Visits.now(s)
	check(v.size() == 1 and v[0]["who"] == talker.hero_id and v[0]["sitter"] == "", "by themselves, that evening", str(v.size()))


func _marking() -> void:
	var s: GameSession = _fallen(93)
	var dead: String = s.raid.drops[0]["hero"]
	var death: Dictionary = s.raid.timeline.filter(func(e: Dictionary) -> bool: return e["kind"] == "death")[0]
	var killer: CombatUnit = s.raid.in_it(1)[0]
	death["by"] = killer.uid
	var avenger: CombatUnit = s.raid.in_it(0)[0]
	s.raid._kill_monster(killer, avenger)
	for u: CombatUnit in s.raid.in_it(1):
		u.dead = true
	s.raid.next_wave = s.raid.bp.enemy_squad_definitions.size()
	for i: int in 900:
		if s.raid.outcome != "":
			break
		s.raid.tick()
	s.finish_expedition()
	var f: Dictionary = s.memorial.of(dead)
	same(str((f.get("piece", {}) as Dictionary).get("by", "")), avenger.hero.hero_id, "whoever ended their killer brings a piece of it")
	check(Marking.piece_line(f) != "", "and the page says so", Marking.piece_line(f))
	check(s.name_place(dead, "yard")["ok"], "a place is named after them")
	same(Marking.sign_of(f), "%s's yard" % str(f["name"]).get_slice(" ", 0), "with their name on it")
	check(not s.name_place(dead, "fire")["ok"], "one place each")
	var again: Array[String] = []
	again.assign(s.heroes.slice(0, 5).map(func(h: HeroData) -> String: return h.hero_id))
	calm(s)
	s.decision = {}
	s.report = {}
	var went: Dictionary = s.start_expedition(1, again, again[0])
	check(went["ok"], "they can leave again", str(went.get("reason", "")))
	check(s.raid != null and float(s.raid.mind.get("hushed", 0.0)) > 0.0, "those who were there go up again without a word")
	s.raid.events.clear()
	s.raid._callout(s.raid.in_it(0)[0], "go_back", {"friend": "x"})
	check(not s.raid.events.any(func(e: Dictionary) -> bool: return e["t"] == "callout"), "and nobody calls out at first")
	s.raid.time = 40.0
	s.raid._callout(s.raid.in_it(0)[0], "go_back", {"friend": "x"})
	check(s.raid.events.any(func(e: Dictionary) -> bool: return e["t"] == "callout"), "later they do again")


func _blaming() -> void:
	var s: GameSession = _fallen(93)
	var dead: String = s.raid.drops[0]["hero"]
	var uid: int = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and u.hero.hero_id == dead)[0].uid
	var at: float = s.raid.timeline.filter(func(e: Dictionary) -> bool: return e["kind"] == "death")[0]["at"]
	var sent: Dictionary = {"orders": [{"at": at - 3.0, "what": "arrow", "uids": [uid], "refused": []}]}
	same(Blame.order_behind(sent, uid, at).get("what", ""), "arrow", "an order that reached them just before is behind it")
	check(Blame.order_behind(sent, uid + 9, at).is_empty(), "not one given to somebody else")
	check(Blame.order_behind(sent, uid, at + 30.0).is_empty(), "nor one long before")
	check(Blame.order_behind({"orders": [{"at": at, "what": "evac", "uids": [], "refused": []}]}, uid, at).is_empty(), "nor the way home")
	s.raid.record["orders"] = sent["orders"]
	var friend: HeroData = s.raid.in_it(0)[0].hero
	s.bonds.bind(s.hero(friend.hero_id), s.hero(dead), "bonded", "Shared Work", "")
	for u: CombatUnit in s.raid.in_it(1):
		u.dead = true
	s.raid.next_wave = s.raid.bp.enemy_squad_definitions.size()
	for i: int in 900:
		if s.raid.outcome != "":
			break
		s.raid.tick()
	s.finish_expedition()
	var f: Dictionary = s.memorial.of(dead)
	check(f.has("blame") and str(f["blame"]["order"]).contains("move there"), "the closest says it and shows the order", str(f.get("blame", {})))
	check(s.hero(str(f["blame"]["by"])) != null and Blame.held_by(s, s.hero(f["blame"]["by"])) != "", "and it stays on their page")
	var story: Dictionary = Witness.of(s, dead)
	var heard: Dictionary = {}
	var eyes: int = 0
	for v: Dictionary in story["versions"].values():
		if v["saw"]:
			eyes += 1
			heard[v["words"]] = true
	check(str(story["words"]) == "" or heard.size() == eyes, "those who saw it each heard the last words differently", "%d of %d: %s" % [heard.size(), eyes, heard.keys()])


func _nearly() -> void:
	var s: GameSession = _fallen(94)
	var u: CombatUnit = s.raid.in_it(0)[0]
	u.lowest = 0.05
	for m: CombatUnit in s.raid.in_it(1):
		m.dead = true
	s.raid.next_wave = s.raid.bp.enemy_squad_definitions.size()
	for i: int in 900:
		if s.raid.outcome != "":
			break
		s.raid.tick()
	s.finish_expedition()
	var h: HeroData = s.hero(u.hero.hero_id)
	check(Changed.kind(h) in ["limp", "wrap"] and Changed.page(h) != "", "whoever nearly died is changed where one can see it", str(h.changed))
	var was: Dictionary = h.changed.duplicate()
	same(HeroData.from_dict(h.to_dict()).changed, was, "and stays so after loading")


func _pleading() -> void:
	var s: GameSession = _fallen(93)
	var size: int = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null).size()
	check(not s.raid.mind.has("plea"), "one down is not half")
	s.raid.events.clear()
	while s.raid.mind.get("plea", {}).is_empty() and s.raid.in_it(0).size() > 1:
		s.raid._kill_hero(s.raid.in_it(0)[0], "goblin")
	var p: Dictionary = s.raid.mind.get("plea", {})
	check(not p.is_empty() and int(p["down"]) * 2 >= size, "with half of them down one asks for the others", str(p))
	check(s.raid.events.any(func(e: Dictionary) -> bool: return e["t"] == "callout" and e["kind"] == "plea"), "and it is heard in the fight")
	var said: String = p["text"]
	s.raid._kill_hero(s.raid.in_it(0).filter(func(u: CombatUnit) -> bool: return u.hero.hero_id != p["by"])[0] if s.raid.in_it(0).size() > 1 else s.raid.in_it(0)[0], "goblin")
	same(s.raid.mind["plea"]["text"], said, "once only")
	var t: GameSession = _fallen(93)
	var asker: CombatUnit = t.raid.in_it(0)[0]
	t.raid.mind["plea"] = {"by": asker.hero.hero_id, "at": 1.0, "down": 1, "text": "x"}
	var h: HeroData = t.hero(asker.hero.hero_id)
	h.loyalty = 50.0
	t.raid.ctl.evac_called = true
	Plea.after(t, {"survivors": [h.hero_id], "dead": []})
	check(h.loyalty > 50.0, "calling them home is remembered")
	h.loyalty = 50.0
	t.raid.ctl.evac_called = false
	Plea.after(t, {"survivors": [h.hero_id], "dead": [1, 2]})
	check(h.loyalty < 50.0, "and so is going on")


func _tomorrow() -> void:
	var s: GameSession = _dead_at_home(93)
	var f: Dictionary = s.memorial.fallen.back()
	check((f.get("tomorrow", []) as Array).size() >= 2, "the last page lists what they would have done", Tomorrow.page(f))


func _one_person() -> void:
	var s: GameSession = _home(8123, 20)
	var h: HeroData = s.heroes[5]
	check(h.first_words != "" and s.notes.any(func(n: Dictionary) -> bool: return str(n["text"]).contains(h.first_words)), "they say one thing on arriving", h.first_words)
	var gone: HeroData = HeroData.from_dict(h.to_dict())
	gone.hero_id = "gone"
	s.memorial.record_death(gone, "Ashfall", s.clock.day(), "a goblin", 2, {})
	check(Quirks.first_line(s.memorial.of("gone")).contains(h.first_words), "and it comes back on their last page")
	var knacks: Dictionary = {}
	var fears: Dictionary = {}
	for o: HeroData in s.heroes:
		knacks[Quirks.knack(s, o)["id"]] = true
		fears[Quirks.fear(s, o)["id"]] = true
	check(knacks.size() >= 7 and fears.size() >= 4, "small knacks and fears differ", "%d and %d" % [knacks.size(), fears.size()])
	var spans: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/figures/man.json"))["spans"]
	var none: Array = Quirks.table()["knacks"].filter(func(r: Dictionary) -> bool: return r.has("clip") and not spans.has(r["clip"]))
	check(none.is_empty(), "each knack with a movement that exists", str(none))
	var afraid: HeroData = s.heroes[1]
	afraid.station = str(Quirks.fear(s, afraid)["station"])
	afraid.stress = 10.0
	Quirks.dawn(s)
	check(afraid.stress > 10.0 - 6.5, "kept where the thing is, it wears on them", "%.1f" % afraid.stress)
	var year: int = 300
	var days: int = 0
	for d: int in year:
		s.clock.hours += 24
		days += int(Quirks.birthday(s, h)["today"])
	same(days, 1, "a birthday comes round once a year of their own calendar")
	check(Quirks.birthday_line(s, h).contains(s.world_of(h).world_name), "and the page names the calendar", Quirks.birthday_line(s, h))


func _named() -> void:
	var nick: HeroData = null
	for seed_value: int in range(93, 140):
		var s: GameSession = raid(seed_value)
		for u: CombatUnit in s.raid.in_it(0):
			u.lowest = 0.05
		for m: CombatUnit in s.raid.in_it(1):
			m.dead = true
		s.raid.next_wave = s.raid.bp.enemy_squad_definitions.size()
		for i: int in 900:
			if s.raid.outcome != "":
				break
			s.raid.tick()
		s.finish_expedition()
		var got: Array[HeroData] = s.heroes.filter(func(h: HeroData) -> bool: return h.nick_next != "")
		if not got.is_empty():
			check(s.heroes.all(func(h: HeroData) -> bool: return h.nick == ""), "not on the way home")
		Called.dawn(s)
		if not got.is_empty():
			check(got.size() == 1, "the squad gives one name at a time")
			nick = got[0]
			break
	check(nick != null, "after something has happened, sooner or later somebody gets a name")
	if nick != null:
		same(nick.given_name(), nick.nick, "and that is what the lines call them")
		same(HeroData.from_dict(nick.to_dict()).given_name(), nick.nick, "also after loading")
		check(Called.page(nick).contains(nick.nick), "their page says why", Called.page(nick))


func _bound() -> void:
	var s: GameSession = _home(6007, 8)
	var h: HeroData = s.heroes[0]
	var other: HeroData = s.heroes[1]
	s.decision = {}
	h.first_order = {}
	check(s.assign_hero_to_station(h.hero_id, "yard")["ok"], "told to drill")
	s.assign_hero_to_station(h.hero_id, "barracks")
	check(Ties.order_line(h).contains("go and drill"), "they remember the first thing, not the last", Ties.order_line(h))
	h.carried_by = other.hero_id
	check(Ties.beside_lines(s, h).size() == 1 and Ties.beside_lines(s, other).size() == 1, "whoever was brought home keeps beside the one who did it")
	s.citadel.stones = 999
	s.citadel.levels["promotion"] = 1
	h.loyalty = 10.0
	var why: String = Ties.refusal(s, h)
	check(why != "", "somebody who has stopped believing says no to the chamber", why)
	h.level = h.level_cap()
	h.skill_proficiencies[h.main_skill()] = 100000
	same(PromotionEngine.problem(h, 999), "", "ready for the chamber in every other way")
	var before: PackedByteArray = bytes(s)
	var r: Dictionary = s.start_promotion(h.hero_id)
	check(not r["ok"] and str(r["reason"]).contains(why), "and tells why", str(r["reason"]))
	same(bytes(s), before, "and a no changes nothing")
	h.loyalty = 60.0
	h.stress = 0.0
	same(Ties.refusal(s, h), "", "otherwise they have no objection")
