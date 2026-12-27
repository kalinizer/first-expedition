class_name SynthesisOverlay extends Sheet
## Who stays on the left, who goes on the right, and exactly what it costs in between.

var host_id: String = ""
var fodder_id: String = ""
var _cols: HBoxContainer
var _armed: bool = false


func _ready() -> void:
	setup("Synthesis Pad")
	_cols = UiKit.row([], 12)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_cols)
	_refresh()


func _refresh() -> void:
	UiKit.clear(_cols)
	var s: GameSession = GameState.session
	_cols.add_child(UiKit.grow(_picker("Stays", host_id, fodder_id, func(id: String) -> void: host_id = id)))
	_cols.add_child(UiKit.grow(_forecast(s), 1.25))
	_cols.add_child(UiKit.grow(_picker("Is used up", fodder_id, host_id, func(id: String) -> void: fodder_id = id)))


func _picker(title: String, picked: String, barred: String, on_pick: Callable) -> Control:
	var list: VBoxContainer = UiKit.col([], 5)
	for h: HeroData in GameState.session.heroes:
		var b: Button = UiKit.button("", "gold" if h.hero_id == picked else "", func() -> void:
			on_pick.call(h.hero_id)
			_armed = false
			_refresh())
		b.disabled = h.hero_id == barred
		b.custom_minimum_size.y = 52
		list.add_child(_dress(b, h))
	return UiKit.col([UiKit.label(title, 16, UiKit.SOFT, "strong"), UiKit.scroll(list)], 6)


static func _dress(b: Button, h: HeroData) -> Button:
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return UiKit.face_line(b, Portrait.of(h, 2, true), UiKit.col([UiKit.fit(h.given_name(), 16, UiKit.TEXT, "strong"),
		UiKit.row([UiKit.stars(h.star_rank, 10), UiKit.label("Lv %d" % h.level, 13, UiKit.SOFT)], 5)], 0))


func _forecast(s: GameSession) -> Control:
	var host: HeroData = s.hero(host_id)
	var fodder: HeroData = s.hero(fodder_id)
	var c: VBoxContainer = UiKit.col([], 7)
	if host == null or fodder == null:
		c.add_child(UiKit.para("Choose who stays and who does not. The second person is not wounded, or sent home. They stop existing.", 15))
		return UiKit.card(c, UiKit.SLATE)
	var f: Dictionary = SynthesisEngine.forecast(host, fodder, s.bonds)
	if s.bonds.bonded_partners(host.hero_id).has(fodder.hero_id):
		c.add_child(UiKit.para("They are close. Everyone knows it.", 14, UiKit.RED))
	elif f["harmonised"]:
		c.add_child(UiKit.para("They come from the same world. It takes better.", 14, UiKit.GOLD))
	c.add_child(UiKit.label("%s gains" % host.given_name(), 16, UiKit.GREEN, "strong"))
	for row: Array in [["Strength", "strength"], ["Dexterity", "dexterity"], ["Intelligence", "intelligence"], ["Stamina", "stamina"]]:
		var g: Array = f["stats"][row[1]]
		c.add_child(UiKit.row([UiKit.label(row[0], 15, UiKit.SOFT), UiKit.spacer(), UiKit.label("+%.1f to +%.1f" % [g[0], g[1]], 14, UiKit.TEXT, "mono")]))
	c.add_child(UiKit.row([UiKit.label("Experience", 15, UiKit.SOFT), UiKit.spacer(), UiKit.label("+%d" % int(f["xp"]), 14, UiKit.TEXT, "mono")]))
	c.add_child(UiKit.para("And part of one skill %s knew." % fodder.given_name(), 14))
	c.add_child(Meter.make("%s's sanity" % host.given_name(), host.sanity - float(f["sanity"]), 100, UiKit.VIOLET, "%d to %d" % [roundi(host.sanity), maxi(0, roundi(host.sanity - float(f["sanity"])))]))
	c.add_child(Meter.make("Panic in the settlement", minf(100.0, s.citadel.lobby_panic + float(f["panic"])), 100, UiKit.RED, "+%d" % roundi(f["panic"])))
	var go: Button = UiKit.button("Use up %s" % fodder.given_name() if not _armed else "Press again. This cannot be undone", "danger", func() -> void:
		if not _armed:
			_armed = true
			_refresh()
			return
		_commit())
	return UiKit.card(UiKit.col([UiKit.scroll(c), go], 8), UiKit.SLATE)      # the button stays in view however long the list is


func _commit() -> void:
	var gone: String = GameState.session.hero(fodder_id).given_name()
	var kept: String = GameState.session.hero(host_id).given_name()
	var r: Dictionary = GameState.commit_synthesis(host_id, fodder_id)
	UiKit.clear(_cols)
	if not r["ok"]:
		_cols.add_child(UiKit.para(r["reason"], 16, UiKit.RED))
		return
	Sound.play("synth")
	var c: VBoxContainer = UiKit.col([UiKit.label("%s is gone." % gone, 26, UiKit.VIOLET, "title"),
		UiKit.para("%s took %d%% of what they were%s." % [kept, roundi(float(r["share"]) * 100.0),
			", and some of their %s" % SkillFusionGraph.skill_name(r["fragment"]) if r["fragment"] != "" else ""], 16)], 10)
	if r["note"] == "Ego Fracture":
		c.add_child(UiKit.para("Ego Fracture. There are two voices now, and only one of them is calm.", 16, UiKit.RED))
	elif r["note"] == "Inherited Will":
		c.add_child(UiKit.para("Inherited Will. %s stands the way they used to." % kept, 16, UiKit.GOLD))
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	for l: Node in c.get_children():
		(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(UiKit.button("Go back", "", close))
	c.get_child(-1).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_cols.add_child(UiKit.grow(c))
