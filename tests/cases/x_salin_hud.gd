extends TestCase
## What the player sees of a word: the buttons, the shadows before the bodies, the line afterwards, and the page before the door.
## The word itself is written by hand (tests/SalinDev.gd), in the format of docs/SALIN.md.

const Dev: GDScript = preload("res://tests/SalinDev.gd")


func title() -> String:
	return "Salin: words on the screen"


func run() -> void:
	var g: Node = suite.root.get_node("GameState")
	var old: Variant = g.session
	var saves: bool = g.autosave
	g.autosave = false
	g.paused = true                      # the words by hand are not a whole word: no rule may run on them
	_shadows()
	_words()
	await _hud(g)
	await _page(g)
	g.session = old
	g.autosave = saves
	g.paused = false
	finished = true


func _in(seed_value: int, count: int = 3) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	s.salin_switch("all", true)
	s.salin_switch("theft", true)
	Dev.copies(s, count)
	Dev.stolen(s, 1)
	s.start_expedition(1, ids(s), s.heroes[0].hero_id)
	return s


# ------------------------------------------------------------------ where they believe they have to be

func _shadows() -> void:
	var s: GameSession = _in(811)
	var sim: CombatSimulator = s.raid
	same(SalinShadows.places(sim).size(), 0, "no word, no shadows")
	Dev.shout(sim)
	var a: CombatUnit = sim.living(0)[1]
	var b: CombatUnit = sim.living(0)[2]
	var all: Array[Dictionary] = SalinShadows.places(sim)
	same(all.map(func(p: Dictionary) -> Array: return [p["uid"], p["steps"], p["how"], p["first"]]),
		[[a.uid, "1", "did", true], [b.uid, "1", "heard", true], [b.uid, "2", "heard", false]], "one shadow for every place, numbered, with how each of them knows it")
	check(all.all(func(p: Dictionary) -> bool: return not p.has("right")), "a shadow does not say who has it wrong")
	var does: Array = sim.mind["salin"]["fight"]["now"]["does"][b.uid]
	var far: Vector2 = does[1]["at"]
	does[1]["at"] = (does[0]["at"] as Vector2) + Vector2(0.3, 0)
	same(SalinShadows.places(sim)[1]["steps"], "1, 2", "two steps in one place are one shadow with both numbers")
	does[1]["at"] = far
	does[0]["at"] = all[0]["at"]
	var both: Array[Dictionary] = SalinShadows.places(sim)
	check(both[1]["at"] == both[0]["at"] and (both[1]["shown"] as Vector2).distance_to(both[0]["shown"]) > 0.5, "two people who believe in the same place are drawn side by side", str(both))
	does.reverse()
	same(SalinShadows.places(sim)[1]["steps"], "1", "the first step comes first, however they are written down")
	does.reverse()
	does[0]["done"] = true
	all = SalinShadows.places(sim)
	same([all.size(), all[1]["steps"], all[1]["first"]], [2, "2", true], "what is done has no shadow any more, and the path begins at the body again")
	b.dead = true
	same(SalinShadows.places(sim).size(), 1, "nor has somebody who fell")


# ------------------------------------------------------------------ in plain words

func _words() -> void:
	var m: Dictionary = Salin.table()["ready"]
	same(CopiesPage.tells(m, m["beats"]), [["As the lure", "stands in front"], ["As the runner", "goes round behind, then strikes"]] as Array[Array], "the word as it was")
	var seen: Array[String] = [str(CopiesPage.tells(m, m["beats"]))]
	for c: Dictionary in SalinCore.mistakes(m):
		var text: String = str(CopiesPage.tells(m, SalinCore.changed(m, c)))
		check(not seen.has(text), "%s, beat %d: reads unlike every other copy" % [c["kind"], c["beat"]], text)
		seen.append(text)
	check(seen.any(func(t: String) -> bool: return t.contains("goes round in front")) and seen.any(func(t: String) -> bool: return t.contains("strikes first")), "a wrong side and a wrong order are said in so many words", str(seen))
	check(not str(seen).to_lower().contains("wrong"), "and nobody is told that it is wrong")


# ------------------------------------------------------------------ over the fight

func _hud(g: Node) -> void:
	SalinHud._lessons = SalinHud.LESSONS      # what the marks mean has been read: _many looks at that
	for at: Vector2i in [Vector2i(740, 360), Vector2i(1280, 720)] as Array[Vector2i]:
		var where: String = "%dx%d" % [at.x, at.y]
		var s: GameSession = _in(812)
		var sim: CombatSimulator = s.raid
		sim.mind["salin"]["fight"]["last"] = "From before."
		g.session = s
		var port: SubViewport = SubViewport.new()
		port.size = at
		suite.root.add_child(port)
		var hud: CombatHUD = CombatHUD.new()
		port.add_child(hud)
		var view: ArenaView = ArenaView.new()
		hud.open(sim, view)
		var over: SalinHud = hud._salin
		await _frames(4)
		var before: PackedByteArray = var_to_bytes(sim.mind)
		check(not over._line.visible, where + ": a line from before the screen was there is not news")
		var all: Array[Node] = over._row.get_children()
		same(all.map(func(b: Button) -> String: return b.text), ["Well!", "Bluff", "Ash!", "Hold the gate!"], where + ": a button for each word, the one nobody knows last, and a bluff only for the one they know")
		check(all.all(func(b: Button) -> bool: return b.size.x >= 47.9 and b.size.y >= 47.9 and Rect2(Vector2.ZERO, at).encloses(b.get_global_rect())), where + ": big enough, and on the screen")
		same([_bound(all[0]), _bound(all[1])], [["well", false], ["well", true]], where + ": each shouts its own word, and the bluff is a bluff")
		check(not (all[3] as Button).disabled and (all[3] as Button).get_theme_color("font_color") != (all[0] as Button).get_theme_color("font_color"), where + ": a word nobody knows is pale and can be pressed")
		g.paused = false
		over._shout("no such word", false)
		check(hud._hint.visible and hud._hint_text.text == SalinFight.problem(sim, "no such word"), where + ": a word that cannot be shouted says why", hud._hint_text.text)
		g.paused = true
		for text: String in ["Mira was only told, and went round in front.", "Mira was only told about the old well by somebody who had only been told, and so she went round in front of it where everybody could see her."]:
			sim.mind["salin"]["fight"]["last"] = text
			await _frames(3)
			var line: Rect2 = over._line.get_global_rect()
			check(over._line.visible and over._said.text == text and not line.intersects(hud._cards.get_global_rect()) and not line.intersects(hud._right.get_global_rect()) and line.position.y > at.y * 0.4 and line.position.x >= 0.0,
				"%s: %d letters stand over the cards and beside the orders" % [where, text.length()], str(line))
			check(over._left > 3.5 and hud.covered().has(line), where + ": long enough to read, and names keep out of it")
		var why: String = "Mira only heard about this at supper, and went to the front."
		sim.mind["salin"]["fight"]["now"] = {"id": "well", "why": why, "does": {}, "target": -1}
		await _frames(2)
		check(over._line.visible and over._said.text == why, where + ": who has it wrong is said while they are still at it", over._said.text)
		over._left = 1.0
		sim.mind["salin"]["fight"]["now"] = {}
		sim.mind["salin"]["fight"]["last"] = why
		await _frames(2)
		check(over._said.text == why and over._left > 1.0, where + ": and stays a little longer when that was all there was to it", str(over._left))
		over._left = 0.0
		await _frames(2)
		check(not over._line.visible and view.foot_room == 0.0, where + ": then it is gone, and the camera has its room back")
		sim.events.append({"t": "salin_line"})
		g.raid_ticked.emit(sim)
		await _frames(2)
		check(over._line.visible, where + ": the same line a second time is shown a second time")
		sim.mind["salin"]["fight"]["last"] = "From before."
		same(var_to_bytes(sim.mind), before, where + ": all of this only read the fight")
		sim.mind["salin"]["on"]["theft"] = false
		over._ask()
		check(not over._row.get_children().any(func(b: Button) -> bool: return b.text == "Bluff"), where + ": without theft there is no bluff")
		view.free()
		port.queue_free()
		await suite.process_frame
	await _many(g)
	var plain: GameSession = raid(813)
	g.session = plain
	var hud: CombatHUD = CombatHUD.new()
	suite.root.add_child(hud)
	var view: ArenaView = ArenaView.new()
	hud.open(plain.raid, view)
	check(hud._salin == null and hud.find_children("*", "SalinHud", true, false).is_empty(), "switched off, the fight looks as it did")
	view.free()
	hud.queue_free()


## Six words, and what the marks mean.
func _many(g: Node) -> void:
	var s: GameSession = _in(815, 6)
	g.session = s
	var port: SubViewport = SubViewport.new()
	port.size = Vector2i(740, 360)
	suite.root.add_child(port)
	var hud: CombatHUD = CombatHUD.new()
	port.add_child(hud)
	var view: ArenaView = ArenaView.new()
	hud.open(s.raid, view)
	await _frames(3)
	var over: SalinHud = hud._salin
	var seen: Array[String] = []
	for page: int in 2:
		var texts: Array = over._row.get_children().map(func(b: Button) -> String: return b.text)
		check(texts.back() == "More" and texts.size() <= 5, "six words: page %d has three of them and a way on" % (page + 1), str(texts))
		check(over._row.get_children().all(func(b: Button) -> bool: return Rect2(0, 0, 740, 360).encloses(b.get_global_rect())), "and they fit on the screen", str(over._row.get_global_rect()))
		for t: String in texts:
			if t != "More" and t != "Bluff":
				seen.append(t)
		over._turn_page()
		await _frames(2)
	same(seen.size(), 6, "all six can be reached")
	same([seen[0], seen[5]], ["Well!", "Hold the gate!"], "and the one nobody knows is the last")
	same((over._row.get_child(0) as Button).text, "Well!", "after the last page comes the first")
	var kept: int = SalinHud._lessons
	SalinHud._lessons = 0
	var shown: Array[bool] = []
	for i: int in 3:
		Dev.shout(s.raid)
		s.raid.mind["salin"]["fight"]["now"]["since"] = float(i)
		await _frames(2)
		shown.append(over._legend.visible)
		same(view.foot_room > 0.0, over._legend.visible, "shout %d: the camera makes room for it exactly while it is up" % (i + 1))
		over._learned = 0.0
		await _frames(2)
	same(shown, [true, true, false] as Array[bool], "what the marks mean is said with the first two shouts, and then never again")
	SalinHud._lessons = kept
	view.free()
	port.queue_free()
	await suite.process_frame


## What a button hands to _shout.
func _bound(b: Button) -> Array:
	for c: Dictionary in b.pressed.get_connections():
		if (c["callable"] as Callable).get_method() == "_shout":
			return (c["callable"] as Callable).get_bound_arguments()
	return []


func _frames(n: int) -> void:
	for i: int in n:
		await suite.process_frame


# ------------------------------------------------------------------ before the door

func _page(g: Node) -> void:
	var s: GameSession = account(814)
	calm(s)
	g.session = s
	check(not await _has_words(), "switched off, there is no page of words")
	s.salin_switch("all", true)
	Dev.copies(s)
	check(await _has_words(), "switched on, a button on the expedition page opens it")
	var port: SubViewport = SubViewport.new()
	port.size = Vector2i(740, 360)
	suite.root.add_child(port)
	var page: CopiesPage = CopiesPage.make(ids(s))
	port.add_child(page)
	await _frames(4)
	var said: Array = page.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	for text: String in ["Well!", "was there", "saw it", "heard it from " + s.heroes[1].given_name(), "does not know it", "goes round behind, then strikes", "goes round in front, then strikes", "strikes first, then goes round behind"]:
		check(said.has(text), "the page says: " + text, str(said))
	for h: HeroData in s.heroes:
		check(said.has(h.given_name()), "%s has a row" % h.given_name())
	check(not " ".join(PackedStringArray(said)).to_lower().contains("wrong"), "and never that anybody is wrong")
	for l: Label in page.find_children("*", "Label", true, false):
		if l.text.contains("strikes"):
			check(l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x <= l.size.x + 0.5, "at 740x360 the words fit: " + l.text, str(l.size))
	port.queue_free()
	var both: Dictionary = {"roles": ["a", "b"], "beats": [{"who": "a", "does": "strike", "to": "target", "side": "", "when": 0}, {"who": "b", "does": "strike", "to": "target", "side": "", "when": 1}]}
	var parts: Array[Array] = CopiesPage.tells(both, both["beats"])
	check(parts[0][0] != parts[1][0], "two who both strike are called by two names", str(parts))
	s.salin_switch("theft", true)
	Dev.stolen(s, 1)
	var trip: ExpeditionOverlay = ExpeditionOverlay.new()
	suite.root.add_child(trip)
	await _frames(2)
	check(trip.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == Theft.known(s, 1)) and Theft.known(s, 1) != "", "the page before the door says which word they know up there")
	trip.queue_free()


func _has_words() -> bool:
	var trip: ExpeditionOverlay = ExpeditionOverlay.new()
	suite.root.add_child(trip)
	await _frames(2)
	var found: Array[Node] = trip.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Words")
	if not found.is_empty():
		(found[0] as Button).pressed.emit()
		found = trip.find_children("*", "CopiesPage", true, false)
	trip.queue_free()
	return not found.is_empty()
