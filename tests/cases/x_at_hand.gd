extends "res://tests/cases/TestCase.gd"
## Small things in the lists: who somebody is close to, what is new, the order, and a base without words.


func title() -> String:
	return "At hand: held names, wet ink, the order of a list"


func run() -> void:
	var s: GameSession = account(9611, 8)
	var a: HeroData = s.heroes[0]
	s.bonds.ties.clear()
	same(HeldName.ties(s, a), [] as Array[Dictionary], "nobody yet")
	s.bonds.bind(a, s.heroes[2], "sworn_enemies", "Bad blood", "t")
	s.bonds.bind(s.heroes[1], a, "bonded", "Close", "t")
	var t: Array[Dictionary] = HeldName.ties(s, a)
	same(t.map(func(r: Dictionary) -> HeroData: return r["who"]), [s.heroes[1], s.heroes[2]], "friends first, whichever of the two the book names first")
	var words: Control = HeldName.close_to(s, a)
	same(words.get_child_count(), 3, "a name, and a line for each")
	words.free()
	check(not Since.waits(s, a), "nobody has been looked at, so nothing is new")
	Since.look(s, a)
	check(not Since.waits(s, a), "just read")
	a.level += 1
	check(Since.waits(s, a) and Since.waits(s, a), "something is new, and asking does not dry it")
	Since.look(s, a)
	check(not Since.waits(s, a), "reading does")
	for by: String in RosterOverlay.ORDERS:
		var l: Array = RosterOverlay.sorted(s, s.heroes, by)
		check(l.size() == s.heroes.size() and s.heroes.all(func(h: HeroData) -> bool: return l.has(h)), "everybody is in it: " + by)
	same(RosterOverlay.sorted(s, s.heroes, "new")[0], s.heroes[-1], "whoever came last stands first")
	same(RosterOverlay.sorted(s, s.heroes, "worn"), Array(Roster.order(s.heroes)), "the worst off as beside the base")
	var names: Array = RosterOverlay.sorted(s, s.heroes, "name").map(func(h: HeroData) -> String: return h.given_name().to_lower())
	var by_hand: Array = names.duplicate()
	by_hand.sort()
	same(names, by_hand, "by name")
	# Held, and let go
	var tree: SceneTree = Engine.get_main_loop()
	var pressed: Array = []
	var b: Button = UiKit.button("x", "", func() -> void: pressed.append(1))
	HeldName.on(b, func() -> Control: return HeldName.close_to(s, a))
	tree.root.add_child(b)
	b.button_down.emit()
	check(is_instance_valid(HeldName.open), "a finger is down")
	var h: HeldName = HeldName.open
	h._from = h.get_global_mouse_position()
	h._process(0.1)
	check(h._card == null, "a tap shows nothing")
	h._process(0.4)
	check(h._card != null and b.disabled, "held, it shows them, and will not count as a press")
	h._process(0.1)                          # no finger on a machine without a screen: that is letting go
	await tree.process_frame
	check(not is_instance_valid(HeldName.open) and not b.disabled and pressed.is_empty(), "let go of, all is as before")
	b.queue_free()
	# Nothing but the yard
	var all: Control = Control.new()
	var seen: Control = Control.new()
	var away: Control = Control.new()
	away.visible = false
	all.add_child(seen)
	all.add_child(away)
	tree.root.add_child(all)
	var bare: OnlyTheYard = OnlyTheYard.new()
	all.add_child(bare)
	check(not seen.visible, "everything is out of sight")
	away.visible = true
	bare._process(0.1)
	check(seen.visible and bare.is_queued_for_deletion(), "and back when something cannot wait")
	all.queue_free()
	finished = true
