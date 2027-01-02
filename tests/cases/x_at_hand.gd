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
	h._process(0.1)
	check(h._card == null, "a tap shows nothing")
	h._process(0.4)
	check(h._card != null and b.disabled, "held, it shows them, and will not count as a press")
	h._process(0.1)                          # no finger on a machine without a screen: that is letting go
	await tree.process_frame
	check(not is_instance_valid(HeldName.open) and not b.disabled and pressed.is_empty(), "let go of, all is as before")
	b.queue_free()
	_edges(s, tree)
	_handed(tree)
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
	_seen_only()
	finished = true


## A number that changed, a person at the edge, what can be taken back, a hand, and the page over a lost floor.
func _edges(s: GameSession, tree: SceneTree) -> void:
	var l: Label = Label.new()
	HandLine.tell(l, "10", 10.0)
	check(not HandLine.under(l), "the first number is no change")
	HandLine.tell(l, "10", 10.0)
	check(not HandLine.under(l), "nor is the same one")
	HandLine.tell(l, "9", 9.5, 3.0)
	check(not HandLine.under(l), "nor what trickles")
	HandLine.tell(l, "40", 40.0, 3.0)
	check(HandLine.under(l), "a real change is underlined")
	HandLine.advance(HandLine.STAYS + 0.1)
	check(not HandLine.under(l), "for a few seconds")
	l.free()
	PinnedPage.pin(s, s.heroes[1].hero_id)
	check(PinnedPage.is_pinned(s, s.heroes[1].hero_id) and not PinnedPage.is_pinned(s, s.heroes[0].hero_id), "one at a time is kept at the edge")
	var p: PinnedPage = PinnedPage.new()
	tree.root.add_child(p)
	p.refresh(s)
	check(p.visible and p._name.text == s.heroes[1].given_name() and p._does.text != "", "it says who and what they do")
	s.clock.hours += 24
	p.refresh(s)
	check(not p.visible, "and comes off the next day")
	s.clock.hours -= 24
	PinnedPage.pin(s, s.heroes[1].hero_id)
	p.refresh(s)
	check(not p.visible, "or when it is taken off")
	p.queue_free()
	s.undo_log.assign([{"what": "one", "day": s.clock.day(), "changed": {}}, {"what": "two", "day": s.clock.day(), "changed": {}}, {"what": "three", "day": s.clock.day(), "changed": {}}, {"what": "four", "day": s.clock.day(), "changed": {}}])
	same(Undo.last(s, 3), ["four", "three", "two"] as Array[String], "the last three, the newest first")
	s.undo_log.clear()
	same(Undo.last(s, 3), [] as Array[String], "or none")
	check(HandWriting.of("a") == HandWriting.of("a") and (HandWriting.of("a") as FontVariation).variation_transform != (HandWriting.of("b") as FontVariation).variation_transform, "everybody has a hand of their own, and keeps it")
	var page: LastPage = LastPage.over(tree.root)
	page._t = LastPage.TAKES
	same(page.covers(), 1.0, "in the end all of it is under the page")
	page.leaving = true
	page._process(1.0)
	check(page.is_queued_for_deletion(), "and then it goes")
	# The album, and the hour after the last cart
	s.clock.hours = 24 * 9 + HousePicture.ALBUM_HOUR
	while s.clock.day() % HousePicture.ALBUM_EVERY != 0 or s.clock.hour_of_day() != HousePicture.ALBUM_HOUR:
		s.clock.hours += 1
	var at: String = HousePicture.album_path(s, s.clock.day())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(at))
	check(HousePicture.album_waits(s), "on the tenth evening a picture is due")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(HousePicture.ALBUM))
	Image.create_empty(8, 6, false, Image.FORMAT_RGB8).save_jpg(at)
	check(not HousePicture.album_waits(s) and HousePicture.album(s).size() >= 1 and int(HousePicture.album(s)[0]["day"]) == s.clock.day(), "and then it is in the book")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(at))
	var still: int = 0
	for i: int in 24 * 7:
		s.clock.hours += 1
		still += int(Soundscape.guests_gone(s))
	same(still, 1, "one quiet hour in a week")


## An order drawn from one to another, the day as a strip, and gear looked at before it is given.
func _handed(tree: SceneTree) -> void:
	var was: GameSession = GameState.session
	var s: GameSession = account(9612, 6)
	GameState.session = s
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	a.station = "barracks"
	b.station = "barracks"
	check(not HeldName.can_hand(s, a.hero_id), "sleep is nothing to hand on")
	check(bool(s.assign_hero_to_station(a.hero_id, "yard")["ok"]), "one of them trains")
	check(HeldName.can_hand(s, a.hero_id), "work is")
	var node: Node = Node.new()
	tree.root.add_child(node)
	check(bool(HeldName.give(node, a.hero_id, b.hero_id)["ok"]), "handed on")
	same([a.station, b.station], ["yard", "yard"], "both are there now")
	check(not bool(HeldName.give(node, a.hero_id, "nobody")["ok"]), "nobody is nobody")
	node.queue_free()
	s.notes.clear()
	for n: Array in [["Day 2  06:10", "old"], ["Day 3  06:10", "one"], ["Day 3  09:30", "two"], ["Day 3  09:50", "three"]]:
		s.notes.append({"at": n[0], "text": n[1], "tone": "plain", "about": ""})
	var day: Array[Array] = DayStrip.of_day(s, 3)
	same(day.size(), 3, "only that day")
	same(DayStrip.near(day, 10.0).map(func(r: Array) -> String: return r[1]["text"]), ["two", "three"], "what was said round ten")
	same(DayStrip.near(day, 8.0).map(func(r: Array) -> String: return r[1]["text"]), ["one"], "nothing since: the last thing before")
	check(DayStrip.near(day, 3.0).is_empty(), "nothing yet at three")
	var before: String = str([a.visual, a.armour, a.weapon, a.equipped_weapon_durability])
	var mail: HeroData = GearTry.dressed(a, {"kind": "mail", "name": "Mail", "quality": 1.2, "mark": "", "masterwork": false, "slot": "body"}, true)
	same(mail.visual["body"], "body_mail", "on the copy it is worn")
	check(mail.armour_worth() > a.armour_worth(), "and it turns more away")
	var blade: Dictionary = a.weapon.duplicate(true)
	blade["quality"] = 1.5
	same(GearTry.lines(GearTry.dressed(a, blade, false), false)[0][1], "150%", "a better blade says so")
	same(str([a.visual, a.armour, a.weapon, a.equipped_weapon_durability]), before, "looking changed nothing about them")
	# The crest
	check(not bool(s.set_crest(0, 0, "crown")["ok"]) and s.crest.is_empty(), "a sign has to be found first")
	check(not bool(s.set_crest(9, 0, "door")["ok"]), "no such shape")
	check(bool(s.set_crest(1, 3, "pot")["ok"]), "the pot is there from the start")
	same(s.crest, {"shape": 1, "cloth": 3, "sign": "pot"}, "and stands on the cloth")
	s.floors_cleared = 10
	check(Crest.found(s, "crown") and Crest.found(s, "tower"), "what happened gives signs")
	check(bool(s.set_crest(2, 1, "crown")["ok"]), "which can be used")
	s.floors_cleared = 0
	check(bool(s.set_crest(0, 1, "crown")["ok"]), "and stay on the cloth")
	same(GameSession.from_dict(JSON.parse_string(JSON.stringify(s.to_dict()))).crest, {"shape": 0, "cloth": 1, "sign": "crown"}, "also after a save")
	same(Crest.read({"sign": "nonsense"}), {}, "nonsense is none")
	GameState.session = was


## What is only looked at: puddles, black shapes before a fire, a bucket on its chain.
func _seen_only() -> void:
	var skin: ShaderMaterial = ShaderMaterial.new()
	skin.shader = load("res://render/shaders/world_ground.gdshader")
	var who: Array = []
	for i: int in 20:
		who.append([Vector3(i, 0, 0), 1.78, Color.RED])
	GroundMesh.mirror(skin, who, Vector3(19, 0, 0))
	var at: PackedVector4Array = skin.get_shader_parameter("walker_at")
	check(int(skin.get_shader_parameter("walkers")) == 12 and at.size() == 12 and at[0].x == 19.0, "a puddle shows those who stand nearest")
	GroundMesh.mirror(skin, [], Vector3.ZERO)
	same(int(skin.get_shader_parameter("walkers")), 0, "and nobody when nobody is there")
	var r: GameSession = raid(4, 1)
	var sim: CombatSimulator = r.raid
	sim.twist = {}
	sim.bp.water = 0.0
	sim.bp.weather = ""
	var some: int = 0
	for i: int in 200:
		sim.body_seed = i
		some += int(Silhouettes.fits(sim, 0.3))
	check(some > 30 and some < 90 and not Silhouettes.fits(sim, 1.0), "once in a while, and only when the day is dim", str(some))
	sim.time = 20.0
	check(not Silhouettes.moment(sim), "not before they are at each other")
	var all: Array[CombatUnit] = sim.in_it(1)
	for i: int in all.size():
		all[i].gone = i > 0
	CombatUnit.leavings += 1
	all[0].pos = sim.in_it(0)[0].pos + Vector2(1, 0)
	check(Silhouettes.moment(sim), "but when the last of theirs stands before one of ours")
	same(Soundscape._bucket(3, 0.0).size(), 4, "three pulls, and then water")
