class_name SynthesisOverlay extends Sheet
## Three columns: who there is, the circle with the two of them on it, and exactly what it gives and costs.

var host_id: String = ""
var fodder_id: String = ""
var _cols: HBoxContainer
var _list: ScrollContainer
var _down: int = 0                      # how far the list was scrolled


func _ready() -> void:
	setup("Synthesis Pad", 1.0, 1.0, true, "chain")
	_cols = UiKit.row([], 14)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_cols)
	_refresh()


func _refresh() -> void:
	if _list != null and is_instance_valid(_list):
		_down = _list.scroll_vertical
	UiKit.clear(_cols)
	var s: GameSession = GameState.session
	var host: HeroData = s.hero(host_id)
	var fodder: HeroData = s.hero(fodder_id)
	var people: Control = _people(s)
	people.custom_minimum_size.x = 176
	_cols.add_child(people)
	_cols.add_child(UiKit.hairline(true))
	var circle: SynthesisCircle = SynthesisCircle.new()
	circle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	circle.custom_minimum_size = Vector2(200, 170)
	circle.lay(host, fodder)
	circle.lifted.connect(func(stays: bool) -> void: _pick(host_id if stays else fodder_id))
	var middle: VBoxContainer = UiKit.col([circle], 8)
	if host != null and fodder != null:
		var why: String = s.synthesis_problem(host, fodder)
		if why != "":
			middle.add_child(UiKit.para(why, 15, UiKit.RED))
		else:
			var go: HoldButton = HoldButton.make("Hold to use up %s" % fodder.given_name(), _commit)
			go.filled.connect(circle.burn)
			middle.add_child(go)
	_cols.add_child(UiKit.grow(middle))
	_cols.add_child(UiKit.hairline(true))
	var right: Control = _forecast(s, host, fodder)
	right.custom_minimum_size.x = 196
	_cols.add_child(right)


## The first one touched stays, the second is used up. Touching either again takes them off.
func _pick(id: String) -> void:
	if id == host_id:
		host_id = ""
	elif id == fodder_id:
		fodder_id = ""
	elif host_id == "":
		host_id = id
	else:
		fodder_id = id
	_refresh()


func _people(s: GameSession) -> Control:
	var rows: VBoxContainer = UiKit.col([], 0)
	for h: HeroData in s.heroes:
		var about: String = "Stays" if h.hero_id == host_id else "Is gone" if h.hero_id == fodder_id else "Level %d" % h.level
		rows.add_child(PersonRow.make(h, h.hero_id in [host_id, fodder_id], _pick.bind(h.hero_id), about,
			{"Stays": UiKit.GREEN, "Is gone": UiKit.RED}.get(about, UiKit.SOFT), true))
	_list = UiKit.scroll(UiKit.pad(rows, 0, 0, 8, 0))
	(func(at: ScrollContainer) -> void:
		await get_tree().process_frame
		if is_instance_valid(at):
			at.scroll_vertical = _down).call_deferred(_list)
	return UiKit.col([UiKit.section("Who stays" if host_id == "" else "Who is used up"), _list], 4)


func _forecast(s: GameSession, host: HeroData, fodder: HeroData) -> Control:
	if host == null or fodder == null:
		return UiKit.col([UiKit.section("What happens"), UiKit.para("Choose who stays, then who does not. The second person is not wounded, or sent home. They stop existing.", 15)], 8)
	var f: Dictionary = s.synthesis_forecast(host, fodder)
	var c: VBoxContainer = UiKit.col([UiKit.para("%s will be gone for good. No body, no way back." % fodder.given_name(), 17, UiKit.TEXT)], 7)
	var friends: PackedStringArray = []
	for id: String in s.bonds.bonded_partners(fodder.hero_id):
		if id != host.hero_id and s.hero(id) != null:
			friends.append(s.hero(id).given_name())
	if not friends.is_empty():
		c.add_child(UiKit.para("Close to them: %s." % ", ".join(friends), 15, UiKit.RED))
	if s.bonds.bonded_partners(host.hero_id).has(fodder.hero_id):
		c.add_child(UiKit.para("They are close. Everyone knows it.", 15, UiKit.RED))
	elif f["harmonised"]:
		c.add_child(UiKit.para("They come from the same world. It takes better.", 15, UiKit.GOLD))
	c.add_child(UiKit.section("%s gains" % host.given_name()))
	for row: Array in [["Strength", "strength"], ["Dexterity", "dexterity"], ["Intellect", "intelligence"], ["Stamina", "stamina"]]:
		var g: Array = f["stats"][row[1]]
		c.add_child(_line(row[0], "+%.1f to %.1f" % [g[0], g[1]], UiKit.GREEN))
	c.add_child(_line("Experience", "+%d" % int(f["xp"]), UiKit.GREEN))
	c.add_child(UiKit.section("It costs"))
	c.add_child(_line("Sanity", "%d to %d" % [roundi(host.sanity), maxi(0, roundi(host.sanity - float(f["sanity"])))], UiKit.VIOLET))
	c.add_child(_line("Panic in the base", "+%d" % roundi(f["panic"]), UiKit.RED))
	return UiKit.scroll(UiKit.pad(c, 0, 0, 8, 0))


static func _line(what: String, much: String, tint: Color) -> Control:
	return UiKit.row([UiKit.label(what, 15, UiKit.SOFT), UiKit.spacer(), UiKit.label(much, 15, tint, "mono")], 6)


func _commit() -> void:
	var lost: HeroData = GameState.session.hero(fodder_id)
	var gone: String = lost.given_name()
	var kept: String = GameState.session.hero(host_id).given_name()
	var r: Dictionary = GameState.commit_synthesis(host_id, fodder_id)
	UiKit.clear(_cols)
	if not r["ok"]:
		_cols.add_child(UiKit.para(r["reason"], 15, UiKit.RED))
		return
	Sound.play("synth")
	var c: VBoxContainer = UiKit.col([UiKit.label("%s is gone." % gone, 40, UiKit.VIOLET, "title"),
		UiKit.para("%s took %d%% of what they were%s." % [kept, roundi(float(r["share"]) * 100.0),
			", and some of their %s" % SkillFusionGraph.skill_name(r["fragment"]) if r["fragment"] != "" else ""], 15)], 10)
	if r["note"] == "Ego Fracture":
		c.add_child(UiKit.para("Ego Fracture. There are two voices now, and only one of them is calm.", 15, UiKit.RED))
	elif r["note"] == "Inherited Will":
		c.add_child(UiKit.para("Inherited Will. %s stands the way they used to." % kept, 15, UiKit.GOLD))
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	for l: Node in c.get_children():
		(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(UiKit.button("Go back", "", close, "back"))
	c.get_child(-1).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var face: Portrait = Portrait.make(lost.visual, lost.star_rank, false, 1, true)      # already pencil: they belong to the Archive now
	face.on_paper = true
	face.worn = Portrait.worn_by(lost)
	var tall: float = clampf(get_viewport_rect().size.y * 0.6, 160.0, 420.0)
	face.custom_minimum_size = Vector2(tall * 0.9, tall)
	var page: PanelContainer = UiKit.card(face, UiKit.PAPER, UiKit.PAPER, 0.0)
	page.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cols.add_child(page)
	_cols.add_child(UiKit.grow(c))
	UiKit.fade_in(page, 1.2)
	UiKit.fade_in(c, 1.2, 0.8)
