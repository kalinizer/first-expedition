class_name SynthesisOverlay extends Sheet
## Who stays on the left, who goes on the right, and exactly what it costs in between.

var host_id: String = ""
var fodder_id: String = ""
var _cols: HBoxContainer
var _armed: bool = false


func _ready() -> void:
	setup("Synthesis Pad", 1.0, 1.0, true, "chain")
	_cols = UiKit.row([], 14)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_cols)
	_refresh()


func _refresh() -> void:
	UiKit.clear(_cols)
	var s: GameSession = GameState.session
	_cols.add_child(UiKit.grow(_side("Stays", host_id, fodder_id, func(id: String) -> void: host_id = id)))
	_cols.add_child(UiKit.grow(_forecast(s), 1.25))
	_cols.add_child(UiKit.grow(_side("Is used up", fodder_id, host_id, func(id: String) -> void: fodder_id = id)))


## A list until somebody is chosen, then only that person, as large as the screen allows.
func _side(title: String, picked: String, barred: String, on_pick: Callable) -> Control:
	var h: HeroData = GameState.session.hero(picked)
	if h == null:
		return _picker(title, picked, barred, on_pick)
	var goes: bool = picked == fodder_id
	var words: VBoxContainer = UiKit.col([UiKit.stars(h.star_rank, 16), UiKit.named(h.given_name(), 28, UiKit.TEXT, 17),
		UiKit.fit("Lv %d %s" % [h.level, h.profession], 15, UiKit.SOFT)], -2)
	var plate: HeroPlate = HeroPlate.make(h, Vector2(0, 108), words)
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return UiKit.col([UiKit.section(title, "", UiKit.RED if goes else UiKit.GREEN), plate, UiKit.button("Somebody else", "", func() -> void:
		on_pick.call("")
		_armed = false
		_refresh())], 6)


func _picker(title: String, picked: String, barred: String, on_pick: Callable) -> Control:
	var list: VBoxContainer = UiKit.col([], 0)
	for h: HeroData in GameState.session.heroes:
		var b: Button = PersonRow.make(h, h.hero_id == picked, func() -> void:
			on_pick.call(h.hero_id)
			_armed = false
			_refresh(), "Lv %d" % h.level, UiKit.SOFT, true)
		b.disabled = h.hero_id == barred
		b.modulate.a = 0.4 if b.disabled else 1.0
		list.add_child(b)
	return UiKit.col([UiKit.section(title), UiKit.scroll(UiKit.pad(list, 0, 0, 8, 0))], 4)


func _forecast(s: GameSession) -> Control:
	var host: HeroData = s.hero(host_id)
	var fodder: HeroData = s.hero(fodder_id)
	if host == null or fodder == null:
		var ask: VBoxContainer = UiKit.col([UiKit.glyph("chain", 48, UiKit.VIOLET), UiKit.para("Choose who stays and who does not. The second person is not wounded, or sent home. They stop existing.", 17)], 12)
		ask.alignment = BoxContainer.ALIGNMENT_CENTER
		return ask
	var f: Dictionary = s.synthesis_forecast(host, fodder)
	var c: VBoxContainer = UiKit.col([UiKit.para("%s will be gone for good. No body, no way back." % fodder.given_name(), 20, UiKit.TEXT)], 8)
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.alignment = BoxContainer.ALIGNMENT_END
	var friends: PackedStringArray = []
	for id: String in s.bonds.bonded_partners(fodder.hero_id):
		if id != host.hero_id and s.hero(id) != null:
			friends.append(s.hero(id).given_name())
	if not friends.is_empty():
		c.add_child(UiKit.para("Close to them: %s." % ", ".join(friends), 15, UiKit.RED))
	if s.bonds.bonded_partners(host.hero_id).has(fodder.hero_id):
		c.add_child(UiKit.fit("They are close. Everyone knows it.", 15, UiKit.RED, "strong"))
	elif f["harmonised"]:
		c.add_child(UiKit.fit("They come from the same world. It takes better.", 15, UiKit.GOLD, "strong"))
	c.add_child(UiKit.section("%s gains" % host.given_name()))
	var gains: GridContainer = GridContainer.new()
	gains.columns = 3
	for row: Array in [["Strength", "strength"], ["Dexterity", "dexterity"], ["Intellect", "intelligence"], ["Stamina", "stamina"]]:
		var g: Array = f["stats"][row[1]]
		gains.add_child(UiKit.grow(UiKit.figure(row[0], "+%.1f to %.1f" % [g[0], g[1]], 15, UiKit.GREEN)))
	gains.add_child(UiKit.grow(UiKit.figure("Experience", "+%d" % int(f["xp"]), 15, UiKit.GREEN)))
	c.add_child(gains)
	c.add_child(UiKit.section("It costs"))
	c.add_child(UiKit.row([Meter.make("%s's sanity" % host.given_name(), host.sanity - float(f["sanity"]), 100, UiKit.VIOLET, "%d to %d" % [roundi(host.sanity), maxi(0, roundi(host.sanity - float(f["sanity"])))]),
		Meter.make("Panic in the base", minf(100.0, s.citadel.lobby_panic + float(f["panic"])), 100, UiKit.RED, "+%d" % roundi(f["panic"]))], 18))
	var why: String = s.busy() if s.busy() != "" else "The Pad does not take levies" if fodder.feats.has("levied") else ""
	if why != "":
		c.add_child(UiKit.para(why, 15, UiKit.RED))
	var go: Button = UiKit.button("Use up %s" % fodder.given_name() if not _armed else "Press again. This cannot be undone", "danger", func() -> void:
		if not _armed:
			_armed = true
			_refresh()
			return
		_commit(), "alert")
	go.disabled = why != ""
	go.custom_minimum_size.y = 56
	go.add_theme_font_size_override("font_size", 20)
	c.add_child(go)
	return c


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
