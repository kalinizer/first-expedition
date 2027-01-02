extends TestCase
## Words before blows: who stops to talk, that the number on the button is the number that is thrown for, what it costs and when, and that
## a saved fight, a replay and a server all see the same.


func title() -> String:
	return "Words first"


func _in(f: int, seed_value: int) -> GameSession:
	var s: GameSession = account(seed_value, 5)
	calm(s)
	s.maps = true
	s.floors_cleared = f - 1
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, f + f / 2 + 5, 2 + f / 11)
	s.start_expedition(f, ids(s), s.heroes[0].hero_id)
	s.raid.turn = {}
	return s


var _seed: int = 0                       # of the last account in which somebody waited
var _kept: Dictionary = {}               # floor -> an account in which somebody waits, for whoever needs one


## A copy of the first such account on this floor.
func _waiting(f: int) -> GameSession:
	if not _kept.has(f):
		_kept[f] = _met(f, 2300, 60).to_dict()
	return GameSession.from_dict(bytes_to_var(var_to_bytes(_kept[f])))


## Fought on until somebody waits for an answer. Null when nobody did in all these accounts.
func _met(f: int, from: int, tries: int = 30) -> GameSession:
	for n: int in tries:
		var s: GameSession = _in(f, from + n)
		if (s.raid.tour["parley"]["bands"] as Array).is_empty():
			continue
		while s.raid.outcome == "" and not Parley.open(s.raid) and s.raid.ticks < 6000:
			s.raid.tick()
		if Parley.open(s.raid):
			_seed = from + n
			return s
	check(false, "in %d accounts nobody on Floor %d stopped to talk" % [tries, f])
	return null


func _again(s: GameSession) -> GameSession:
	return GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))


## Luck under which this answer comes out as wanted.
func _luck(s: GameSession, way: String, yes: bool) -> void:
	for n: int in 5000:
		var rng: DeterministicStream = DeterministicStream.derive(77, "PARLEY", n)
		if rng.chance(Parley.chance(s.raid, way) / 100.0) == yes:
			s.raid.minds = DeterministicStream.derive(77, "PARLEY", n)
			return


func _band(sim: CombatSimulator) -> Array:
	return sim.units.filter(func(u: CombatUnit) -> bool: return u.team == 1 and u.band == int(sim.tour["parley"]["kin"]))


func _to_the_end(s: GameSession) -> void:
	while s.raid.outcome == "" and s.raid.ticks < FightRecord.LONGEST:
		s.raid.tick()


func run() -> void:
	Twists.resting = true                # plain floors: strange ones are x_twists
	_who()
	_numbers()
	_pay()
	_accepted()
	_refused()
	_ignored()
	_saved()
	_replayed()
	_remembered()
	_words()
	await _screen()
	Twists.resting = false
	finished = true


func _who() -> void:
	var wrong: int = 0
	var floors: int = 0
	var willing: int = 0
	var opened: int = 0
	var twice: int = 0
	var own: Array = ["goblin", "slinger", "raider", "shaman", "spearman", "shieldbearer", "cutpurse", "standard", "firebrand", "hobgoblin"]
	for n: int in 35:
		var f: int = [2, 4, 6, 7, 8, 12, 23][n % 7]
		var s: GameSession = _in(f, 1200 + n)
		var sim: CombatSimulator = s.raid
		floors += 1
		willing += int(not (sim.tour["parley"]["bands"] as Array).is_empty())
		for w: Dictionary in sim.bp.enemy_squad_definitions:
			if (sim.tour["parley"]["bands"] as Array).has(int(w["no"])):
				wrong += int(w["goal"] or w["ambush"] or w["after_clear"] or (w["units"] as Array).any(func(u: Dictionary) -> bool: return not own.has(u["kind"])))
		if n >= 10:
			continue
		var was: bool = false
		var here: int = 0
		while sim.outcome == "" and sim.ticks < 8000:
			sim.tick()
			var now: bool = Parley.open(sim)
			here += int(now and not was)
			if now and not was:
				wrong += int(_band(sim).any(func(u: CombatUnit) -> bool: return u.lurker or u.boss or not own.has(u.kind)))
			was = now
		opened += here
		twice += int(here > 1)
	same(wrong, 0, "only bands that think, on open ground, not at the goal and not in hiding")
	check(willing > 5 and willing < floors, "on some floors and not on others (%d of %d)" % [willing, floors])
	check(opened > 0 and twice == 0, "it happens in real fights (%d of 10), once a floor at most" % opened)
	var strip: GameSession = account(12, 5)
	strip.maps = false
	calm(strip)
	strip.start_expedition(1, ids(strip), strip.heroes[0].hero_id)
	check(not Parley.open(strip.raid) and not strip.answer_band("talk")["ok"], "nobody talks on a strip")
	var none: GameSession = _waiting(4)
	none.raid.tour["parley"]["state"] = ""
	for m: CombatUnit in none.raid.in_it(1):
		m.dead = true
	none.raid.tour["camp"] = {"over": false}
	var foe: CombatUnit = none.raid._spawn("goblin", none.raid.in_it(0)[0].pos + Vector2(6, 0))
	Parley.meet(none.raid, {"no": none.raid.tour["parley"]["no"]}, [foe] as Array[CombatUnit])
	check(not Parley.open(none.raid), "whoever comes to a fire does not come to talk")
	none.raid.tour.erase("camp")
	none.raid._spawn("goblin", foe.pos)
	Parley.meet(none.raid, {"no": none.raid.tour["parley"]["no"]}, [foe] as Array[CombatUnit])
	check(not Parley.open(none.raid), "nor a band with somebody else beside it")


func _numbers() -> void:
	const TRIES: int = 3000
	var s: GameSession = _waiting(4)
	var sim: CombatSimulator = s.raid
	var kept: Dictionary = (sim.tour["parley"] as Dictionary).duplicate(true)
	for way: String in Parley.WAYS:
		sim.tour["parley"] = kept.duplicate(true)
		var sum: int = 0
		for r: Dictionary in kept["said"]:
			sum += int(r[way])
		same(Parley.chance(sim, way), clampi(sum, int(Parley.table()["least"]), int(Parley.table()["most"])), "%s: the number is the sum of what is listed" % way)
		var yes: int = 0
		for n: int in TRIES:
			sim.tour["parley"] = kept.duplicate(true)
			sim.minds = DeterministicStream.derive(n, "PARLEY", 5)
			yes += int(Parley.order(sim, way)["taken"])
		var p: float = float(kept["odds"][way]) / 100.0
		check(absf(yes - p * TRIES) < 3.5 * sqrt(TRIES * p * (1.0 - p)), "%s: %d%% on the button, %.1f%% in %d tries" % [way, int(kept["odds"][way]), 100.0 * yes / TRIES, TRIES])
	check(not Parley.order(sim, "sing")["ok"] and not Parley.order(sim, "pay")["ok"], "no other ways, and no second answer")


func _pay() -> void:
	var s: GameSession = _waiting(4)
	var price: int = Parley.price(s.raid)
	check(price > 0, "it has a price (%d gold)" % price)
	var poor: GameSession = _again(s)
	poor.citadel.gold = price - 1
	var given: int = poor.orders.size()
	check(not poor.answer_band("pay")["ok"] and Parley.open(poor.raid) and poor.orders.size() == given and poor.citadel.gold == price - 1, "nobody offers what is not there, and they still wait")
	s.citadel.gold = price + 40
	var no: GameSession = _again(s)
	_luck(no, "pay", false)
	var r: Dictionary = no.answer_band("pay")
	check(r["ok"] and not r["taken"] and no.citadel.gold == price + 40, "refused, nothing is paid")
	_luck(s, "pay", true)
	r = s.answer_band("pay")
	check(r["ok"] and r["taken"] and s.citadel.gold == 40, "accepted, the price is paid once")
	same((s.orders[-1] as Array).slice(1), ["parley", "pay"], "it is written down")
	for way: String in ["scare", "talk"]:
		var free: GameSession = _again(no)
		free.raid.tour["parley"]["state"] = "talk"
		_luck(free, way, true)
		free.answer_band(way)
		same(free.citadel.gold, price + 40, "%s costs nothing" % way)


func _accepted() -> void:
	for way: String in Parley.WAYS:
		var s: GameSession = _waiting(4)
		var sim: CombatSimulator = s.raid
		_luck(s, way, true)
		var hp: float = 0.0
		for u: CombatUnit in sim.in_it(0):
			hp += u.hp
		var hiding: bool = range(sim.next_wave, sim.bp.enemy_squad_definitions.size()).any(func(i: int) -> bool: return sim.bp.enemy_squad_definitions[i]["ambush"])
		var knew: bool = bool(sim.tour.get("warned", false))           # somebody they met before may have told them
		s.answer_band(way)
		check(way == "talk" and hiding or bool(sim.tour.get("warned", false)) == knew, "%s: a warning only out of a talk, and only where somebody hides" % way)
		var until: float = sim.time + float(Parley.table()["goes"]) + 0.5
		while sim.time < until and not sim.in_it(1).is_empty():
			sim.tick()
		check(_band(sim).all(func(u: CombatUnit) -> bool: return u.gone and not u.dead), "%s: they walk off, all of them, alive" % way)
		var now: float = 0.0
		for u: CombatUnit in sim.in_it(0):
			now += u.hp
		check(now >= hp - 0.5, "%s: and nobody was struck" % way)
		_to_the_end(s)
		same(sim.outcome, "clear", "%s: the floor can still be won" % way)
		var home: Dictionary = s.finish_expedition()["report"]
		check(home["parley"]["way"] == way and home["parley"]["taken"], "%s: home hears of it" % way)
	var told: int = 0
	for n: int in 40:
		var w: GameSession = _waiting(4)
		var ahead: Dictionary = w.raid.bp.enemy_squad_definitions[w.raid.next_wave]
		var hid: bool = ahead["ambush"]
		ahead["ambush"] = true
		w.raid.minds = DeterministicStream.derive(n, "PARLEY", 3)
		told += int(w.answer_band("talk")["taken"] and bool(w.raid.tour.get("warned", false)))
		ahead["ambush"] = hid
	check(told > 0 and told < 40, "some of those talked round say where the ambush is (%d of 40)" % told)
	var kept: Variant = Tables._cache["mechanics"]
	Tables._cache["mechanics"] = Tables.table("mechanics").duplicate(true)
	Parley.table()["on"] = false
	check(not _in(4, 2300).raid.tour.has("parley"), "it has a switch")
	Tables._cache["mechanics"] = kept
	var t: GameSession = _waiting(4)
	t.raid.ctl.ce = 100.0
	_luck(t, "pay", true)
	t.citadel.gold = 5000
	t.answer_band("pay")
	check(t.emergency_evacuate()["ok"], "even on the way out")
	for i: int in 160:
		t.raid.tick()
	check(_band(t.raid).all(func(u: CombatUnit) -> bool: return u.damage_dealt == 0.0 and (u.gone or t.raid.outcome != "" and u.special_cd.has("leaving"))), "whoever was paid does not turn round")


func _refused() -> void:
	var s: GameSession = _waiting(4)
	var before: float = _band(s.raid)[0].power
	_luck(s, "scare", false)
	check(not s.answer_band("scare")["taken"], "they are not afraid")
	near(_band(s.raid)[0].power, before * float(Parley.table()["angry"]), "and hit harder for it")
	check(not Parley.on(s.raid) and not _band(s.raid)[0].special_cd.has("leaving"), "it is a fight")
	_to_the_end(s)
	check(s.raid.outcome != "" and _band(s.raid).any(func(u: CombatUnit) -> bool: return u.dead or u.damage_dealt > 0.0), "and is fought to an end: %s" % s.raid.outcome)


func _ignored() -> void:
	var s: GameSession = _waiting(4)
	var sent: GameSession = _again(s)
	var pointed: GameSession = _again(s)
	var struck: GameSession = _again(s)
	var sim: CombatSimulator = s.raid
	var began: float = sim.time
	var power: float = _band(sim)[0].power
	var blows: int = 0
	var near_by: bool = false
	while Parley.open(sim) and sim.time < began + 60.0:
		sim.tick()
		near_by = near_by or sim.in_it(0).any(func(u: CombatUnit) -> bool: return _band(sim).any(func(m: CombatUnit) -> bool: return m.pos.distance_to(u.pos) < 7.0 and sim.bp.sees(m.pos, u.pos)))
		blows += int(sim.units.any(func(u: CombatUnit) -> bool: return u.active() and u.windup >= 0.0)) if Parley.open(sim) else 0
	check(near_by, "they stand in front of the squad, in sight")
	near(sim.time - began, float(Parley.table()["waits"]), "nobody waits longer than they say", 0.11)
	same(blows, 0, "and nobody strikes before")
	near(_band(sim)[0].power, power, "whoever got no answer is not angrier")
	_to_the_end(s)
	check(sim.outcome != "" and _band(sim).any(func(u: CombatUnit) -> bool: return u.dead or u.damage_dealt > 0.0), "then it is the ordinary fight: %s" % sim.outcome)
	sent.raid.ctl.ce = 100.0
	var u: CombatUnit = sent.raid.in_it(0)[0]
	check(sent.issue_tactical_arrow(u.pos, u.pos + Vector2(2, 0))["ok"] and not Parley.on(sent.raid), "an order to go ends the talking")
	var goal: Vector2 = pointed.raid.bp.land.sites[pointed.raid.bp.goal_room]
	check(pointed.point_way(goal)["ok"] and not Parley.on(pointed.raid), "so does walking on")
	_band(struck.raid)[0].hp -= 5.0
	struck.raid.tick()
	check(not Parley.on(struck.raid), "so does a blow")


func _saved() -> void:
	var s: GameSession = _waiting(4)
	for i: int in 20:
		s.raid.tick()
	var back: GameSession = _again(s)
	check(Parley.open(back.raid), "a save finds them waiting")
	same(back.raid.tour["parley"], s.raid.tour["parley"], "with the same reasons and numbers")
	for t: GameSession in [s, back]:
		t.answer_band("scare")
	for i: int in 10:
		s.raid.tick()
		back.raid.tick()
	back = _again(back)
	_to_the_end(s)
	_to_the_end(back)
	same([back.raid.outcome, back.raid.ticks, Rewatch.mark(back.raid)], [s.raid.outcome, s.raid.ticks, Rewatch.mark(s.raid)], "and it ends as it would have")
	var old: GameSession = _in(4, 31)
	for i: int in 100:
		old.raid.tick()
	old.raid.tour.erase("parley")
	var d: Dictionary = old.to_dict()
	d.erase("parleys")
	var opened: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(d)))
	check(opened.parleys.is_empty(), "a save that never heard of this opens")
	var talked: bool = false
	while opened.raid.outcome == "" and opened.raid.ticks < FightRecord.LONGEST:
		opened.raid.tick()
		talked = talked or Parley.on(opened.raid)
	check(opened.raid.outcome != "" and not talked, "and its fight goes on without any talking")


## The whole way: looked at again on copies, and given again to a server from what was written down.
func _replayed() -> void:
	_met(4, 2300, 60)
	var where: int = _seed
	for yes: bool in [true, false]:
		var s: GameSession = null
		var start: Dictionary = {}
		for n: int in 40:
			s = _in(4, where)
			s.raid.minds = DeterministicStream.derive(n, "PARLEY", 9)
			s.citadel.gold = 9000
			Rewatch.begin(s)
			start = bytes_to_var(var_to_bytes(s.to_dict()))
			while s.raid.outcome == "" and not Parley.open(s.raid):
				s.raid.tick()
			if Parley.open(s.raid) and bool(s.answer_band("pay")["taken"]) == yes:
				break
			s = null
		if s == null:
			check(false, "no such answer in 40 tries")
			continue
		_to_the_end(s)
		var there: Array = JSON.parse_string(JSON.stringify(s.orders, "", true, true))
		same(CommandGate.orders_problem(there, 0, s.raid.ticks), "", "in words a server takes")
		var server: GameSession = GameSession.from_dict(start)
		FightRecord.play(server, there, 0, FightRecord.LONGEST)
		check(var_to_bytes(server.raid.to_dict()) == var_to_bytes(s.raid.to_dict()), "%s: a server fights the same fight" % ("taken" if yes else "refused"))
		same(server.citadel.gold, s.citadel.gold, "and has the same purse")
		check((s.citadel.gold < 9000) == yes, "which is lighter only when they took it")
		s.finish_expedition()
		var gold: int = s.citadel.gold
		var sim: CombatSimulator = Rewatch.open(s)
		while sim.outcome == "":
			sim.tick()
		check(Rewatch.same(s, sim) and s.citadel.gold == gold, "looked at again it is the same, and costs nothing")


func _remembered() -> void:
	var land: String = str(Lands.of(4)["name"])
	var s: GameSession = _waiting(4)
	_luck(s, "pay", true)
	s.citadel.gold = 9000
	s.answer_band("pay")
	_to_the_end(s)
	s.finish_expedition()
	same(s.parleys, {land: {"paid": s.clock.day()}}, "a land remembers who pays")
	same(_again(s).parleys, s.parleys, "and a save knows it")
	var plain: int = 0
	var after: int = 0
	var dearer: bool = false
	var harder: bool = false
	var faded: bool = false
	for n: int in 20:
		var a: GameSession = _in(4, 3000 + n)
		plain += (a.raid.tour["parley"]["bands"] as Array).size()
		var b: GameSession = account(3000 + n, 5)
		calm(b)
		b.maps = true
		b.floors_cleared = 3
		b.parleys = {land: {"paid": b.clock.day(), "bluffed": b.clock.day()}}
		b.start_expedition(4, ids(b), b.heroes[0].hero_id)
		after += (b.raid.tour["parley"]["bands"] as Array).size()
		if n == 0:
			var from: Array = b.raid.tour["parley"]["from"]
			dearer = float(b.raid.tour["parley"]["dear"]) > 1.0 and bool(b.raid.tour["parley"]["asks"])
			harder = from.any(func(r: Dictionary) -> bool: return int(r["scare"]) == int(Parley.table()["why"]["bluffed"]["scare"]))
			var c: GameSession = account(3000, 5)
			calm(c)
			c.maps = true
			c.floors_cleared = 3
			c.parleys = {land: {"bluffed": c.clock.day() - int(Parley.table()["fades"]) / 2}}
			c.start_expedition(4, ids(c), c.heroes[0].hero_id)
			var half: Array = c.raid.tour["parley"]["from"].filter(func(r: Dictionary) -> bool: return int(r["scare"]) < 0)
			faded = half.size() == 1 and int(half[0]["scare"]) == int(Parley.table()["why"]["bluffed"]["scare"]) / 2
			c = account(3000, 5)
			calm(c)
			c.maps = true
			c.floors_cleared = 3
			c.parleys = {land: {"bluffed": c.clock.day() - int(Parley.table()["fades"])}}
			c.start_expedition(4, ids(c), c.heroes[0].hero_id)
			faded = faded and c.raid.tour["parley"]["from"].is_empty()
	check(after > plain, "where you paid more of them ask (%d bands against %d)" % [after, plain])
	check(dearer, "and want more")
	check(harder, "where a threat was empty the next one is worth less")
	check(faded, "half of it after half the time, and then nothing")


func _words() -> void:
	var bad: Array[String] = []
	var spoken: int = 0
	for n: int in 6:
		var s: GameSession = _waiting(4) if n < 3 else _met(8, 3200 + n * 40, 40)
		var sim: CombatSimulator = s.raid
		for r: Dictionary in sim.tour["parley"]["said"]:
			if Parley.line(r).contains("{") or Parley.line(r).contains("}"):
				bad.append(Parley.line(r))
		s.citadel.gold = 9000
		s.answer_band(Parley.WAYS[n % 3])
		for e: Dictionary in sim.events:
			if e["t"] == "callout":
				spoken += 1
				if str(e["text"]).contains("{"):
					bad.append(str(e["text"]))
		var mark: Array = DebriefOverlay.describe(sim.timeline.filter(func(e: Dictionary) -> bool: return e["kind"] == "parley")[0])
		if str(mark[1]).contains("{") or str(mark[1]).contains("%"):
			bad.append(str(mark[1]))
	var t: Dictionary = Parley.table()
	for r: Dictionary in (t["why"] as Dictionary).values() + (t["voices"] as Dictionary).values() + (t["tales"] as Dictionary).values():
		var said: String = str(r["text"]).format({"who": "Tomas", "name": "the Counter", "ours": 5, "theirs": 3, "n": 4})
		if said.contains("{"):
			bad.append(said)
	for key: String in t["says"]:
		for one: String in t["says"][key]:
			if one.format({"who": "Tomas"}).contains("{"):
				bad.append(one)
	for key: String in ["paid", "bluffed"]:
		if Parley.words(key).format({"land": "x", "days": 3}).contains("{"):
			bad.append(key)
	if Parley.terms().contains("{"):
		bad.append(Parley.terms())
	for id: String in t["tales"]:
		if not (Reputation.table()["tales"] as Dictionary).has(id):
			bad.append("no such tale: " + id)
	for id: String in t["voices"]:
		if not (Traits.table()["traits"] as Dictionary).has(id):
			bad.append("no such trait: " + id)
	for kind: String in t["kinds"]:
		if MonsterFactory.row(kind).is_empty():
			bad.append("no such kind: " + kind)
	check(spoken >= 12, "they say something (%d lines)" % spoken)
	same(bad, [] as Array[String], "and nothing is left unfilled")


## The longest list of reasons there is, on the smallest screen and on a common one.
func _screen() -> void:
	var g: Node = suite.root.get_node("GameState")
	var kept: bool = g.autosave
	var before_that: Variant = g.session
	g.autosave = false
	var s: GameSession = _waiting(4)
	var why: Dictionary = Parley.table()["why"]
	s.raid.tour["parley"]["said"] = ["start", "plain", "more", "hurt", "captain", "blood", "mercy_now", "paid", "bluffed"].map(func(k: String) -> Dictionary:
		return Parley._reason(why[k], {"who": "Bartholomew", "ours": 5, "theirs": 3, "n": 12}) if k != "plain" else {"text": "Bartholomew speaks for you, no better and no worse than most.", "pay": 0, "scare": 0, "talk": 0})
	g.session = s
	for at: Vector2i in [Vector2i(800, 360), Vector2i(1280, 720)] as Array[Vector2i]:
		var port: SubViewport = SubViewport.new()
		port.size = at
		suite.root.add_child(port)
		var hud: CombatHUD = CombatHUD.new()
		port.add_child(hud)
		var view: ArenaView = ArenaView.new()
		view.place = ArenaSet.new()
		hud.open(s.raid, view)
		for i: int in 6:
			await suite.process_frame
		check(hud._parley != null, "%dx%d: the choice is on the screen" % [at.x, at.y])
		if hud._parley != null:
			var card: Rect2 = hud._parley.get_global_rect()
			var over: Array = hud.covered().filter(func(r: Rect2) -> bool: return r.has_area() and r != card and r.grow(-1.0).intersects(card.grow(-1.0)))
			check(over.is_empty() and Rect2(Vector2.ZERO, at).encloses(card), "%dx%d: it fits and covers nothing" % [at.x, at.y], "%s over %s" % [card, over])
			var buttons: Array[Node] = hud._parley.find_children("*", "Button", true, false)
			check(buttons.size() == 3 and buttons.all(func(b: Node) -> bool: return (b as Button).size.y > 47.9), "%dx%d: three ways, large enough to hit" % [at.x, at.y])
			check(range(3).all(func(i: int) -> bool: return (buttons[i] as Button).text.ends_with("%d%%" % Parley.chance(s.raid, Parley.WAYS[i]))), "%dx%d: with the number on each" % [at.x, at.y])
		view.free()
		port.queue_free()
		await suite.process_frame
	g.session = before_that
	g.autosave = kept
