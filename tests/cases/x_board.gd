extends "res://tests/cases/x_server.gd"
## The ranking of a server and the look at somebody else's base: only what the server worked out, only a name somebody put up, and
## nothing by which an account could be opened, found or worked out. Devices and lines are those of x_server.


func title() -> String:
	return "Server: the real ranking, and a base seen from outside"


func run() -> void:
	folder = "user://x_board_%d" % OS.get_process_id()
	_wipe(folder)
	server = _new_server()
	_names_shown()
	_facts()
	_on_the_board()
	_not_said()
	_a_look()
	_asked_wrongly()
	_answered_wrongly()
	_merging()
	_many()
	_after_a_restart()
	server.stop()
	_wipe(folder)
	await _the_page()
	finished = true


## An account with a place on the board.
func _player(renown: int, called: String = "", floor_num: int = 3) -> Device:
	var d: Device = _join()
	_gift(d)
	for i: int in 3:
		d.act("summon", ["normal"])
	_both(d, func(s: GameSession) -> void:
		calm(s)
		s.floors_cleared = floor_num
		s.renown = renown)
	if called != "":
		check(d.act("name_base", [called])["ok"], "a base is named %s" % called)
	_settle(d)
	_soon()
	return d


## The list is only put in order once a second.
func _soon() -> void:
	server.board._at = -PublicBoard.FRESH * 2


func _ask(d: Device) -> void:
	var n: int = d.link.board_at
	d.link.ask_board()
	_until(func() -> bool: return d.link.board_at != n, [d])


# ------------------------------------------------------------------ what is told

func _names_shown() -> void:
	for pair: Array in [["Harrow End", "Harrow End"], ["  two   words ", "two words"], ["a\u202Eb\u200Bcd", "abcd"], ["Zo\u0301e\u0301", "Zoe"], ["\u202E\u200B", ""], ["x", ""], ["Örebro’s Gate", "Örebro’s Gate"], ["Ивана", "Ивана"], ["あかり", "あかり"],
		["y".repeat(500), "y".repeat(18)], ["line\nbreak", "linebreak"], ["\uE000\uE001ab", "ab"]]:
		same(PublicBoard.shown_name(pair[0]), pair[1], "a name on somebody else's screen: %s" % JSON.stringify(pair[1]))


func _facts() -> void:
	var s: GameSession = account(77, 4)
	s.base_name = "Lamp Row"
	s.renown = 640
	s.floors_cleared = 4
	s.season["done"] = [{"id": "dark", "day": 3, "how": "kept", "have": 1, "of": 1}, {"id": "road", "day": 9, "how": "lost", "have": 1, "of": 30}]
	var f: Dictionary = PublicBoard.of(s.to_dict())
	same(f, {"name": "Lamp Row", "renown": 640, "floor": 4, "day": s.clock.day(), "people": 4, "dead": 0, "kept": 1}, "seven facts, and these are all of them")
	same(PublicBoard.of(GameSession.from_dict(s.to_dict()).to_dict()), f, "the same after a reload")
	var old: Dictionary = s.to_dict()
	for k: String in ["season", "base_name"]:
		old.erase(k)
	check(PublicBoard.of(old)["kept"] == 0 and PublicBoard.of(old)["name"] == "", "an account from before has no name and no seasons")


# ------------------------------------------------------------------ over the line

func _on_the_board() -> void:
	var a: Device = _player(900, "Harrow End")
	var b: Device = _player(1500, "Low Water")
	var c: Device = _player(1200)
	var d: Device = _player(9000, "", 0)
	_soon()
	_ask(a)
	var rows: Array[Dictionary] = a.link.board
	same(rows.map(func(r: Dictionary) -> String: return r["name"]), ["Low Water", ""], "the other two are on it, by their renown, and one has no name")
	same(rows.map(func(r: Dictionary) -> int: return r["place"]), [1, 2], "with their places")
	same(a.link.board_of, 3, "and it counts whoever asks. Nobody is on it who has cleared nothing")
	same(rows[0]["renown"], b.s().renown, "the numbers are those of the account")
	_agree(a, "asking changes no account")
	# A device may think what it likes about itself
	b.s().renown = 999999
	_soon()
	_ask(a)
	same(a.link.board[0]["renown"], 1500, "what a device makes of its own renown does not arrive here")
	_both(c, func(s: GameSession) -> void: s.renown = 5000)
	c.act("summon", ["normal"])
	_settle(c)
	_soon()
	_ask(a)
	same(a.link.board[0]["renown"], 5000, "what the server worked out does")
	for x: Device in [a, b, c, d]:
		x.link.close()
	_until(func() -> bool: return server.accounts.is_empty(), [])
	var again: Device = _join(a.link.code)
	_ask(again)
	same(again.link.board.size(), 2, "whoever is not playing stays on it")
	again.link.close()


## Everything that goes down the line, letter by letter.
func _not_said() -> void:
	var a: Device = _player(300, "Quiet Row")
	var b: Device = _player(400, "Loud Row")
	_soon()
	_settle(a)
	_last_of(a)
	var said: String = ""
	for ask: Dictionary in [{"t": "board"}, {"t": "visit", "place": 0}]:
		if ask["t"] == "visit":
			for r: Dictionary in PublicBoard.read(JSON.parse_string(said)):
				if r["name"] == "Loud Row":
					ask["place"] = r["place"]
		a.link._wire.send(ask)
		var m: Dictionary = _last_of(a)
		check(m.get("t") == ask["t"] and m.get("ok", true), "%s is answered" % ask["t"], str(m))
		said += JSON.stringify(m)
	check(said.contains("Loud Row"), "the other one is in it")
	var r: Dictionary = _seat(b).record
	var code: String = AccountStore.clean(b.link.code)
	var none: Dictionary = {"id": r["id"], "code": b.link.code, "secret": code.substr(8), "seat": r["seat"], "seed": str(b.s().root), "seed as a real number": str(float(b.s().root)), "hash": (r["hash"] as PackedByteArray).hex_encode() if r["hash"] is PackedByteArray else str(r["hash"]), "base": b.s().citadel.dimension}
	for what: String in none:
		check(str(none[what]).length() > 3 and not said.contains(str(none[what])), "never the %s" % what)
	for h: HeroData in b.s().heroes:
		check(not said.contains(h.hero_name) and not said.contains(h.hero_id), "nor who lives there")
	a.link.close()
	b.link.close()


func _a_look() -> void:
	var a: Device = _player(310)
	var b: Device = _player(4100, "Far Side")
	_both(b, func(s: GameSession) -> void:
		s.memorial.record_death(s.heroes[2], "Ashfall", 4, "Killed by a goblin, Floor 2", 2)
		s._remove(s.heroes[2]))
	b.act("clear_report")
	_settle(b)
	var before: PackedByteArray = FileAccess.get_file_as_bytes(server.store.path(_seat(b).record["id"]))
	var place: int = 0
	for open: bool in [true, false]:           # while they play, and while they sleep
		if not open:
			b.link.close()
			_until(func() -> bool: return server.accounts.size() == 1, [a])
		_soon()
		_ask(a)
		for r: Dictionary in a.link.board:
			if r["name"] == "Far Side":
				place = r["place"]
		a.link.look(place)
		_until(func() -> bool: return not a.link.picture.is_empty(), [a])
		var p: Dictionary = a.link.picture
		check(p.get("name") == "Far Side" and p.get("people") == 2 and p.get("dead") == 1 and (p.get("stands", {}) as Dictionary).has("barracks"), "a look at their base%s" % ("" if open else ", also while nobody is there"), str(p))
		same((p.get("wall", []) as Array).size(), 1, "with the last name on their wall")
		a.link.picture = {}
		_pause(GameServer.LOOK_REST + 50)
	check(FileAccess.get_file_as_bytes(server.store.path(AccountStore.clean(b.link.code).left(8))).size() == before.size(), "and nothing of theirs is written for it")
	_agree(a, "nor does it change whoever looks")
	a.link.close()


func _asked_wrongly() -> void:
	var w: Wire = _plain()
	w.send(_hello())
	w.send({"t": "board"})
	same(_last(w).get("why"), "unknown", "nobody without an account sees the board")
	var d: Device = _player(100)
	for bad: Dictionary in [{"t": "board", "from": 0}, {"t": "visit"}, {"t": "visit", "place": "1"}, {"t": "visit", "place": 1.5}, {"t": "visit", "place": 0}, {"t": "visit", "place": 1, "id": "ABC"}, {"t": "visit", "place": -1}, {"t": "visit", "place": 1e300}]:
		var e: Device = _join(d.link.code)
		_last_of(e)
		e.link._wire.send(bad)
		check(_last_of(e).get("t") == "bye", "%s ends the line" % JSON.stringify(bad))
	var e: Device = _join(d.link.code)
	_last_of(e)
	e.link._wire.send({"t": "visit", "place": 1})
	same(_last_of(e).get("why"), "gone", "a place nobody was told of is nobody")
	e.link._wire.send({"t": "board"})
	_last_of(e)
	e.link._wire.send({"t": "visit", "place": 4999})
	same(_last_of(e).get("why"), "gone", "nor is one that was not in the answer")
	e.link._wire.send({"t": "visit", "place": 1})
	e.link._wire.send({"t": "visit", "place": 1})
	same(_last_of(e).get("why"), "later", "one look after another, and not all at once")
	e.link.close()


## The other direction: a server that says strange things.
func _answered_wrongly() -> void:
	var good: Dictionary = {"name": "Row", "renown": 5, "floor": 3, "day": 4, "people": 5, "dead": 1, "kept": 0, "place": 2}
	same(PublicBoard.read({"rows": [good]}).size(), 1, "a proper row is taken")
	for change: Array in [["name", 7], ["name", "x".repeat(200)], ["renown", -1], ["renown", "5"], ["renown", NAN], ["floor", 1000], ["day", 1.5], ["place", 0], ["place", null], ["dead", INF]]:
		var bad: Dictionary = good.duplicate()
		bad[change[0]] = change[1]
		check(PublicBoard.read({"rows": [good, bad]}).is_empty(), "%s as %s: none of it is" % [change[0], change[1]])
	check(PublicBoard.read({}).is_empty() and PublicBoard.read({"rows": "x"}).is_empty() and PublicBoard.read({"rows": [[], 3]}).is_empty(), "nor an answer without rows")
	var many: Array = []
	many.resize(4000)
	many.fill(good)
	check(PublicBoard.read({"rows": many}).is_empty(), "nor one without end")
	same(PublicBoard.read({"rows": [good.merged({"seed": 5, "id": "A"})]})[0].size(), 8, "and nothing else comes along with it")
	var view: Dictionary = good.merged({"stands": {"barracks": 2, "_evil": 3}, "wall": [{"name": "Tomas", "day": 3}]})
	same(PublicBoard.read_picture(view)["stands"], {"barracks": 2}, "a picture has only buildings there are")
	for change: Array in [["stands", []], ["stands", {"barracks": 1000}], ["stands", {"barracks": "2"}], ["wall", {}], ["wall", [1]], ["wall", [{}, {}, {}, {}]], ["wall", [{"name": 1, "day": 1}]]]:
		var bad: Dictionary = view.duplicate()
		bad[change[0]] = change[1]
		check(PublicBoard.read_picture(bad).is_empty(), "%s as %s: no picture" % [change[0], str(change[1]).left(30)])


func _merging() -> void:
	var s: GameSession = account(77, 1)
	s.renown = 700
	var mine: Array[Dictionary] = s.rankings()
	var was: String = str(mine)
	var place: int = s.my_rank()
	var real: Array[Dictionary] = [{"name": "High", "renown": 99999, "place": 1}, {"name": "Even", "renown": 700, "place": 2}, {"name": "", "renown": 0, "place": 3}]
	var all: Array[Dictionary] = PublicBoard.merged(mine, real)
	same(all.size(), 28, "the invented ones, the real ones, and you")
	check(all[0]["name"] == "High" and all[0]["rank"] == 1, "whoever has more stands higher, real or not")
	for i: int in range(1, all.size()):
		if all[i]["rank"] != i + 1 or all[i]["renown"] > all[i - 1]["renown"]:
			check(false, "place %d is in order" % (i + 1))
	var me: int = all.find_custom(func(r: Dictionary) -> bool: return r["you"])
	check(all[me + 1]["name"] == "Even", "of two that are even you see yourself first")
	check(str(s.rankings()) == was and s.my_rank() == place, "and the place that pays is what it was: both sides have to agree on it")


func _many() -> void:
	var b: PublicBoard = PublicBoard.new()
	for i: int in 5000:
		b.facts["A%04d" % i] = {"name": "", "renown": (i * 7919) % 10007, "floor": 1, "day": 1, "people": 5, "dead": 0, "kept": 0}
	var t: int = Time.get_ticks_msec()
	var a: Dictionary = b.answer("A2500")
	var first: int = Time.get_ticks_msec() - t
	var sent: int = JSON.stringify({"rows": a["rows"]}).length()
	check((a["rows"] as Array).size() in range(PublicBoard.MOST, PublicBoard.MOST + 2 * PublicBoard.NEAR + 1) and sent < 8000, "of five thousand only the top and the neighbours are sent, %d letters" % sent)
	check(first < 400, "put in order in %d ms, once a second at most" % first)
	t = Time.get_ticks_msec()
	b._stale = true
	for i: int in 100:
		b.answer("A2500")
	check(Time.get_ticks_msec() - t < 400, "however many ask")
	check(PublicBoard.read(JSON.parse_string(JSON.stringify({"rows": a["rows"]}))).size() == (a["rows"] as Array).size(), "and a device takes it")


func _after_a_restart() -> void:
	var a: Device = _player(20000, "Long Watch")
	a.link.close()
	_put_down()
	_kill()
	var b: Device = _join()
	_ask(b)
	check(b.link.board.size() > 3 and b.link.board[0]["name"] == "Long Watch", "a server that was started again knows them all from the disk", str(b.link.board.size()))
	b.link.close()
	_put_down()


# ------------------------------------------------------------------ the client

func _text(n: Node) -> String:
	var out: String = ""
	for l: Node in n.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree():
			out += (l as Label).text + "\n"
	return out


func _the_page() -> void:
	var g: Node = suite.root.get_node("GameState")
	var kept: bool = g.autosave
	g.autosave = false
	var s: GameSession = account(77, 3)
	s.floors_cleared = 3
	s.renown = 700
	g.session = s
	var a: ArchiveOverlay = ArchiveOverlay.new()
	a.tab = "ranking"
	suite.root.add_child(a)
	await suite.process_frame
	check(not _text(a).contains("on this server") and _text(a).contains("You are number %d" % s.my_rank()), "offline the page is what it was")
	a.free()
	g.link = ServerLink.new()
	g.link.board.assign([{"name": "Low Water", "renown": 99999, "floor": 9, "day": 30, "people": 14, "dead": 6, "kept": 2, "place": 1}])
	g.link.board_of = 2
	a = ArchiveOverlay.new()
	a.tab = "ranking"
	suite.root.add_child(a)
	await suite.process_frame
	var seen: String = _text(a)
	check(seen.contains("Low Water") and seen.contains("Floor 9") and seen.contains("6 on the wall"), "on a server the real ones stand beside the others, with what is known of them")
	check(seen.contains("You are number %d" % (s.my_rank() + 1)), "and count")
	a.free()
	g.link = null
	g.session = null
	g.autosave = kept
