extends TestCase
## Stage 6 of Salin: the Master swears only to what was on the screen. See core/salin/Oath.gd and ui/salin/Watching.gd.


func title() -> String:
	return "The oath: only what was on the screen"


func run() -> void:
	_stretches()
	_eye()
	_cannot_be()
	_both_orders()
	_slowed()
	_deaths()
	_ran()
	_accounts()
	_once()
	_saved()
	_server()
	_three()
	_off()
	await _screen()
	finished = true


## A fight in which the first of five falls at a tick we choose, and the rest come home. what: done to the raid before the end.
func _fought(seed_value: int, tick: int = 200, what: Callable = Callable(), on: bool = true) -> GameSession:
	var s: GameSession = account(seed_value, 7)
	calm(s)
	if on:
		Salin.switch(s, "oath", true)
	s.floors_cleared = 3
	s.accounts = {"last": s.clock.day()}              # nobody makes one up by chance
	s.start_expedition(3, ids(s), ids(s)[1])
	var ours: Array = _ours(s)
	for u: CombatUnit in ours:
		u.pos = ours[0].pos + Vector2(0.5 * ours.find(u), 0)
	s.raid.time = tick * CombatSimulator.DT
	if what.is_valid():
		what.call(s)
	s.raid._kill_hero(ours[0], "goblin")
	s.raid.time = 400 * CombatSimulator.DT
	s.raid.ticks = 700                                # part of it was slowed down
	s.raid.outcome = "evacuated"
	for u: CombatUnit in s.raid.in_it(0):
		u.gone = true
	return s


func _ours(s: GameSession) -> Array:
	return s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null)


func _spans(list: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(list)
	return out


## Everybody tells the same harmless thing, so that only what a check puts there is in dispute.
func _hush(s: GameSession, dead: String) -> Dictionary:
	var story: Dictionary = Witness.of(s, dead)
	for id: String in story["versions"]:
		story["versions"][id].merge({"stance": "", "blame": ""}, true)
		(story["versions"][id] as Dictionary).erase("blame_id")
	return story


## Home from the fight, with two who tell the end of the first one differently: 1 says alone, 2 says not. It was not.
func _alone(seed_value: int, spans: Array) -> GameSession:
	var s: GameSession = _fought(seed_value)
	var squad: Array[String] = _all_of(s)
	if not s.watched_fight(_spans(spans.map(func(x: String) -> String: return x.replace("dead", squad[0]).replace("one", squad[1]))))["ok"]:
		check(false, "the spans are taken")
	s.finish_expedition()
	var story: Dictionary = _hush(s, squad[0])
	story["versions"][squad[1]]["stance"] = "alone"
	story["versions"][squad[2]]["stance"] = "shielding"
	return s


func _all_of(s: GameSession) -> Array[String]:
	return _spans(_ours(s).map(func(u: CombatUnit) -> String: return u.hero.hero_id))


func _copy(s: GameSession) -> GameSession:
	return GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))


# ------------------------------------------------------------------ what counts as seen

func _stretches() -> void:
	same(Oath.covers(["a:100:300"], "a", 200, 400), true, "a moment in the middle of a long look is seen")
	same(Oath.covers(["b:100:300"], "a", 200, 400), false, "looking at somebody else is not")
	same(Oath.covers(["a:180:220"], "a", 200, 400), true, "a second before and a second after are enough")
	same(Oath.covers(["a:181:220"], "a", 200, 400), false, "one tick less before it is not")
	same(Oath.covers(["a:180:219"], "a", 200, 400), false, "one tick less after it is not")
	same(Oath.covers(["a:0:199", "a:202:400"], "a", 200, 400), false, "a gap at the very moment is a gap")
	same(Oath.covers(["a:200:400", "a:0:199"], "a", 200, 400), true, "two looks without a gap are one")
	same(Oath.covers(["a:0:15"], "a", 5, 15), true, "at the start and the end of a fight nothing more is asked for than there is")


func _eye() -> void:
	var screen: Rect2 = Rect2(0, 0, 740, 360)
	var body: Rect2 = Rect2(300, 150, 24, 60)
	var none: Array[Rect2] = []
	var over: Array[Rect2] = [Rect2(280, 140, 60, 80)]
	var feet: Array[Rect2] = [Rect2(280, 195, 60, 80)]
	check(Watching.sees(body, screen, none), "somebody in the open is seen")
	check(not Watching.sees(body, screen, over), "somebody under a panel is not")
	check(Watching.sees(body, screen, feet), "covered feet do not matter")
	check(not Watching.sees(Rect2(735, 150, 24, 60), screen, none), "half outside the picture is not seen")
	check(not Watching.sees(Rect2(300, 150, 4, 10), screen, none), "far too small is not seen")
	var w: Watching = Watching.new()
	for t: int in range(0, 101, 4):
		w.note("a", t, t)
	for t: int in range(119, 161, 4):                 # away for 19 ticks
		w.note("a", t, t)
	for t: int in range(180, 201, 4):                 # away for 21
		w.note("a", t, t)
	same(w.spans(), _spans(["a:0:159", "a:180:200"]), "a gap under a second is no gap, a longer one is")
	w.note("a", 205, 260)
	same(w.spans().size(), 3, "a second of the player's time counts too when the field is slowed down")
	for i: int in 90:
		w.note("b", 1000 + i * 100, 1000 + i * 100)
		w.note("b", 1000 + i * 100 + i % 19, 1000 + i * 100 + i % 19)
	var all: Array[String] = w.spans()
	same(all.size(), 60, "sixty at the most")
	check(all.has("a:0:159") and not all.has("b:1000:1000"), "and the longest are kept")
	w.free()


# ------------------------------------------------------------------ what comes in

func _cannot_be() -> void:
	var s: GameSession = _fought(9601)
	var one: String = _all_of(s)[0]
	var before: PackedByteArray = bytes(s)
	same(s.swear_oath("1:d0:alone")["ok"], false, "nothing to swear to before the first fight is over")
	var many: Array = range(61).map(func(i: int) -> String: return "%s:%d:%d" % [one, i, i])
	for bad: Array in [["nobody:0:10"], [one + ":10:5"], [one + ":-5:5"], [one + ":0:401"], [one + ":0"], [one + ":a:b"], [one + ":0:99999999999999999999"], [one + ":0:1.5"], [""], [one + ":0:10", "nobody:0:10"], [s.heroes[6].hero_id + ":0:10"], many]:
		same(s.watched_fight(_spans(bad))["ok"], false, "not believed: %s" % str(bad).left(60))
	same(bytes(s), before, "and a no leaves nothing behind in the account")
	check(s.watched_fight(_spans([one + ":0:400"]))["ok"], "to the last tick is believed")
	same(s.watched_fight(_spans([one + ":0:300"]))["ok"], false, "but only once for a fight")
	s.finish_expedition()
	same(s.watched_fight(_spans([one + ":0:300"]))["ok"], false, "also after it")
	var going: GameSession = raid(9602)
	going.salin = {"on": {"oath": true}, "book": SalinCore.empty(), "names": {}}
	Salin.lay(going)
	same(going.watched_fight(_spans([]))["ok"], false, "nothing is taken while they still fight")


func _both_orders() -> void:
	var early: GameSession = _fought(9603)
	var late: GameSession = _fought(9603)
	var spans: Array[String] = _spans([_all_of(early)[0] + ":100:300"])
	check(early.watched_fight(spans)["ok"], "before the fight is put away")
	early.finish_expedition()
	late.finish_expedition()
	check(late.watched_fight(spans)["ok"], "or right after it")
	check(late.salin == early.salin and late.salin.has("watched"), "it comes to the same")     # whatever order the keys were written in
	var row: Dictionary = early.salin["watched"][0]
	for first: bool in [true, false]:                 # somebody is dragged off: they were on the screen all the same
		var s: GameSession = _fought(9617)
		var off: CombatUnit = _ours(s)[2]
		off.gone = true
		var said: Dictionary = {}
		if first:
			said = s.watched_fight(_spans([off.hero.hero_id + ":0:400"]))
		s.raid.taken = {"uid": off.uid, "by": "Goblin", "may": true}
		s.finish_expedition()
		if not first:
			said = s.watched_fight(_spans([off.hero.hero_id + ":0:400"]))
		check(said["ok"] and s.hero(off.hero.hero_id) == null, "somebody who was dragged off had been there, told %s" % ("before" if first else "after"), str(said))
	same([row["day"], row["floor"], row["spans"]], [early.clock.day(), 3, Array(spans)], "day, floor and stretches are kept")


## A real field, slowed down half of the way: the time in the timeline is the one the stretches are in.
func _slowed() -> void:
	var s: GameSession = account(9604, 5)
	calm(s)
	Salin.switch(s, "oath", true)
	s.start_expedition(1, ids(s), ids(s)[0])
	for i: int in 200:
		if i % 40 == 0:
			s.raid.ctl.ce = 100.0
			s.raid.ctl.start_slowmo()
		s.raid.tick()
	check(s.raid.ticks == 200 and Oath.tick_of(s.raid.time) < 150, "slowed down, the clock of the fight falls behind", "%d and %d" % [s.raid.ticks, Oath.tick_of(s.raid.time)])
	var now: int = Oath.tick_of(s.raid.time)
	var u: CombatUnit = _ours(s)[0]
	s.raid._kill_hero(u, "goblin")
	s.raid.outcome = "evacuated"
	same(s.watched_fight(_spans(["%s:0:%d" % [u.hero.hero_id, s.raid.ticks]]))["ok"], false, "a tick the clock never reached cannot have been seen")
	check(s.watched_fight(_spans(["%s:0:%d" % [u.hero.hero_id, now]]))["ok"], "the one it did reach can")
	s.finish_expedition()
	same(s.salin["oath"]["fights"][0]["deaths"][0]["tick"], now, "and the death lies on that clock")


# ------------------------------------------------------------------ told in two ways

func _deaths() -> void:
	var s: GameSession = _alone(9605, ["dead:100:300"])
	var squad: Array = s.salin["oath"]["fights"][0]["who"]
	var all: Array[Dictionary] = Oath.open(s)
	same(all.size(), 1, "one thing is told in two ways")
	var o: Dictionary = all[0]
	same([o["a"], o["b"], o["seen"], o["why"]], [squad[1], squad[2], true, ""], "by these two, and it was seen")
	check(o["says_a"] != o["says_b"] and not (str(o["says_a"]) + str(o["says_b"])).contains("{"), "in words", str(o))
	var deed: Dictionary = Deeds.of(s, o["deed"])
	check(deed["kind"] == "death" and (deed["who"] as Array).has(squad[0]), "it stands beside that death in the Chronicle Mesh")
	var gap: GameSession = _alone(9605, ["dead:0:195", "dead:215:400", "one:0:400"])
	same([Oath.open(gap)[0]["seen"], Oath.open(gap)[0]["why"]], [false, "You were not looking there."], "with a gap in the middle it was not, however long the Master looked at somebody else")
	var was: PackedByteArray = bytes(gap)
	same(gap.swear_oath(Oath.open(gap)[0]["id"]), GameSession.no("You were not looking there."), "and cannot be sworn to")
	same(bytes(gap), was, "which changes nothing")
	var a: HeroData = s.hero(squad[1])
	var b: HeroData = s.hero(squad[2])
	var loyal: Array = [a.loyalty, b.loyalty]
	var r: Dictionary = s.swear_oath(o["id"])
	check(r["ok"], "seen, it can be", str(r))
	same([r["wrong"], r["right"]], [squad[1], squad[2]], "others were beside them, so whoever says alone is wrong")
	check(a.loyalty < loyal[0] and b.loyalty > loyal[1], "it costs with the one and gives with the other")
	var v: Dictionary = Witness.of(s, squad[0])["versions"][squad[1]]
	same([v["stance"], (v["old"] as Array).size()], ["", 1], "they do not say alone any more, and what they thought stays written down")
	check(Oath.open(s).is_empty(), "and nobody disagrees any more")
	check(Deeds.all(s)[-1]["kind"] in ["oath", "word_kept"] and Deeds.all(s)[-1]["who"] == [squad[2]] and Minds.sound(s) == "", "an oath is a deed")
	# Blame: 3 says that 2 could have helped.
	for near: bool in [false, true]:
		var t: GameSession = _fought(9606, 200, func(x: GameSession) -> void:
			_ours(x)[2].hp = _ours(x)[2].max_hp * (1.0 if near else 0.2))
		var who: Array[String] = _all_of(t)
		t.watched_fight(_spans([who[2] + ":100:300"]))
		t.finish_expedition()
		var story: Dictionary = _hush(t, who[0])
		story["versions"][who[3]].merge({"blame": t.hero(who[2]).given_name(), "blame_id": who[2]}, true)
		var c: Dictionary = Oath.open(t)[0]
		same([c["a"], c["b"], c["about"], c["seen"]], [who[3], who[2], who[2], true], "somebody is blamed, and the Master had looked at them")
		same(t.swear_oath(c["id"])["wrong"], who[2] if near else who[3], "unhurt and beside them: it is so" if near else "hardly standing: it is not so")
		same(story["versions"][who[3]]["blame"] == "", not near, "the blame goes only where it was wrong")


## Whether they ran is in what the fight wrote down.
func _ran() -> void:
	for ran: bool in [false, true]:
		var s: GameSession = _fought(9607, 200, func(x: GameSession) -> void:
			if ran:
				x.raid.timeline.append({"at": 8.0, "kind": "panic", "hero": _ours(x)[0].hero.hero_id, "name": "x"}))
		var who: Array[String] = _all_of(s)
		s.watched_fight(_spans([who[0] + ":0:400"]))
		s.finish_expedition()
		var story: Dictionary = _hush(s, who[0])
		story["versions"][who[1]]["stance"] = "running"
		story["versions"][who[2]]["stance"] = "standing"
		var r: Dictionary = s.swear_oath(Oath.open(s)[0]["id"])
		same(r.get("wrong", ""), who[2] if ran else who[1], "they ran, or they did not: ran %s" % ran)
		same(story["versions"][who[1]]["stance"], story["versions"][who[2]]["stance"], "and both tell it that way")


func _accounts() -> void:
	for kind: String in ["ran", "late", "refused", "credit", "kind", "portal"]:
		var s: GameSession = _fought(9608)
		var who: Array[String] = _all_of(s)
		var about: String = who[2] if kind == "credit" else who[0] if kind in ["kind", "portal"] else who[1]
		s.watched_fight(_spans([about + ":100:300"]))
		s.accounts = {"open": {"kind": kind, "day": s.clock.day(), "floor": 3, "teller": who[1], "teller_name": s.hero(who[1]).given_name(), "dead": "" if kind == "credit" else who[0], "dead_name": "X",
			"other": who[2] if kind == "credit" else "", "friend": "" if kind == "credit" else who[3], "bonded": false, "at": 10.0, "then": 10.0, "saw": [] if kind == "portal" else [who[4]], "state": "open", "due": 0}}
		var a: Dictionary = s.accounts["open"]
		s.finish_expedition()
		_hush(s, who[0])
		var all: Array[Dictionary] = Oath.open(s)
		if kind == "portal":
			check(all.is_empty(), "nobody else saw the portal: that is no disagreement")
			continue
		same(all.size(), 1, "%s: two people, two ways" % kind)
		var o: Dictionary = all[0]
		same([o["a"], o["b"], o["about"], o["seen"]], [who[1], who[2] if kind == "credit" else who[4], about, true], "%s: \"%s\" and \"%s\"" % [kind, o["says_a"], o["says_b"]])
		check(not (str(o["says_a"]) + str(o["says_b"])).contains("{") and int(o["deed"]) > 0, "%s can be read, and has a place" % kind)
		check(s.swear_oath(o["id"])["ok"] and a["state"] == "truth" and Accounts.list(s).has(a) and s.accounts["open"].is_empty(), "%s: it ends the way it does when the Master says what they saw" % kind)
		check(Oath.open(s).is_empty() and Accounts.asks(s).is_empty(), "%s: nobody is asked about it again" % kind)
	# Left standing first, and sworn to days later
	var t: GameSession = _fought(9609)
	var w: Array[String] = _all_of(t)
	t.watched_fight(_spans([w[1] + ":0:400"]))
	t.accounts = {"open": {"kind": "refused", "day": t.clock.day(), "floor": 3, "teller": w[1], "teller_name": "T", "dead": w[0], "dead_name": "X", "other": "", "friend": w[3], "bonded": false, "at": 10.0, "then": 10.0, "saw": [w[4]], "state": "open", "due": 0}}
	t.finish_expedition()
	_hush(t, w[0])
	Accounts.answered(t, {"account": 2})
	check(not Witness.blames_master(t, w[1]).is_empty(), "taken on oneself, it is held against the Master")
	check(t.swear_oath(Oath.open(t)[0]["id"])["ok"] and Witness.blames_master(t, w[1]).is_empty() and int(Accounts.list(t)[0]["due"]) == 0, "an oath still clears it")


func _once() -> void:
	var s: GameSession = _alone(9610, ["dead:0:400"])
	var id: String = Oath.open(s)[0]["id"]
	check(CommandGate.word(id), "its id goes over the line")
	var notes: int = s.notes.size()
	Oath.dawn(s)
	Oath.dawn(s)
	same(s.notes.size(), notes + 1, "the Master hears of it once")
	check(s.swear_oath(id)["ok"], "sworn")
	var was: PackedByteArray = bytes(s)
	same(s.swear_oath(id)["reason"], "You have sworn to that already", "once and no more")
	same(s.swear_oath("7:d0:alone")["ok"], false, "and not to something nobody disputes")
	same(bytes(s), was, "neither changes anything")
	var up: GameSession = _alone(9610, ["dead:0:400"])
	var gone: String = Oath.open(up)[0]["a"]
	up.heroes.erase(up.hero(gone))
	check(Oath.open(up).all(func(o: Dictionary) -> bool: return o["a"] != gone and o["b"] != gone), "the dead do not argue")


func _saved() -> void:
	var s: GameSession = _fought(9611)
	var who: Array[String] = _all_of(s)
	s.watched_fight(_spans([who[0] + ":0:400"]))
	var t: GameSession = _copy(s)                     # between the last blow and the way home
	for x: GameSession in [s, t]:
		x.finish_expedition()
		var story: Dictionary = _hush(x, who[0])
		story["versions"][who[1]]["stance"] = "alone"
		story["versions"][who[2]]["stance"] = "shielding"
	same(bytes(t), bytes(s), "saved in between, it is the same fight")
	t = _copy(t)
	same(var_to_str(Oath.open(t)), var_to_str(Oath.open(s)), "and the same argument after loading")
	for x: GameSession in [s, t]:
		x.swear_oath("1:d0:alone")
	same(bytes(t), bytes(s), "and the same oath")
	same(_copy(t).swear_oath("1:d0:alone")["reason"], "You have sworn to that already", "which a loaded account remembers")


## What goes over the line comes to the same there, also what is refused.
func _server() -> void:
	var here: GameSession = _fought(9612)
	var there: GameSession = _copy(here)
	var who: Array[String] = _all_of(here)
	var send: Callable = func(what: String, args: Array) -> void:
		var r: Dictionary = here.callv(what, args)
		var got: Dictionary = CommandGate.open(what, JSON.parse_string(JSON.stringify(CommandGate.pack(args))))
		same(got["why"], "", "%s goes through the gate" % what)
		same(there.callv(what, got["args"]), r, "and is answered in the same words")
	send.call("watched_fight", [_spans([who[0] + ":0:900"])])
	send.call("watched_fight", [_spans([who[0] + ":0:400"])])
	send.call("finish_expedition", [])
	for x: GameSession in [here, there]:
		var story: Dictionary = _hush(x, who[0])
		story["versions"][who[1]]["stance"] = "alone"
		story["versions"][who[2]]["stance"] = "shielding"
	send.call("swear_oath", ["1:d0:alone"])
	send.call("swear_oath", ["1:d0:alone"])
	same((here.salin["oath"]["sworn"] as Array).size(), 1, "one oath was sworn")
	same(Wire.digest(there), Wire.digest(here), "both sides have the same account")


func _three() -> void:
	var s: GameSession = _alone(9613, ["dead:0:400"])
	s.swear_oath("1:d0:alone")
	for i: int in 3:
		s.decision = {}
		s.report = {}
		calm(s)
		var r: Dictionary = s.start_expedition(1, _spans(s.heroes.slice(0, 4).map(func(h: HeroData) -> String: return h.hero_id)), s.heroes[0].hero_id)
		if not check_ok(r):
			return
		s.raid.outcome = "evacuated"
		for u: CombatUnit in s.raid.in_it(0):
			u.gone = true
		s.watched_fight(_spans([]))
		s.finish_expedition()
	same((s.salin["watched"] as Array).map(func(w: Dictionary) -> int: return int(w["fight"])), [2, 3, 4], "the last three fights are kept")
	same([(s.salin["oath"]["fights"] as Array).size(), s.salin["oath"]["sworn"]], [3, []], "and nothing of an older one")


func check_ok(r: Dictionary) -> bool:
	if not r["ok"]:
		check(false, "they go up again", r["reason"])
	return r["ok"]


func _off() -> void:
	var s: GameSession = _fought(9614, 200, Callable(), false)
	same(s.watched_fight(_spans([]))["ok"], false, "switched off, nobody asks")
	s.finish_expedition()
	check(s.salin.is_empty() and Oath.open(s).is_empty() and not s.swear_oath("1:d0:alone")["ok"], "and nothing is written")
	var other: GameSession = _fought(9614, 200, Callable(), false)
	Salin.switch(other, "fate", true)
	other.finish_expedition()
	check(not other.salin.has("oath") and not other.salin.has("watched"), "nor when only another part is on")


# ------------------------------------------------------------------ on the screen

func _screen() -> void:
	var g: Node = suite.root.get_node("GameState")
	var kept: bool = g.autosave
	var before_that: Variant = g.session
	g.autosave = false
	await _watched(g)
	for seen: bool in [true, false]:
		var s: GameSession = _alone(9615, ["dead:0:400"] if seen else ["one:0:400"])
		g.session = s
		var port: SubViewport = SubViewport.new()
		port.size = Vector2i(740, 360)
		suite.root.add_child(port)
		var page: MeshPage = MeshPage.open_on(port, Oath.open(s)[0]["deed"])
		for i: int in 4:
			await suite.process_frame
		var big: Array = page.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return (b as Button).text == "Swear to it")
		var plain: Array = page.find_children("*", "Label", true, false).filter(func(l: Node) -> bool: return (l as Label).text == "You were not looking there.")
		same([big.size(), plain.size()], [1, 0] if seen else [0, 1], "there is a button when it was seen, and a plain line when not: seen %s" % seen)
		if seen and not big.is_empty():
			check((big[0] as Button).size.y >= 48.0 and (big[0] as Button).size.x >= 200.0, "large enough to hit", str((big[0] as Button).size))
			(big[0] as Button).pressed.emit()
			check(Oath.open(s).is_empty() and page._said.begins_with("You swore"), "one touch, and it is sworn", page._said)
		port.queue_free()
		await suite.process_frame
	g.session = before_that
	g.autosave = kept


## A real field with a real camera and the real interface over it.
func _watched(g: Node) -> void:
	var s: GameSession = account(9616, 5)
	calm(s)
	Salin.switch(s, "oath", true)
	s.start_expedition(1, ids(s), ids(s)[0])
	g.session = s
	g.paused = true                                   # the check moves the fight, not the clock on the wall
	var port: SubViewport = SubViewport.new()
	port.size = Vector2i(740, 360)
	suite.root.add_child(port)
	var cam: MasterCamera = MasterCamera.new()
	port.add_child(cam)
	var over: TacticalSwipeOverlay = TacticalSwipeOverlay.new()
	port.add_child(over)
	var view: ArenaView = ArenaView.new()
	port.add_child(view)
	over.view = view
	view.open(s.raid, cam, over)
	var hud: CombatHUD = CombatHUD.new()
	port.add_child(hud)
	hud.open(s.raid, view)
	over.keep_clear = hud.covered
	for old: Node in hud.find_children("*", "Watching", true, false):
		old.free()
	var w: Watching = Watching.beside(hud)
	hud.add_child(w)
	for i: int in 30:
		s.raid.tick()
		await suite.process_frame
	w._now.clear()
	w._look()
	check(not w._now.is_empty(), "the squad stands in the picture", "%s in %s" % [w.body(_ours(s)[0]), hud.get_viewport_rect()])
	print("      on the screen: ", _ours(s).map(func(u: CombatUnit) -> String: return "%s %s" % [w.body(u), w._now.has(u.hero.hero_id)]), " under ", w.under())
	check(w.menu(), "while the game stands still nobody is watching")
	g.paused = false
	check(not w.menu(), "and then they are")
	var page: ColorRect = ColorRect.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	port.add_child(page)
	check(w.menu(), "a page over the fight is a menu")
	page.free()
	var card: PanelContainer = PanelContainer.new()
	var body: Rect2 = w.body(_ours(s)[0])
	hud.add_child(card)
	card.position = body.position - Vector2(20, 20)
	card.size = body.size + Vector2(40, 40)
	w._now.clear()
	w._look()
	check(not w._now.has(_ours(s)[0].hero.hero_id), "whoever stands under a panel that has just been opened is not seen")
	card.free()
	w._now.clear()
	w._look()
	s.raid.outcome = "evacuated"
	w._process(1.0)
	w._process(1.0)
	same((s.salin.get("watched", []) as Array).size(), 1, "when it is over the game is told, once")
	g.paused = false
	port.queue_free()
	await suite.process_frame
