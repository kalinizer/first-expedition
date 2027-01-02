class_name SynthesisOverlay extends Sheet
## Who there is on the left, what it gives and costs on the right, and between them the pad itself with everybody on it.

var host_id: String = ""
var gone_ids: Array[String] = []         # who is used up, in the order they were chosen
var fodder_id: String:                    # the first of them
	get:
		return gone_ids[0] if not gone_ids.is_empty() else ""
	set(id):
		gone_ids.assign([id] if id != "" else [])
var _full: bool = false                  # somebody was touched who had no place left
var _cols: HBoxContainer
var _list: ScrollContainer
var _down: int = 0                      # how far the list was scrolled


func _ready() -> void:
	setup("Who is given up?", 1.0, 1.0, true, "chain")
	backdrop.color = Color(UiKit.SLATE, 0.0)        # it still takes the touches, but the place stays in view
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	body.get_child(0).visible = false              # each side has its own head line
	_cols = UiKit.row([], 0)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_cols)
	_refresh()


func _refresh() -> void:
	if _list != null and is_instance_valid(_list):
		_down = _list.scroll_vertical
	UiKit.clear(_cols)
	var s: GameSession = GameState.session
	var host: HeroData = s.hero(host_id)
	gone_ids.assign(gone_ids.filter(func(id: String) -> bool: return s.hero(id) != null))
	var gone: Array[HeroData] = []
	for id: String in gone_ids:
		gone.append(s.hero(id))
	var people: Control = _people(s)
	people.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cols.add_child(_wall(UiKit.col([_head([UiKit.glyph("chain", 22, UiKit.MARK), UiKit.label("Synthesis", 24, UiKit.TEXT, "title")]), people], 6), 212.0))
	var circle: SynthesisCircle = SynthesisCircle.new()
	circle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	circle.custom_minimum_size = Vector2(200, 170)
	circle.lay(host, gone)
	circle.lifted.connect(_pick)
	var middle: VBoxContainer = UiKit.col([circle], 8)
	if host != null and not gone.is_empty():
		var why: String = s.synthesize_problem(host, gone)
		if why != "":
			middle.add_child(UiKit.card(UiKit.para(why, 15, UiKit.RED), Color(UiKit.SLATE, 0.95), UiKit.RED, 10.0))
		else:
			var go: HoldButton = HoldButton.make("Hold to use up %s" % (gone[0].given_name() if gone.size() == 1 else "%d people" % gone.size()), _commit)
			go.filled.connect(circle.burn)
			middle.add_child(go)
			if _full:
				middle.add_child(UiKit.card(UiKit.para("The Pad takes %d at a time. Touch somebody to take them off." % SynthesisEngine.AT_ONCE, 15, UiKit.GOLD), Color(UiKit.SLATE, 0.95), UiKit.GOLD, 10.0))
			if Revolt.gave_word(s, "revolt_pad"):
				middle.add_child(UiKit.para(Revolt.line(s), 15, UiKit.RED))
			if FairyWish.gave_word(s, "pad"):
				middle.add_child(UiKit.para(FairyWish.line(s), 15, UiKit.RED))
	_cols.add_child(UiKit.grow(UiKit.pad(middle, 10, 10, 10, 12)))
	var right: Control = _forecast(s, host, gone)
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cols.add_child(_wall(UiKit.col([_head([UiKit.label("What happens", 17, UiKit.TEXT, "title"), UiKit.spacer(), UiKit.sign_button("close", "Close", close)]), right], 6), 222.0))


static func _head(what: Array) -> Control:
	var line: HBoxContainer = UiKit.row([], 10)
	for c: Control in what:
		line.add_child(c)
	line.custom_minimum_size.y = UiKit.TOUCH
	return UiKit.col([line, UiKit.hairline()], 2)


static func _wall(c: Control, wide: float) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = UiKit.box(Color(UiKit.SLATE, 0.97), UiKit.LINE, 0, 12.0, 0)
	s.content_margin_top = 4
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size.x = wide
	p.add_child(c)
	return p


## The first one touched stays, everybody after that is used up. Touching somebody again takes them off.
func _pick(id: String) -> void:
	_full = false
	if id == host_id:
		host_id = ""
	elif gone_ids.has(id):
		gone_ids.erase(id)
	elif host_id == "":
		host_id = id
	elif gone_ids.size() < SynthesisEngine.AT_ONCE:
		gone_ids.append(id)
	else:
		_full = true
	_refresh()


func _people(s: GameSession) -> Control:
	var rows: VBoxContainer = UiKit.col([], 0)
	for h: HeroData in s.heroes:
		var about: String = "Stays" if h.hero_id == host_id else "Is gone" if gone_ids.has(h.hero_id) else "Protected" if h.guarded else "Level %d" % h.level
		rows.add_child(PersonRow.make(h, h.hero_id == host_id or gone_ids.has(h.hero_id), _pick.bind(h.hero_id), about,
			{"Stays": UiKit.GREEN, "Is gone": UiKit.RED, "Protected": UiKit.GOLD}.get(about, UiKit.SOFT), true))
	_list = UiKit.scroll(UiKit.pad(rows, 0, 0, 8, 0))
	(func(at: ScrollContainer) -> void:
		await get_tree().process_frame
		if is_instance_valid(at):
			at.scroll_vertical = _down).call_deferred(_list)
	return UiKit.col([UiKit.section("Who stays" if host_id == "" else "Who is used up" if gone_ids.is_empty() else "Used up: %d of %d" % [gone_ids.size(), SynthesisEngine.AT_ONCE]), _list], 4)


func _forecast(s: GameSession, host: HeroData, gone: Array[HeroData]) -> Control:
	if host == null or gone.is_empty():
		return UiKit.col([UiKit.para("Choose who stays, then who does not: one person, or up to %d at once. They are not wounded, or sent home. They stop existing." % SynthesisEngine.AT_ONCE, 15)], 8)
	var f: Dictionary = s.synthesize_forecast(host, gone)
	var names: String = _names(gone) if gone.size() <= 3 else "All %d" % gone.size()       # what it costs has to fit below
	var c: VBoxContainer = UiKit.col([UiKit.para("%s will be gone for good. No body, no way back." % names, 17, UiKit.TEXT)], 7)
	if WhyUs.of_the_light(GameState.session, "pad") != "":
		c.add_child(UiKit.para(WhyUs.of_the_light(GameState.session, "pad"), 15, UiKit.MARK))
	var friends: PackedStringArray = []
	var close: Array[HeroData] = []
	var same_place: Array[HeroData] = []
	for h: HeroData in gone:
		for id: String in s.bonds.bonded_partners(h.hero_id):
			if id == host.hero_id:
				close.append(h)
			elif s.hero(id) != null and not gone_ids.has(id) and not friends.has(s.hero(id).given_name()):
				friends.append(s.hero(id).given_name())
		if h.home_dimension_id == host.home_dimension_id and not close.has(h):
			same_place.append(h)
	if not friends.is_empty():
		c.add_child(UiKit.para("Close to them: %s." % ", ".join(friends), 15, UiKit.RED))
	if not close.is_empty():
		c.add_child(UiKit.para("They are close. Everyone knows it." if gone.size() == 1 else "%s: close to %s. Everyone knows it." % [_names(close), host.given_name()], 15, UiKit.RED))
	if not same_place.is_empty():
		c.add_child(UiKit.para("They come from the same place. It takes better." if gone.size() == 1 else "%s: from the same place as %s. It takes better." % [_names(same_place), host.given_name()], 15, UiKit.GOLD))
	c.add_child(UiKit.section("%s gains" % host.given_name()))
	for row: Array in [["Strength", "strength"], ["Dexterity", "dexterity"], ["Intellect", "intelligence"], ["Stamina", "stamina"]]:
		var g: Array = f["stats"][row[1]]
		c.add_child(_line(row[0], "+%.1f to %.1f" % [g[0], g[1]], UiKit.GREEN))
	c.add_child(_line("Experience", "+%d" % int(f["xp"]), UiKit.GREEN))
	c.add_child(UiKit.section("It costs"))
	c.add_child(_line("Sanity", "%d to %d" % [roundi(host.sanity), maxi(0, roundi(host.sanity - float(f["sanity"])))], UiKit.VIOLET))
	c.add_child(_line("Panic in the base", "+%d" % roundi(f["panic"]), UiKit.RED))
	return UiKit.scroll(UiKit.pad(c, 0, 0, 8, 0))


static func _names(who: Array[HeroData]) -> String:
	var all: PackedStringArray = who.map(func(h: HeroData) -> String: return h.given_name())
	return all[0] if all.size() == 1 else "%s and %s" % [", ".join(all.slice(0, -1)), all[-1]]


static func _line(what: String, much: String, tint: Color) -> Control:
	return UiKit.row([UiKit.label(what, 15, UiKit.SOFT), UiKit.spacer(), UiKit.label(much, 15, tint, "mono")], 6)


func _commit() -> void:
	var lost: Array[HeroData] = []
	for id: String in gone_ids:
		lost.append(GameState.session.hero(id))
	var kept: String = GameState.session.hero(host_id).given_name()
	var r: Dictionary = GameState.synthesize(host_id, gone_ids)
	UiKit.clear(_cols)
	_cols.add_theme_constant_override("separation", 20)
	_cols.add_child(Control.new())
	backdrop.color = Color(UiKit.SLATE, 0.96)
	if not r["ok"]:
		_cols.add_child(UiKit.para(r["reason"], 15, UiKit.RED))
		return
	Sound.play("synth")
	var one: bool = lost.size() == 1
	var c: VBoxContainer = UiKit.col([UiKit.label("%s is gone." % lost[0].given_name() if one else "%d people are gone." % lost.size(), 40 if one else 34, UiKit.VIOLET, "title")], 10 if one else 6)
	for e: Dictionary in r["each"]:
		var skill: String = SkillFusionGraph.skill_name(e["fragment"]) if e["fragment"] != "" else ""
		var share: int = roundi(float(e["share"]) * 100.0)
		c.add_child(UiKit.para("%s took %d%% of what they were%s." % [kept, share, ", and some of their %s" % skill if skill != "" else ""] if one
			else "%s: %d%%%s" % [e["name"], share, ", and some %s" % skill if skill != "" else ""], 15))
	var notes: Array = (r["each"] as Array).map(func(e: Dictionary) -> String: return e["note"])
	if notes.has("Ego Fracture"):
		c.add_child(UiKit.para("Ego Fracture. There are two voices now, and only one of them is calm." if notes.count("Ego Fracture") == 1
			else "Ego Fracture. There are %d voices now, and only one of them is calm." % (notes.count("Ego Fracture") + 1), 15, UiKit.RED))
	if notes.has("Inherited Will"):
		c.add_child(UiKit.para("Inherited Will. %s stands the way they used to." % kept, 15, UiKit.GOLD))
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	for l: Node in c.get_children():
		(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(UiKit.button("Go back", "", close, "back"))
	c.get_child(-1).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var tall: float = clampf(get_viewport_rect().size.y * (0.6 if one else 0.36), 120.0, 420.0)
	var pages: GridContainer = GridContainer.new()
	pages.columns = 1 if one else 2 if lost.size() in [2, 4] else 3
	pages.add_theme_constant_override("h_separation", 8)
	pages.add_theme_constant_override("v_separation", 8)
	pages.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for h: HeroData in lost:
		var face: Portrait = Portrait.make(h.visual, h.star_rank, false, 1, true)      # already pencil: they belong to the Archive now
		face.on_paper = true
		face.worn = Portrait.worn_by(h)
		face.custom_minimum_size = Vector2(tall * 0.9, tall) if one else Vector2(tall * 0.72, tall)
		pages.add_child(UiKit.card(face, UiKit.PAPER, UiKit.PAPER, 0.0))
	_cols.add_child(pages)
	_cols.add_child(UiKit.grow(c))
	_cols.add_child(Control.new())           # as much air on the right as on the left
	UiKit.fade_in(pages, 1.2)
	UiKit.fade_in(c, 1.2, 0.8)
