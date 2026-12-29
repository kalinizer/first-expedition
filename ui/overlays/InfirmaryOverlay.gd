class_name InfirmaryOverlay extends Sheet
## The cots at the back of the Mess Hall. Who is hurt, how badly, how long it will take, and what would
## make it faster. On the left everybody who is hurt, on the right the one that was chosen.

var picked: String = ""
var _cols: HBoxContainer
var _said: Label


func _ready() -> void:
	setup("Infirmary", 1.0, 1.0, true, "cross")
	_said = UiKit.fit("", 16, UiKit.SOFT)
	head(_said)
	title_row.get_child(-2).visible = false          # the fitted label does the pushing
	_cols = UiKit.row([], 18)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_cols)
	_refresh()


## Everybody with a wound: those on the cots first, then whoever will take longest.
static func hurt() -> Array[HeroData]:
	var s: GameSession = GameState.session
	var out: Array[HeroData] = []
	out.assign(s.heroes.filter(func(h: HeroData) -> bool: return not h.persistent_injuries.is_empty()))
	out.sort_custom(func(a: HeroData, b: HeroData) -> bool:
		return a.station == "infirmary" if (a.station == "infirmary") != (b.station == "infirmary") else s.recovery_hours(a) > s.recovery_hours(b))
	return out


func _refresh(said: String = "") -> void:
	var s: GameSession = GameState.session
	var people: Array[HeroData] = hurt()
	if s.hero(picked) == null or s.hero(picked).persistent_injuries.is_empty():
		picked = people[0].hero_id if not people.is_empty() else ""
	_said.text = said
	UiKit.clear(_cols)
	if people.is_empty():
		_cols.add_child(UiKit.grow(_nobody(s)))
		return
	var list: VBoxContainer = UiKit.col([], 0)
	list.add_child(UiKit.section("Cots", "%d of %d" % [s.patients().size(), s.cots()]))
	var in_bed: bool = true
	for h: HeroData in people:
		if in_bed and h.station != "infirmary":
			in_bed = false
			list.add_child(UiKit.pad(UiKit.section("Without a cot"), 0, 9, 0, 2))
		list.add_child(_line(s, h))
	list.add_child(UiKit.pad(UiKit.section("Looks after them"), 0, 9, 0, 4))
	list.add_child(_healer(s))
	_cols.add_child(UiKit.grow(UiKit.scroll(UiKit.pad(list, 0, 0, 8, 0)), 0.82))
	_cols.add_child(UiKit.hairline(true))
	_cols.add_child(UiKit.grow(_chart(s, s.hero(picked)), 1.35))


func _line(s: GameSession, h: HeroData) -> Button:
	var w: Dictionary = s.wounds_of(h)[0]
	var more: String = " and %d more" % (h.persistent_injuries.size() - 1) if h.persistent_injuries.size() > 1 else ""
	var words: VBoxContainer = UiKit.col([UiKit.row([UiKit.fit(h.given_name(), 17, UiKit.TEXT, "strong"), UiKit.label(WoundRules.span(s.recovery_hours(h)), 16, UiKit.TEXT, "mono")], 6),
		UiKit.fit("%s%s" % [w["name"], more], 14, tint(int(w["grade"])))], -2)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return UiKit.line_button(UiKit.row([HeroPlate.face(h, Vector2(52, 48)), words], 9), h.hero_id == picked, func() -> void:
		picked = h.hero_id
		_refresh(), 54.0)


static func tint(grade: int) -> Color:
	return [UiKit.SOFT, UiKit.SOFT, Color("f0956f"), UiKit.RED][clampi(grade, 0, 3)]


func _healer(s: GameSession) -> Control:
	var h: HeroData = s.healer()
	if h != null:
		return PersonRow.make(h, false, func() -> void: _do(GameState.assign_hero_to_station(h.hero_id, "barracks"), "%s can go." % h.given_name()),
			"Alchemy %d. Tap to let them go" % int(h.artisan_aptitudes.get("alchemy", 0)))
	var best: HeroData = null
	for o: HeroData in s.heroes:
		if o.persistent_injuries.is_empty() and (best == null or int(o.artisan_aptitudes.get("alchemy", 0)) > int(best.artisan_aptitudes.get("alchemy", 0))):
			best = o
	if best == null:
		return UiKit.para("Nobody is well enough to help.", 14, UiKit.FAINT)
	return UiKit.button("Ask %s" % best.given_name(), "", func() -> void: _do(GameState.assign_hero_to_station(best.hero_id, "infirmary"), "%s is boiling water." % best.given_name()), "person")


## Everything about one patient, and what can be done for them.
func _chart(s: GameSession, h: HeroData) -> Control:
	var in_cot: bool = h.station == "infirmary"
	var words: VBoxContainer = UiKit.col([UiKit.fit(h.hero_name, 25, UiKit.TEXT, "title"),
		UiKit.fit(s.recovery_line(h), 18, UiKit.TEXT, "strong"), UiKit.fit(_place(s, h), 14, UiKit.SOFT)], -3)
	words.offset_left = 14
	var plate: HeroPlate = HeroPlate.of(h.visual, h.star_rank, null, Vector2(0, 118), words)
	plate.lean = 0.86
	var c: VBoxContainer = UiKit.col([], 9)
	for w: Dictionary in s.wounds_of(h):
		c.add_child(_wound(h, w))
	if not h.lasting_marks.is_empty():
		c.add_child(UiKit.section("Never healed quite right"))
		for m: String in h.lasting_marks:
			c.add_child(UiKit.para("%s. %s." % [WoundRules.mark_row(m)["name"], WoundRules.mark_row(m)["text"]], 14))
	var act: HBoxContainer = UiKit.row([], 6)
	if in_cot:
		act.add_child(_act("Let them up", "", "bed", func() -> void: _do(GameState.assign_hero_to_station(h.hero_id, "barracks"), "%s walks back to the barracks." % h.given_name())))
	else:
		var full: bool = s.patients().size() >= s.cots()
		act.add_child(_act("Every cot is taken" if full else "Give them a cot", "" if full else "main", "bed", func() -> void: _do(GameState.assign_hero_to_station(h.hero_id, "infirmary"), "%s is lying down." % h.given_name()), full))
	var tonic: int = int(Tables.economy("tonic_gold"))
	act.add_child(_act("Tonic, %d gold" % tonic, "", "flask", func() -> void: _do(GameState.treat(h.hero_id, "tonic"), "A day sooner."), s.citadel.gold < tonic))
	var shelf: int = int(s.citadel.stock.get("healing_potion", 0))
	if shelf > 0:
		act.add_child(_act("Potion, %d left" % shelf, "", "drop", func() -> void: _do(GameState.use_item(h.hero_id, "healing_potion"), "A day and a half sooner.")))
	if h.persistent_injuries.any(func(id: String) -> bool: return bool(WoundRules.row(id)["brace"]) and not h.braced.has(id)):
		var brace: int = int(Tables.economy("brace_gold"))
		act.add_child(_act("Brace, %d gold" % brace, "", "wrench", func() -> void: _do(GameState.treat(h.hero_id, "brace"), "The brace holds."), s.best_smith() == null or s.citadel.gold < brace))
	return UiKit.col([plate, UiKit.scroll(UiKit.pad(c, 0, 0, 8, 0)), act], 9)


func _place(s: GameSession, h: HeroData) -> String:
	if h.station == "infirmary":
		return "On a cot%s" % (", and %s is looking after them" % s.healer().given_name() if s.healer() != null else "")
	var cot: String = WoundRules.span(s.recovery_hours(h, "infirmary"))
	return "%s. On a cot it would be %s" % ["Resting in the barracks" if h.station == "barracks" else "Working hurt", cot]


## One wound: how bad, what did it, what it costs, how far along it is.
static func _wound(h: HeroData, w: Dictionary) -> Control:
	var color: Color = tint(int(w["grade"]))
	var first: HBoxContainer = UiKit.row([UiKit.label(w["name"], 19, UiKit.TEXT, "title"), UiKit.label(str(w["severity"]), 15, color, "strong"), UiKit.spacer(), UiKit.label(WoundRules.span(float(w["hours_left"])), 17, UiKit.TEXT, "mono")], 9)
	var whole: float = WoundRules.full_hours(w["id"], int(w["grade"]))
	var healed: float = clampf(1.0 - float(h.injury_hours[w["id"]]) / whole, 0.0, 1.0)
	var bar: Control = Control.new()
	bar.custom_minimum_size = Vector2(0, 4)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		bar.draw_rect(Rect2(0, 0, bar.size.x, 3), UiKit.RAISED)
		bar.draw_rect(Rect2(0, 0, bar.size.x * healed, 3), color))
	var about: Array[String] = [str(w["effect"]).left(1).to_upper() + str(w["effect"]).substr(1)]
	if w["braced"]:
		about.append("Braced")
	if str(w["from"]) != "":
		about.append(str(w["from"]))
	var c: VBoxContainer = UiKit.col([first, bar, UiKit.para(". ".join(PackedStringArray(about)) + ".", 14)], 3)
	if int(w["grade"]) == WoundRules.GRAVE and not w["treated"] and h.station != "infirmary":
		c.add_child(UiKit.para("Left alone, it will not heal straight.", 14, UiKit.RED))
	return c


static func _act(text: String, kind: String, sign: String, on_press: Callable, off: bool = false) -> Control:
	var b: Button = UiKit.button(text, kind, on_press, sign)
	b.disabled = off
	b.clip_text = true
	return UiKit.grow(b, 5.0 + text.length())            # room by the length of the words


func _do(r: Dictionary, said: String) -> void:
	_refresh(said if r["ok"] else str(r["reason"]) + ".")


func _nobody(s: GameSession) -> Control:
	var c: VBoxContainer = UiKit.col([UiKit.glyph("bed", 44, UiKit.LINE), UiKit.label("Nobody is hurt", 28, UiKit.TEXT, "title"),
		UiKit.label("%d cots, all made up." % s.cots(), 16, UiKit.SOFT)], 4)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	for k: Control in c.get_children():
		k.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return c
