class_name HeroDossierPanel extends Control
## Slides in from the right and takes 38% of the screen, so the base stays visible beside it.

signal closed
signal action_requested(action: String, hero_id: String)

const WIDTH: float = 0.38

var hero_id: String = ""
var _panel: PanelContainer
var _body: VBoxContainer
var _slide: float = 1.0
var _plate: HeroPlate
var _placed: float = -1.0
var _leaving: bool = false
var _sure: bool = false
var _reading: bool = false             # their diary is open
var _signed: bool = false              # the contract button has been pressed once
var _scroll: ScrollContainer
var _tab: String = "orders"
var _news: Array[String] = []          # what has changed since the page was last opened; it stays while it is open
var _stale: bool = false               # an hour went by while a finger was on the page


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	_panel = PanelContainer.new()
	var s: StyleBoxFlat = UiKit.box(Color(UiKit.SLATE, 0.98), UiKit.LINE, 0, 0.0, 0)
	s.border_width_left = 1
	_panel.add_theme_stylebox_override("panel", s)
	_panel.anchor_left = 1.0 - WIDTH
	_panel.anchor_right = 1.0
	_panel.anchor_bottom = 1.0
	add_child(_panel)
	_body = UiKit.col([], 0)
	_panel.add_child(_body)
	EventBus.state_changed.connect(_on_change)
	visible = false                # the panel keeps its place while it is out of view, so it must not take touches
	_process(0.0)


func show_hero(id: String) -> void:
	if id != hero_id or _leaving:
		var of: HeroData = GameState.session.hero(id) if GameState.session != null else null
		_news = Since.look(GameState.session, of) if of != null else [] as Array[String]
		if not _news.is_empty():
			_tab = "orders"
	hero_id = id
	_sure = false
	Onboarding.read_someone(GameState.session)
	_scroll = null
	_leaving = false
	visible = true
	refresh()


func dismiss() -> void:
	_reading = false
	_leaving = true
	closed.emit()


## Slides over 180 ms, then leaves the panel alone: nothing is placed again while it stands still.
func _process(delta: float) -> void:
	_slide = move_toward(_slide, 1.0 if _leaving or hero_id == "" else 0.0, delta * 5.6 if UiKit.motion else 1.0)
	if _slide != _placed:
		_placed = _slide
		_panel.offset_transform_enabled = _slide > 0.0
		_panel.offset_transform_position_ratio = Vector2(_slide * _slide, 0)
	if _stale and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_stale = false
		refresh.call_deferred()
	if _slide >= 1.0 and _leaving:
		visible = false
		hero_id = ""


## Life goes on beside the page. It is not made again under a finger, or the press would be lost.
func _on_change() -> void:
	_stale = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and visible
	if not _stale:
		refresh()


func refresh() -> void:
	if hero_id == "" or GameState.session == null or _body == null:
		return
	var s: GameSession = GameState.session
	var h: HeroData = s.hero(hero_id)
	if h == null:
		dismiss()
		return
	var keep: int = _scroll.scroll_vertical if _scroll != null else 0
	var turned: TurnedHero = _plate.give_live() if _plate != null and is_instance_valid(_plate) else null
	if turned != null and _plate.hero != h:
		turned.queue_free()
		turned = null
	UiKit.clear(_body)
	_plate = _card(h)
	_body.add_child(_plate)
	_plate.let_turn(turned)
	var tabs: HBoxContainer = UiKit.row([], 0)
	for t: Array in [["orders", "Orders"], ["kit", "Skills"], ["story", "Person"]]:
		tabs.add_child(UiKit.grow(UiKit.tab(t[1], _tab == t[0], func() -> void:
			_tab = t[0]
			_sure = false
			_reading = false
			_signed = false
			_scroll = null
			refresh())))
	_body.add_child(tabs)
	var c: VBoxContainer = UiKit.col([], 11)
	match _tab:
		"orders":
			_orders(c, s, h)
		"kit":
			_kit(c, h)
		"story":
			_story(c, s, h)
	_scroll = UiKit.scroll(UiKit.pad(c, 14, 12, 12, 16))
	_body.add_child(_scroll)
	if keep > 0:             # a press on a button far down must not jump back to the top
		await get_tree().process_frame
		if is_instance_valid(_scroll):
			_scroll.scroll_vertical = keep


## The person, large, with their name over the light of their rank.
func _card(h: HeroData) -> HeroPlate:
	var tall: float = clampf(get_viewport_rect().size.y * 0.37, 118.0, 230.0)
	var words: VBoxContainer = UiKit.col([UiKit.row([UiKit.stars(h.star_rank, 17), UiKit.fit(Psyche.mood(h), 15, _mood_color(h), "strong")], 7),
		UiKit.named(h.hero_name, 24, UiKit.TEXT, 17)], -2)
	var rank: Label = UiKit.label("%s, level %d of %d" % [h.hero_class, h.level, h.level_cap()], 15, UiKit.SOFT)
	words.add_child(rank)
	var plate: HeroPlate = HeroPlate.make(h, Vector2(0, tall), words)
	plate.lean = 0.79
	plate.resized.connect(_keep_off_the_face.bind(plate, rank, rank.text))
	words.offset_left = 14
	words.offset_bottom = -8
	var x: Button = UiKit.sign_button("close", "Close", dismiss)
	x.anchor_left = 1.0
	x.anchor_right = 1.0
	x.offset_left = -50
	x.offset_top = 2
	plate.add_child(x)
	var held: bool = PinnedPage.is_pinned(GameState.session, h.hero_id)
	var pin: Button = UiKit.sign_button("mark", "Take it off the edge" if held else "Keep at the edge today", func() -> void:
		PinnedPage.pin(GameState.session, h.hero_id)
		refresh())
	pin.modulate = UiKit.GOLD if held else Color(1, 1, 1, 0.8)
	pin.anchor_left = 1.0
	pin.anchor_right = 1.0
	pin.offset_left = -50
	pin.offset_top = 48
	pin.add_theme_stylebox_override("normal", UiKit.box(Color(UiKit.SLATE, 0.62), UiKit.LINE, 0, 0.0, 0))      # on fair hair it was lost
	plate.add_child(pin)
	return plate


## On a wide card the face has the right part. The line under the name stops short of the slant: it gets smaller, and then the level
## goes on a line of its own and a long class name breaks between its words. A name may run on.
static func _keep_off_the_face(plate: HeroPlate, line: Label, whole: String) -> void:
	var wide: bool = plate._wide()
	var room: float = maxf(plate._pane().position.x - 20.0, 60.0)      # 14 in from the left, and a gap
	var font: Font = line.get_theme_font("font")
	var size: int = UiKit.pt(15)
	while wide and size > 11 and font.get_string_size(whole, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1                            # a short card has no room for another line: give up size first, as the name does
	line.add_theme_font_size_override("font_size", size)
	var wider: Callable = func(t: String) -> bool: return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room
	var text: String = whole
	if wide and wider.call(whole):
		var lines: PackedStringArray = []
		for word: String in whole.get_slice(", level ", 0).split(" "):
			if not lines.is_empty() and not wider.call(lines[-1] + " " + word):
				lines[-1] += " " + word
			else:
				lines.append(word)
		lines.append("level " + whole.get_slice(", level ", 1))
		text = "\n".join(lines)
	line.text = text
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if wide else Control.SIZE_FILL
	line.custom_minimum_size.x = room if wide else 0.0


## Their question to you, with what you can answer.
func _asks(c: VBoxContainer, h: HeroData) -> void:
	var ill: Array[String] = Selves.illness_lines(GameState.session, h)
	if not ill.is_empty():
		c.add_child(UiKit.para("\n".join(ill), 15, UiKit.MARK))
		if not Selves.sick(h).has("word"):
			c.add_child(UiKit.button(str(Selves.table()["ill"]["button"]), "", func() -> void:
				GameState.say_goodbye(h.hero_id)
				refresh()))
	var q: Dictionary = Selves.question(str(h.selves.get("ask", "")))
	if q.is_empty():
		return
	c.add_child(UiKit.section(str(Selves.table()["question"]["head"]).format({"who": h.given_name()})))
	c.add_child(UiKit.para(str(q["ask"]), 17, UiKit.MARK))
	for i: int in (q["answers"] as Array).size():
		c.add_child(UiKit.button(str(q["answers"][i]["say"]), "", func() -> void:
			GameState.answer_question(h.hero_id, i)
			refresh()))


func _diary(c: VBoxContainer, h: HeroData) -> void:
	var book: Array = h.selves.get("diary", [])
	if book.is_empty():
		return
	var t: Dictionary = Selves.table()["diary"]
	if not _reading:
		c.add_child(UiKit.button(str(t["button"]), "", func() -> void:
			_reading = true
			GameState.read_diary(h.hero_id)
			refresh()))
		return
	c.add_child(UiKit.section(str(t["head"])))
	for i: int in range(book.size() - 1, -1, -1):
		c.add_child(UiKit.para("%s %s" % [str(t["day"]).format({"day": book[i]["day"]}), " ".join(book[i]["lines"])], 15))


## What they need and where they work.
func _orders(c: VBoxContainer, s: GameSession, h: HeroData) -> void:
	if not _news.is_empty():
		c.add_child(UiKit.section("Since you last looked"))
		c.add_child(UiKit.para(".\n".join(_news.slice(0, 5)) + ".", 15, UiKit.GOLD.lerp(UiKit.TEXT, 0.4)))
	_now(c, s, h)
	for line: String in Selves.illness_lines(s, h):
		c.add_child(_fact("cross", line, UiKit.RED))
	if s.appraisal_eye().has(h.hero_id):
		c.add_child(_fact("eye", "The one who knows your side of the glass keeps looking at them.", UiKit.VIOLET))
	for i: String in h.persistent_injuries:
		var row: Dictionary = Tables.table("injuries")[i]
		c.add_child(_fact("cross", "%s: %s%s. %d hours left" % [row["name"], row["text"], ", braced" if h.braced.has(i) else "", ceili(float(h.injury_hours[i]))], UiKit.RED))
	if not h.persistent_injuries.is_empty():
		c.add_child(UiKit.row([UiKit.grow(_act("Tonic 180", "tonic")), UiKit.grow(_act("Brace 200", "brace"))]))
	var meters: GridContainer = GridContainer.new()
	meters.columns = 2
	meters.add_theme_constant_override("h_separation", 18)
	meters.add_theme_constant_override("v_separation", 7)
	for m: Meter in [Meter.make("Loyalty", h.loyalty, 100, UiKit.GREEN), Meter.make("Stress", h.stress, 100, UiKit.RED), Meter.make("Composure", h.composure, 100, UiKit.MARK), Meter.make("Sanity", h.sanity, 100, UiKit.VIOLET),
		Meter.make("Fatigue", h.fatigue, 100, UiKit.SOFT), Meter.make("Fond of you", h.favorability, 100, UiKit.GOLD)] as Array[Meter]:
		meters.add_child(m)
	c.add_child(_stations(h))
	if h.station in ["smithy", "mess", "workshop", "altar", "tactics", "dig"]:
		c.add_child(UiKit.button("Long shifts: on" if h.overtime else "Ask for long shifts", "on" if h.overtime else "", func() -> void:
			var r: Dictionary = GameState.set_overtime(h.hero_id, not h.overtime)
			if not r["ok"]:
				EventBus.lobby_note.emit(r["reason"], "bad")
			refresh()))
		if h.overtime:
			c.add_child(UiKit.para("35% more done. They sleep less, like you less, and past 80 fatigue they get hurt.", 15, UiKit.RED.lerp(UiKit.TEXT, 0.4)))
	var why: Array[String] = s.reasons(h.hero_id)
	if Salin.on(s, "shadows") and ToldSize.why(s, h.hero_id) != "":
		why.append(ToldSize.why(s, h.hero_id))      # what is said, when it is not what was
	if not why.is_empty():
		c.add_child(UiKit.section("Carries into the Tower"))
		c.add_child(UiKit.para(".\n".join(why.slice(0, 3)) + ".", 15, UiKit.VIOLET.lerp(UiKit.TEXT, 0.35)))
	c.add_child(meters)
	c.add_child(_care(s, h))
	c.add_child(_beds(s, h))


## What they are doing, why, and the five things before it.
func _now(c: VBoxContainer, s: GameSession, h: HeroData) -> void:
	var now: Dictionary = LobbyLife.now(s, h)
	c.add_child(UiKit.col([UiKit.fit(now["do"], 20, UiKit.MARK, "title"), UiKit.para(now["why"], 15, UiKit.TEXT)] if now["why"] != "" else [UiKit.fit(now["do"], 20, UiKit.MARK, "title")], 0))
	if now["refuses"] != "":
		c.add_child(_fact("alert", now["refuses"], UiKit.RED))
	if (now["before"] as Array).is_empty():
		return
	c.add_child(UiKit.section("Before that"))
	var rows: VBoxContainer = UiKit.col([], 1)
	for row: Dictionary in now["before"]:
		var when: Label = UiKit.label(LobbyLife.span(row), 13, UiKit.FAINT, "mono")
		when.custom_minimum_size.x = 104
		when.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		rows.add_child(UiKit.row([when, UiKit.grow(UiKit.para(("%s. %s" % [LobbyLife.name_of(row["do"]), LobbyLife.reason(row)]).strip_edges(), 13, UiKit.SOFT))], 6))
	c.add_child(rows)


## What they can do, and what they do it with.
func _kit(c: VBoxContainer, h: HeroData) -> void:
	c.add_child(_stats(h))
	c.add_child(_weapon(h))
	if not h.armour.is_empty():
		c.add_child(UiKit.row([GearPlate.make(h.armour, "armour", 36), UiKit.grow(UiKit.col([UiKit.fit(h.armour["name"], 17, UiKit.TEXT, "strong"), UiKit.fit("Was %s's" % h.armour["owner"] if h.armour.has("owner") else str(h.armour["mark"]), 15, UiKit.FAINT)], -2)), UiKit.label("%d%%" % roundi(float(h.armour["quality"]) * 100.0), 17, UiKit.GOLD, "mono")], 10))
	var bonus: Dictionary = h.class_bonus()
	if not bonus.is_empty():
		c.add_child(_fact("star", "%s. %s%s" % [bonus["class"], bonus["text"], " " + bonus["why"] + "." if bonus["dormant"] else ""], UiKit.FAINT if bonus["dormant"] else UiKit.GOLD))
	var act: Dictionary = CombatSimulator.act_of(h)
	if not act.is_empty():
		c.add_child(_fact("flare", "%s. %s A flare makes them do it at once." % [act["name"], act["text"]], UiKit.TEXT))
	if HighStars.has_will(h):
		c.add_child(_fact("person", "\"%s\" It is the one thing they ask." % HighStars.table()["terms"][HighStars.term(h)]["line"], UiKit.GOLD))
		if HighStars.sign_id(h) != "":
			var own: Dictionary = HighStars.table()["signs"][HighStars.sign_id(h)]
			c.add_child(_fact("star", "%s. %s" % [own["name"], own["text"]], UiKit.GOLD))
	c.add_child(_road(h))
	_learning(c, GameState.session, h)
	c.add_child(UiKit.section("Skills"))
	c.add_child(_skills(h))
	if not h.forming.is_empty():
		c.add_child(_fact("eye", Schools.learning(h), UiKit.TEXT))
	for id: String in h.fused_skills:
		if Forms.is_one(id):
			c.add_child(_fact("star", "%s. %s %s" % [Forms.called(id), Forms.text(id), Schools.whence(GameState.session, h, id)], UiKit.GOLD))
			continue
		c.add_child(_fact("star", "%s. %s" % [SkillFusionGraph.skill_name(id), SkillFusionGraph.fusion_row(id)["text"]] + (" " + str(Masters.table()["page"]["handed"]).format({"m": h.handed[id]["from"]}) if h.handed.has(id) else ""), UiKit.GOLD))
	c.add_child(UiKit.section("Engraving"))
	c.add_child(engraving(h))


## Who they are, whom they love and hate, and the three doors nobody comes back through the same.
func _story(c: VBoxContainer, s: GameSession, h: HeroData) -> void:
	var world: DimensionData = s.world_of(h)
	c.add_child(UiKit.para(h.bio, 15, UiKit.TEXT))
	if StarFigure.here() and StarLook.fits(h.visual):
		c.add_child(UiKit.button("Wardrobe", "", func() -> void: action_requested.emit("wardrobe", hero_id), "person"))
	if FaceDesigner.here():
		c.add_child(UiKit.button("Tool: change their face", "", func() -> void: action_requested.emit("face", hero_id), "person"))
	_asks(c, h)
	_diary(c, h)
	c.add_child(UiKit.section("Who they are"))
	c.add_child(UiKit.para("\n".join(Nature.lines(s, h)), 15))
	var ways: Array[String] = Mannerisms.lines(s, h)
	if Keepsake.wears_line(h) != "":
		ways.append(Keepsake.wears_line(h))
	if Mourning.page(s, h) != "":
		ways.append(Mourning.page(s, h))
	for line: String in [Changed.page(h), Toll.page(h), Blame.held_by(s, h)]:
		if line != "":
			ways.append(line)
	ways.append(str(Quirks.knack(s, h)["page"]))
	ways.append(str(Quirks.fear(s, h)["page"]))
	ways.append(Quirks.birthday_line(s, h))
	for line: String in [Called.page(h), Ties.order_line(h)] + Ties.beside_lines(s, h):
		if line != "":
			ways.append(line)
	if Ties.refusal(s, h) != "":
		ways.append("Would say no to the chamber now: \"%s\"" % Ties.refusal(s, h))
	var seat_for: String = Supper.keeps(s, h)
	if seat_for != "":
		ways.append(str(Supper.rules()["keeps_page"]).format({"who": s.hero(seat_for).given_name()}))
	ways.append_array(Selves.lines(s, h))
	c.add_child(UiKit.section("At home"))
	c.add_child(UiKit.para("\n".join(ways), 15))
	var heard: Array[String] = []
	for story: Dictionary in s.stories.slice(-3):
		if (story["versions"] as Dictionary).has(h.hero_id):
			heard.append(Witness.text(story, story["versions"][h.hero_id]))
	if not heard.is_empty():
		c.add_child(UiKit.section("What they say happened"))
		c.add_child(UiKit.para("\n\n".join(heard), 15))
	c.add_child(_fact("world", "%s from %s%s. %s." % [h.profession, world.where(), " (gone)" if s.collapsed.has(world.dimension_id) else "",
		OneWorld.side(s.world, h.faction_polarity) if s.one_world else "%s. %s" % [world.catastrophe_type, h.faction_polarity]], UiKit.MARK))
	if h.is_anomaly:
		c.add_child(_fact("eye", h.secret, UiKit.VIOLET))
	c.add_child(_fact("gift", "Likes: %s" % h.taste if h.taste_known else "Has not said what they like", UiKit.GOLD if h.taste_known else UiKit.FAINT))
	if not h.trait_known:
		c.add_child(_fact("person", "Nobody knows yet what they are like. Drill, a bout or a hard fight shows it.", UiKit.FAINT))
	for t: String in h.personality_traits if h.trait_known else [] as Array[String]:
		c.add_child(_fact("person", ("%s. %s %s" % [t, Traits.text(t), Traits.history(h, t)]).strip_edges(), UiKit.SOFT))
	var others: int = 0
	for o: HeroData in s.heroes:
		var with: Dictionary = Traits.pair(h, o) if o != h and others < 3 else {}
		if not with.is_empty():
			others += 1
			c.add_child(_fact("duel" if with["kind"] == "clash" else "person", with["line"] + ".", UiKit.EMBER if with["kind"] == "clash" else UiKit.GREEN))
	if Revolt.with_them(s, h):
		c.add_child(_fact("person", "Sits with %s in the evenings" % s.citadel.revolt["name"] if s.citadel.revolt["leader"] != h.hero_id else "The others listen to them now", UiKit.EMBER))
	if Truth.knows(h):
		c.add_child(_fact("eye", "Has remembered all of it, and worked out the rest", UiKit.VIOLET))
	var office: String = Officers.office_of(s, h.hero_id)
	if office != "":
		c.add_child(_fact(str(Officers.row(office)["icon"]), "%s. %s" % [Officers.row(office)["name"], Officers.way_text(office, h)], UiKit.GOLD))
	if Enough.taught(s, h) > 0.0:
		c.add_child(_fact("person", str(Enough.table()["text"]["taught"]).format({"percent": roundi(Enough.taught(s, h) * 100.0), "count": s.heroes.filter(func(o: HeroData) -> bool: return Enough.stopped(o)).size()}), UiKit.MARK))
	if h.expeditions > 0:
		var job: String = "Has been up %s." % ("once" if h.expeditions == 1 else "%d times" % h.expeditions)
		if Enough.last_time(h):
			job += " The next one is the last."
		elif Enough.stopped(h):
			job += " Stopped on Day %d." % int(h.feats["stopped"])
		elif Enough.worn(h):
			job += " It shows in their hands."
		c.add_child(_fact("door", job, UiKit.SOFT))
	if LastWish.line(s, h.hero_id) != "":
		c.add_child(_fact("person", LastWish.line(s, h.hero_id), UiKit.GOLD))
	if Vows.line(s, h.hero_id) != "":
		c.add_child(_fact("star", Vows.line(s, h.hero_id), UiKit.GOLD))
	_seen(c, s, h)
	_before(c, s, h)
	for tie: Dictionary in s.bonds.ties:
		if tie["a"] != h.hero_id and tie["b"] != h.hero_id:
			continue
		var other: HeroData = s.hero(tie["b"] if tie["a"] == h.hero_id else tie["a"])
		if other == null:
			continue
		var feud: bool = tie["type"] == "sworn_enemies" and not tie["settled"]
		var knew: String = " " + str(tie["text"]) if tie.has("before") else ""       # from before the light: it is part of who they are
		c.add_child(_fact("chain" if tie["type"] == "bonded" else "duel", "%s: %s.%s" % [tie["title"], other.given_name(), knew], UiKit.RED if feud else UiKit.GOLD))
		for p: Dictionary in Pairs.of(s, h.hero_id):
			if p["with"] == other.hero_id:
				c.add_child(_fact("star", "%s, their own move, since Floor %d. %s Once a fight, on something big." % [p["name"], p["floor"], Pairs.words(p["does"])], UiKit.GOLD))
		if feud:
			c.add_child(UiKit.button("Let them fight it out", "", func() -> void:
				var r: Dictionary = GameState.duel(h.hero_id, other.hero_id)
				if not r["ok"]:
					EventBus.lobby_note.emit(r["reason"], "bad"), "duel"))
	_fights(c, h)
	_arc(c, h)
	_expects(c, h)
	var kept: Array[String] = s.memory_lines(h.hero_id)
	if not kept.is_empty():
		c.add_child(UiKit.section("Remembers"))
		c.add_child(UiKit.para("\n".join(kept), 15))
	var rooms: HBoxContainer = UiKit.row([])
	for room: Array in [["promotion", "Promotion", "promote", "door"], ["synthesis", "Synthesis", "synthesis", "chain"]]:
		if Onboarding.revealed(s, room[0]):
			rooms.add_child(UiKit.grow(UiKit.button(room[1], "", func() -> void: action_requested.emit(room[2], hero_id), room[3])))
	rooms.visible = rooms.get_child_count() > 0
	c.add_child(rooms)
	if Enough.stopped(h) and not Enough.last_time(h):
		var why_not: String = Enough.back_problem(h)
		var ask: Button = UiKit.button("Ask them to go up once more", "", func() -> void: GameState.ask_back(h.hero_id), "door")
		ask.disabled = why_not != ""
		c.add_child(ask)
		c.add_child(UiKit.para(why_not + "." if why_not != "" else "They would go. They would not forget that you asked.", 15, UiKit.FAINT))
	if Onboarding.revealed(s, "synthesis") or h.guarded:
		c.add_child(UiKit.button("Protected from synthesis" if h.guarded else "Protect from synthesis", "on" if h.guarded else "", func() -> void:
			GameState.set_guarded(hero_id, not h.guarded)
			refresh(), "chain"))
	var deal: Control = _contract(s, h)
	if deal != null:
		c.add_child(deal)
	c.add_child(UiKit.button("Send away for good" if not _sure else "Press again. They cannot come back", "danger", func() -> void:
		if _sure:
			action_requested.emit("dismiss", hero_id)
			return
		_sure = true
		refresh()))


## How a life up there has changed the way they fight, each with its reason, and the last thing they thought better of.
func _fights(c: VBoxContainer, h: HeroData) -> void:
	var by_now: Array[Dictionary] = Habits.lines(h)
	var gave_up: Dictionary = {}
	for row: Dictionary in h.habits.get("log", []):
		if row["state"] == "dropped":
			gave_up = row
	if by_now.is_empty() and gave_up.is_empty():
		return
	c.add_child(UiKit.section("How they fight by now"))
	for l: Dictionary in by_now:
		var more: String = " Not with what they carry now." if not l["fits"] else " Still finding out whether it helps." if l["state"] == "trying" else ""
		c.add_child(_fact("eye" if l["state"] == "trying" else "duel", "%s. %s%s" % [l["text"], l["why"], more], UiKit.MARK if l["state"] == "trying" else UiKit.SOFT if l["fits"] else UiKit.FAINT))
	if not gave_up.is_empty():
		c.add_child(_fact("again", Habits.told(h, gave_up), UiKit.FAINT))


## The one thing about them that is not over yet, and whether theirs is the one to watch.
func _arc(c: VBoxContainer, h: HeroData) -> void:
	var s: GameSession = GameState.session
	var x: Dictionary = Arcs.of(s, h.hero_id)
	if not x.is_empty():
		c.add_child(UiKit.section(Arcs.title(s, x)))
		c.add_child(UiKit.para(Arcs.page(s, h.hero_id), 15, UiKit.TEXT))
	var mine: bool = Arcs.followed(s) == h.hero_id
	c.add_child(UiKit.button("Keeping an eye on them" if mine else "Keep an eye on them", "", GameState.follow.bind(h.hero_id)))


## What they think the Master will do, and where they have it from.
func _expects(c: VBoxContainer, h: HeroData) -> void:
	var all: Array[Dictionary] = Reading.about(h)
	if Accounts.carries(GameState.session, h.hero_id) != "":
		c.add_child(_fact("eye", Accounts.carries(GameState.session, h.hero_id), UiKit.VIOLET))
	if Reading.hides(h):
		c.add_child(_fact("eye", Reading.words("hiding"), UiKit.EMBER))
	if all.is_empty():
		return
	c.add_child(UiKit.section(Reading.words("section")))
	for l: Dictionary in all:
		c.add_child(_fact("eye", "%s. %s" % [l["text"], l["why"]], UiKit.EMBER if l["how"] == "bad" else UiKit.GREEN))


## What watching them has shown so far, and what would show more.
func _seen(c: VBoxContainer, s: GameSession, h: HeroData) -> void:
	var a: Dictionary = s.appraise(h.hero_id)
	c.add_child(UiKit.section("What you have seen", "%d of 5" % int(a["found"])))
	if not (a["ceiling"] as Array).is_empty():
		c.add_child(_fact("up", "Could reach " + str(a["ceiling_text"]), UiKit.MARK))
	if a["danger"] != "":
		c.add_child(_fact("cross", a["danger"], UiKit.SOFT))
	if a["best_trade"] != "":
		var hand: int = int(a["trades"][a["best_trade"]])
		c.add_child(_fact("wrench", "%s hands for %s" % ["Rare" if hand >= 70 else "Good" if hand >= 45 else "Ordinary" if hand >= 20 else "Clumsy", Appraisal.TRADES[a["best_trade"]]], UiKit.GOLD if hand >= 70 else UiKit.SOFT))
	if a["engraving"] == "asleep":
		c.add_child(_fact("star", "Something is asleep under the skin", UiKit.GOLD))
	if a["hint"] != "":
		c.add_child(UiKit.para(str(a["hint"]) + ".", 15, UiKit.FAINT))


## The life they were pulled out of, as much of it as they have back.
func _before(c: VBoxContainer, s: GameSession, h: HeroData) -> void:
	var kept: Array[String] = s.recollections(h.hero_id)
	c.add_child(UiKit.section("Before the light", "Memory %d%% open" % roundi(h.origin_memory * 100.0)))
	for line: String in kept:
		c.add_child(UiKit.para(line, 15, UiKit.VIOLET.lerp(UiKit.TEXT, 0.45)))
	if kept.is_empty():
		c.add_child(UiKit.para("They know they had a life. A promotion would open the first door to it.", 15, UiKit.FAINT))
	if WhyUs.page(s, h) != "":
		c.add_child(_fact("world", WhyUs.page(s, h), UiKit.SOFT))
	c.add_child(_fact("bed", "By the bed: %s." % WhyUs.in_hand(h), UiKit.SOFT))
	if WhyUs.left(s, h) != "":
		c.add_child(UiKit.para(WhyUs.left(s, h), 15, UiKit.MARK))
	if h.feats.has("secret_told"):
		c.add_child(_fact("eye", ("%s %s" % [h.secret, Recollection.secret_effect(h)]).strip_edges(), UiKit.GOLD))
	elif h.artisan_lineage_hook != "" and h.trait_known:
		c.add_child(_fact("eye", "There is something they are not telling you. They would have to trust you more.", UiKit.FAINT))


## A place in somebody else's lobby. It pays well, which is the trouble with it.
func _contract(s: GameSession, h: HeroData) -> Control:
	var deal: Dictionary = s.dispatch_offer()
	if deal["rival"] == "" or not (deal["ready"] as Array).has(h.hero_id):
		return null
	var c: VBoxContainer = UiKit.col([UiKit.section("Contract", str(deal["rival"])), UiKit.para(deal["line"], 15)], 8)
	if not deal["open"]:
		c.add_child(UiKit.para(str(deal["reason"]) + ".", 15, UiKit.FAINT))
		return c
	c.add_child(UiKit.button("Send for %d Gems" % int(deal["gems"]) if not _signed else "Press again. They will not be yours any more", "danger" if _signed else "gold", func() -> void:
		if _signed:
			var r: Dictionary = GameState.dispatch_trainee(h.hero_id)
			if not r["ok"]:
				EventBus.lobby_note.emit(r["reason"], "bad")
			_signed = false
		else:
			_signed = true
		refresh(), "world"))
	return c


static func _mood_color(h: HeroData) -> Color:
	return UiKit.RED if h.stress >= 65.0 or h.loyalty < 25.0 else UiKit.GREEN if h.loyalty >= 75.0 else UiKit.SOFT


func _stats(h: HeroData) -> HBoxContainer:
	var out: HBoxContainer = UiKit.row([], 6)
	for p: Array in [["Strength", h.strength], ["Dexterity", h.dexterity], ["Intellect", h.intelligence], ["Stamina", h.stamina]]:
		out.add_child(UiKit.grow(UiKit.figure(p[0], str(roundi(p[1])), 30)))
	return out


func _weapon(h: HeroData) -> Control:
	var maker: String = str(h.weapon["mark"]) if h.weapon.has("mark") else "Made by %s" % h.weapon["maker"] if h.weapon["maker"] != "" else str(h.weapon["history"]) if h.weapon["history"] != "" else "Brought from home"
	if h.inherited():
		maker = "Was %s's. They drill a quarter harder with it" % str(h.weapon.get("owner", "somebody else"))
	if HighStars.weapon_line(h) != "":
		maker = HighStars.weapon_line(h)
	var d: float = h.equipped_weapon_durability
	var info: VBoxContainer = UiKit.col([UiKit.fit(h.weapon["name"], 17, UiKit.TEXT, "strong"), UiKit.fit(maker, 15, UiKit.FAINT)], -2)
	return UiKit.col([UiKit.section("Weapon", "%d%%" % roundi(float(h.weapon["quality"]) * 100.0)),
		UiKit.row([GearPlate.make(h.weapon, str(h.weapon["kind"]), 36, d <= 0.0), UiKit.grow(info), UiKit.button("Repair", "", func() -> void: action_requested.emit("repair", hero_id), "wrench")], 10),
		Meter.make("Durability", d, 100, UiKit.RED if d < 25.0 else UiKit.MARK)], 6)


## The two ways to use what they carry. One tap points them down it, until its first technique has woken.
func _road(h: HeroData) -> Control:
	var out: VBoxContainer = UiKit.col([UiKit.section("Their road")], 6)
	var on: Dictionary = Roads.taken(h)
	var told: bool = h.skill_level(h.main_skill()) >= int(Roads.table()["choose_at"])
	if not told and on.is_empty():
		out.add_child(UiKit.para("Two ways to use this. After a little more drill they will lean one way, and you can point.", 15, UiKit.FAINT))
	for r: Dictionary in Roads.both(h.weapon["kind"]):
		var here: bool = on.get("id", "") == r["id"]
		if Roads.settled(h) and not here:
			continue
		var next: Array[String] = []
		for t: String in [r["first"], r["second"]]:
			if not h.fused_skills.has(t):
				next.append(t)
		var said: String = "%s %s" % [r["text"], r["gives"]]
		if here and not next.is_empty():
			said += " Next: %s." % SkillFusionGraph.skill_name(next[0])
			if h.unshown.has(next[0]):
				said += " " + str(Masters.table()["page"]["gone"])
		elif not here and told and on.is_empty() and Roads.leaning(h) == r["id"]:
			said += " They lean this way."
		var words: VBoxContainer = UiKit.col([UiKit.label(r["name"], 17, UiKit.GOLD if here else UiKit.TEXT, "strong"), UiKit.para(said, 15, UiKit.SOFT)], -2)
		if here or Roads.problem(h, r["id"]) != "":
			out.add_child(words)
		else:
			out.add_child(UiKit.row([UiKit.grow(words), UiKit.button("This one", "", func() -> void:
				var done: Dictionary = GameState.choose_road(h.hero_id, r["id"])
				if not done["ok"]:
					EventBus.lobby_note.emit(done["reason"], "bad")
				refresh())], 10))
	return out


## Whom they learn from or teach, and one tap to ask for a teacher when somebody here could show them something.
func _learning(c: VBoxContainer, s: GameSession, h: HeroData) -> void:
	var lines: Array[String] = Masters.lines(s, h)
	var o: Dictionary = Masters.offer(s, h)
	var said_no: String = Masters.refused(s, h) if h.lessons.is_empty() else ""
	if lines.is_empty() and o.is_empty() and said_no == "":
		return
	c.add_child(UiKit.section("Lessons"))
	for line: String in lines:
		c.add_child(_fact("person", line, UiKit.SOFT))
	if said_no != "":
		c.add_child(_fact("cross", said_no, UiKit.FAINT))
	if not o.is_empty():
		c.add_child(UiKit.button("Ask %s to teach them %s" % [o["name"], o["words"]], "", func() -> void:
			var done: Dictionary = GameState.ask_to_teach(h.hero_id)
			if not done["ok"]:
				EventBus.lobby_note.emit(done["reason"], "bad")
			refresh()))


func _skills(h: HeroData) -> Control:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for id: String in h.skill_proficiencies:
		var pts: int = h.skill_proficiencies[id]
		grid.add_child(UiKit.grow(UiKit.row([SkillRing.make(SkillFusionGraph.level_for(pts), SkillFusionGraph.progress(pts)), _wrapped(SkillFusionGraph.skill_name(id), UiKit.SOFT)], 5)))
	return grid


func _wrapped(text: String, color: Color) -> Label:
	var l: Label = UiKit.label(text, 15, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _fact(icon_id: String, text: String, color: Color) -> HBoxContainer:
	var i: TextureRect = UiKit.glyph(icon_id, 18, color)
	i.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return UiKit.row([i, UiKit.para(text, 15, color.lerp(UiKit.TEXT, 0.35))], 8)


## What is cut into them: its grade, what it gives and what it takes. The altar's page shows the same lines.
static func engraving(h: HeroData) -> Control:
	var e: EngravingData = EngravingData.find(h.dormant_engraving) if h.engraving_awake else null
	if e == null:
		return UiKit.para("None seen.", 15, UiKit.FAINT)
	var out: VBoxContainer = engraving_lines(e, "", EngravingData.paid(h))
	if h.feats.has("altar_cut_day"):
		out.add_child(UiKit.para("Went down for it at the altar on day %d." % int(h.feats["altar_cut_day"]), 15, UiKit.FAINT))
	return out


static func engraving_lines(e: EngravingData, right: String = "", paid: bool = false) -> VBoxContainer:
	var head: HBoxContainer = UiKit.row([UiKit.glyph("star", 18, UiKit.GOLD), UiKit.label(e.display_name, 17, UiKit.GOLD, "strong"), UiKit.label("Grade " + e.grade, 15, UiKit.SOFT)], 8)
	if right != "":
		head.add_child(UiKit.spacer())
		head.add_child(UiKit.label(right, 15, UiKit.SOFT, "mono"))
	var takes: String = "" if paid else e.price
	return UiKit.col([head, UiKit.para("Gives: " + e.text, 15, UiKit.TEXT),
		UiKit.para("Takes: " + takes if takes != "" else "Takes nothing any more." if e.price != "" else "Takes: nothing.", 15, UiKit.RED.lerp(UiKit.TEXT, 0.4) if takes != "" else UiKit.FAINT)], 2)


static func potential(h: HeroData) -> String:
	var room: int = h.growth_ceiling - h.star_rank
	if room <= 0:
		return "Has already become everything they are going to be."
	if room <= 1:
		return "There is one more step in them, maybe."
	return "There is a great deal left in them." + (" Something is asleep under the skin." if h.dormant_engraving != "" and not h.engraving_awake else "")


func _stations(h: HeroData) -> Control:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 5 if size.x * WIDTH > 330.0 else 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	var list: Array[Array] = [["barracks", "Rest", "bed"], ["yard", "Train", "yard"], ["mess", "Cook", "pot"], ["smithy", "Smithy", "anvil"], ["infirmary", "Cots", "cross"]]
	for more: Array in [["workshop", "Workshop", "flask"], ["altar", "Altar", "stone"], ["arena", "Arena", "duel"], ["tactics", "Tactics", "plan"]]:
		if GameState.session.citadel.built(more[0]):
			list.append(more)
	if GameState.session.ruin_sites().any(func(r: Dictionary) -> bool: return r["state"] == "digging"):
		list.append(["dig", "Dig", "shovel"])
	for p: Array in list:
		grid.add_child(UiKit.grow(UiKit.tile(p[2], p[1], "on" if h.station == p[0] else "", func() -> void: action_requested.emit("station:" + str(p[0]), h.hero_id))))
	return UiKit.col([UiKit.section("Works at"), grid], 8)


## Gifts and whatever is on the shelf that would help this person now.
func _care(s: GameSession, h: HeroData) -> Control:
	var line: HBoxContainer = UiKit.row([], 6)
	if Onboarding.revealed(s, "gift"):
		line.add_child(UiKit.grow(UiKit.button("Gift", "gold", func() -> void: action_requested.emit("gift", hero_id), "gift")))
	for p: Array in [["calming_potion", "potion_blue", h.stress >= 5.0], ["healing_potion", "potion_red", not h.persistent_injuries.is_empty()]]:
		var n: int = int(s.citadel.stock.get(p[0], 0))
		if n < 1:
			continue
		var b: Button = UiKit.button("", "", func() -> void: action_requested.emit("item:" + str(p[0]), hero_id))
		var words: VBoxContainer = UiKit.col([UiKit.label("Calming" if p[0] == "calming_potion" else "Healing", 15, UiKit.TEXT, "strong"), UiKit.label("%d left" % n, 13, UiKit.FAINT)], -4)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		var face: HBoxContainer = UiKit.row([UiKit.icon(p[1], 20), words], 4)
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		face.offset_left = 5
		b.add_child(face)
		b.custom_minimum_size = b.get_combined_minimum_size().max(face.get_combined_minimum_size() + Vector2(8, 4))
		b.disabled = not p[2]
		face.modulate.a = 1.0 if p[2] else 0.4
		line.add_child(b)
	line.visible = line.get_child_count() > 0
	return line


func _beds(s: GameSession, h: HeroData) -> Control:
	var line: HBoxContainer = UiKit.row([], 6)
	for t: int in [1, 2, 3]:
		if t == 3 and not s.citadel.built("quarters"):
			continue
		var b: Button = _act(str(CitadelState.terrace_row(t)["name"]).get_slice(" ", 0 if t < 3 else 1), "terrace:%d" % t, "on" if h.terrace == t else "")
		b.disabled = h.terrace != t and t > 1 and s.terrace_free(t) < 1
		line.add_child(UiKit.grow(b))
	return UiKit.col([UiKit.section("Sleeps on"), line], 8)


func _act(text: String, action: String, kind: String = "") -> Button:
	return UiKit.button(text, kind, func() -> void: action_requested.emit(action, hero_id))
