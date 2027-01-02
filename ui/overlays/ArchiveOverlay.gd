class_name ArchiveOverlay extends SidePanel
## The drawer on the left: its sections in one column, and what is in the open one beside it.

signal house_closed                    # everybody goes home
signal weekly_begun                    # the floor of the week has been set up, and waits

var tab: String = "memorial"
var lost: int = -1                     # someone from the list of the dead whose page to open at once
var _content: VBoxContainer
var _asked: bool = false               # the server, who else is on it
var _tabs: VBoxContainer


func _ready() -> void:
	setup("Who have you lost?", "archive", 0.62)
	title_row.add_child(UiKit.sign_button("gear", "Settings", func() -> void: get_parent().add_child(SettingsOverlay.new())))
	title_row.move_child(title_row.get_child(-1), title_row.get_child_count() - 2)
	title_row.add_child(UiKit.sign_button("log", "Log", func() -> void:       # up here: a sixth section does not fit the smallest screen
		tab = "log"
		_scroll.scroll_vertical = 0
		_show()))
	title_row.move_child(title_row.get_child(-1), title_row.get_child_count() - 3)
	_tabs = UiKit.col([], 0)
	_tabs.custom_minimum_size.x = 118
	var stack: Node = panel.get_child(0)
	stack.remove_child(_scroll)
	var cols: HBoxContainer = UiKit.row([_tabs, UiKit.hairline(true), UiKit.grow(_scroll)], 12)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(cols)
	stack.move_child(cols, 1)
	_content = body
	_show()
	if lost >= 0 and lost < GameState.session.memorial.fallen.size():
		_open_lost(lost)


## Each section answers one thing, and that is what the panel is called while it is open.
const ASKS: Dictionary = {"memorial": "Who have you lost?", "base": "What is this place?", "atlas": "What is out there?", "codex": "What have you faced?", "ranking": "Who is ahead of you?", "log": "What happened?"}


func _show() -> void:
	heading.text = ASKS[tab]
	UiKit.clear(_tabs)
	for t: Array in [["memorial", "Memorial", "archive"], ["base", "The base", "bed"], ["atlas", "Worlds" if not GameState.session.one_world else "World", "world"], ["beasts", "Enemies", "duel"], ["codex", "Codex", "eye"], ["ranking", "Ranking", "rank"]]:
		if t[0] in ["ranking", "atlas", "codex"] and not Onboarding.revealed(GameState.session, t[0]):
			continue
		if t[0] == "beasts" and Bestiary.book(GameState.session).is_empty():
			continue
		var on: bool = tab == t[0]
		_tabs.add_child(UiKit.line_button(UiKit.row([UiKit.glyph(t[2], 20, UiKit.MARK if on else UiKit.SOFT), UiKit.label(t[1], 15, UiKit.TEXT if on else UiKit.SOFT, "strong")], 9), on, func() -> void:
			tab = t[0]
			_scroll.scroll_vertical = 0
			_show()))
	UiKit.clear(_content)
	match tab:
		"memorial":
			_memorial()
		"base":
			if not Seasons.now(GameState.session).is_empty():       # what is being tried comes before what is always so
				_season()
			_home()
			_last_page()
			_heard_of()
			_base()
			if Seasons.now(GameState.session).is_empty() and (not Seasons.done(GameState.session).is_empty() or Onboarding.revealed(GameState.session, "ranking")):
				_season()
			_fairy()
		"atlas":
			_atlas()
		"beasts":
			_beasts()
		"codex":
			_codex()
		"ranking":
			_ranking()
		"log":
			_log()


func _memorial() -> void:
	var m: MemorialArchive = GameState.session.memorial
	if GameState.session.floors_cleared >= 3:
		_content.add_child(UiKit.button("The chronicle", "", func() -> void: ChroniclePage.open_on(self)))
	var shelf: GridContainer = GridContainer.new()
	shelf.columns = 5
	shelf.add_theme_constant_override("h_separation", 6)
	shelf.add_theme_constant_override("v_separation", 6)
	for i: int in m.slots():
		var place: PanelContainer
		if i < m.relics.size():
			place = _niche(_shrink(UiKit.icon(m.relics[i]["kind"], 36)), true)
		else:
			place = _niche(_shrink(UiKit.glyph("duel", 20, UiKit.LINE)), false)
		place.custom_minimum_size.y = 58
		shelf.add_child(UiKit.grow(place))
	_content.add_child(shelf)
	for r: Dictionary in m.relics:
		_content.add_child(UiKit.col([UiKit.fit(r["name"], 17, UiKit.GOLD, "title"),
			UiKit.para("%s of %s, %d kills. %s" % [r["owner"], r["owner_world"], int(r["owner_kills"]), str(r.get("history", ""))], 15)], 0))
	_content.add_child(UiKit.para("Grief weighs %d%% less because of what is on this shelf." % roundi((1.0 - m.grief_factor()) * 100.0) if not m.relics.is_empty()
		else "When a squad carries a weapon home, it can rest here. Each one makes grief 5% lighter for everyone.", 15, UiKit.FAINT))
	if m.fallen.is_empty():
		_content.add_child(UiKit.para("No names yet. Whoever dies in the Tower is kept here, and nowhere else.", 15))
	else:
		_content.add_child(UiKit.section("Lost", str(m.fallen.size())))
	for i: int in range(m.fallen.size() - 1, -1, -1):
		var f: Dictionary = m.fallen[i]
		var words: VBoxContainer = UiKit.col([UiKit.row([UiKit.fit(f["name"], 17, UiKit.TEXT, "strong"), UiKit.stars(int(f["star"]), 11)], 8),
			UiKit.fit("%s of %s, day %d" % [f["profession"], f["world"], int(f["day"])], 15, UiKit.SOFT)], 0)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		_content.add_child(UiKit.line_button(UiKit.row([_drawing(f), UiKit.grow(words)], 12), lost == i, _open_lost.bind(i), 64.0))
	if not m.words.is_empty():
		_content.add_child(WordsWall.make(m))


## The dead are pencil on paper, in the list as on their own page.
static func _drawing(f: Dictionary) -> Control:
	var face: Portrait = Portrait.make(f["visual"], int(f["star"]), false, 1, true)
	face.on_paper = true
	face.forgotten = 1.0 - Witness.held(GameState.session, f["id"])
	face.worn = {"scars": (f.get("marks", []) as Array).size(), "years": int(f.get("age", 0))}
	face.custom_minimum_size = Vector2(56, 58)
	var page: PanelContainer = UiKit.card(face, UiKit.PAPER, UiKit.PAPER, 0.0)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return page


## Opens the page for the dead at one of them. Closing it leads back to the list.
func _open_lost(i: int) -> void:
	lost = i
	var page: LostPage = LostPage.new()
	page.index = i
	page.closed.connect(page.queue_free)
	add_child(page)


## A place on the shelf: a dark recess with a lit sill, or an empty one.
static func _niche(c: Control, held: bool) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = UiKit.box(Color("070507"), UiKit.GOLD if held else UiKit.LINE, 0, 6.0, 0)
	s.border_width_bottom = 2
	p.add_theme_stylebox_override("panel", s)
	p.add_child(c)
	return p


static func _shrink(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


static func _address() -> String:
	var s: GameSession = GameState.session
	return "%s, %s" % [HomeDimension.place(s), s.world["name"]] if s.one_world else "%s, Dimension #%04d" % [HomeDimension.place(s), int(s.home["dimension"])]


## The world under your own feet, from Stream 0.
func _home() -> void:
	var h: Dictionary = GameState.session.home
	var tint: Color = {"dawn_rose": Color("d98a94"), "pale_gold": Color("d8bd7a"), "storm_green": Color("7fae93"), "cold_blue": Color("84a8cf"), "ash_violet": Color("9b8bb5")}[h["sky"]]
	var globe: Control = Control.new()
	globe.custom_minimum_size = Vector2(92, 92)
	globe.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	globe.draw.connect(func() -> void:
		var c: Vector2 = Vector2(46, 46)
		globe.draw_circle(c, 32, tint.darkened(0.55))
		for i: int in 5:                      # bands of cloud, cut to the disc
			var y: float = -22.0 + i * 10.0
			var half: float = sqrt(32.0 * 32.0 - y * y)
			var shift: float = [8.0, -5.0, 11.0, -9.0, 4.0][i]
			globe.draw_line(c + Vector2(maxf(-half, -half + shift + 4.0), y), c + Vector2(minf(half, half - 10.0 + shift), y), tint.darkened(0.12 + 0.08 * (i % 3)), 5.0)
		globe.draw_circle(c + Vector2(-9, -9), 30, Color(tint.lightened(0.3), 0.10))
		globe.draw_arc(c, 32, 0, TAU, 64, tint, 1.5, true)
		globe.draw_arc(c, 41, -0.5, 2.4, 40, Color(tint, 0.6), 1.5, true))
	var words: VBoxContainer = UiKit.col([UiKit.label(_address(), 20, UiKit.TEXT, "title"),
		UiKit.para("Your home. The seal on the gate is %s." % h["seal"], 15),
		UiKit.para("%s %s." % [Tables.word("fairy"), h["fairy_quirk"]], 15, UiKit.MARK)], 3)
	var wants: Array[Dictionary] = OpenEnds.goals(GameState.session)
	if not wants.is_empty():
		_content.add_child(UiKit.section("What your people want"))
		for g: Dictionary in wants:
			_content.add_child(UiKit.row([UiKit.glyph("tower" if int(g["floor"]) > 0 else "person", 17, UiKit.GOLD), UiKit.grow(UiKit.para(str(g["text"]), 15, UiKit.TEXT))], 8))
	var begin: String = str(HomeDimension.row(GameState.session.citadel.dimension).get("begin", ""))
	if begin != "":                                    # the rule of the place, where it can be read again
		words.add_child(UiKit.para(begin, 15, UiKit.GOLD))
	var gives: String = str(HomeDimension.row(GameState.session.citadel.dimension).get("gives_text", ""))
	if gives != "":
		words.add_child(UiKit.para(gives, 15))
	_content.add_child(UiKit.row([globe, UiKit.grow(words)], 14))
	_spoken_of()


## What the house is called elsewhere, the week, and the code somebody else can look at it with.
func _spoken_of() -> void:
	var s: GameSession = GameState.session
	var id: String = HouseName.now(s)
	_content.add_child(UiKit.section(HouseName.name_of(id), Week.name_of(Week.today(s))))
	_content.add_child(UiKit.para(HouseName.words(s, id), 15))
	var had: Array = HouseName.had(s).slice(0, -1).map(func(h: Array) -> String: return "%s (Day %d)" % [HouseName.name_of(h[0]), int(h[1])])
	if not had.is_empty():
		_content.add_child(UiKit.para("Before that: %s." % ", ".join(had.slice(-4)), 14, UiKit.FAINT))
	if Week.line(s) != "":
		_content.add_child(UiKit.para(Week.line(s), 14, UiKit.SOFT))
	_content.add_child(UiKit.button("Show this house, or look at another", "", func() -> void: get_parent().add_child(HouseCodePage.new()), "eye"))


## How far it has come, what the next level adds, and the sign over the gate.
## The page at the end, once there is one.
func _last_page() -> void:
	var s: GameSession = GameState.session
	if LastDoor.chosen(s) == "":
		return
	_content.add_child(UiKit.section("The door on Floor 30", "Day %d" % int(s.ending["day"])))
	for line: String in s.ending["page"]:
		_content.add_child(UiKit.para(line, 15))
	for w: Dictionary in s.ending.get("where", []):
		if GoingHome.words_of(w) != "":
			_content.add_child(UiKit.para("%s, on the other side of the door: \"%s\"" % [w["name"], w["word"]], 15, UiKit.VIOLET))
	if GoingHome.closed(s):
		_content.add_child(UiKit.section("The house is closed", "Day %d" % int(s.ending["closed_day"])))
		for line: String in s.ending["last_page"]:
			_content.add_child(UiKit.para(line, 15))
		return
	_content.add_child(UiKit.para(GoingHome.table()["why"], 14, UiKit.SOFT))
	var why: String = GoingHome.problem(s)
	var end: Button = UiKit.button(GoingHome.table()["ask"], "")
	end.disabled = why != ""
	var sure: Label = UiKit.para(why, 14, UiKit.SOFT)
	end.pressed.connect(func() -> void:
		if not end.has_meta("asked"):                       # twice, and the second time it says something else
			end.set_meta("asked", true)
			end.text = "Yes, everybody goes home"
			sure.text = GoingHome.table()["sure"]
			return
		house_closed.emit())
	_content.add_child(UiKit.row([end, UiKit.grow(sure)], 12))


## Food for a side. The hungry remember it best.
func _send(s: GameSession, side: String) -> Control:
	var why: String = Holdings.problem(s, side)
	var b: Button = UiKit.button(str(Holdings.table()["text"]["button"]), "", func() -> void:
		GameState.send_food(side)
		_show())
	b.disabled = why != ""
	return UiKit.pad(UiKit.row([b, UiKit.label("%d rations" % int(Holdings.table()["send"]) if why == "" else why, 15, UiKit.SOFT)], 10), 0, 0, 0, 8)


## Taking the island there, and what that costs.
func _steer(s: GameSession, land: int) -> Control:
	var price: Dictionary = Course.cost(s, land)
	var why: String = Course.problem(s, land)
	if Course.over(s) == land:
		return UiKit.para(why + ("" if why.ends_with(".") else "."), 13, UiKit.SOFT)
	var b: Button = UiKit.button("Take the island there, %d days" % Course.days(s, land), "", func() -> void:
		GameState.steer(land)
		_show())
	b.disabled = why != ""
	return UiKit.row([b, UiKit.cost("gold", str(price["gold"]), s.citadel.gold >= int(price["gold"])), UiKit.label("%d rations" % price["rations"], 15, UiKit.SOFT)], 10)


## The leaves of the Backward Book, and what is still needed to read it. Not a word about it before the first one turns up.
func _book(s: GameSession) -> void:
	if BackwardQuest.leaves(s).is_empty():
		return
	_content.add_child(UiKit.section("The Backward Book", "%d of 7" % BackwardQuest.leaves(s).size()))
	var now: Dictionary = BackwardQuest.stage(s)
	_content.add_child(UiKit.para(now["reason"] if not now["ok"] else "%s could read it." % s.hero(now["who"]).given_name(), 15, UiKit.GOLD))
	for p: Array in BackwardQuest.pages(s):
		if p[1] != "":
			_content.add_child(UiKit.col([UiKit.row([UiKit.fit(p[0], 17, UiKit.TEXT, "title"), UiKit.label("Day %d" % p[2], 15, UiKit.FAINT, "mono")], 8), UiKit.para(p[1], 15)], 0))


func _base() -> void:
	var s: GameSession = GameState.session
	if BaseLevel.name_lock(s) == "":              # there is something to do here, so it comes first
		_sign()
	var n: int = BaseLevel.level(s)
	var next: Dictionary = BaseLevel.next(s)
	_content.add_child(UiKit.section("Level %d" % n, "" if next.is_empty() else "%d of %d" % [BaseLevel.points(s), int(next["at"])]))
	if not next.is_empty():
		_content.add_child(UiKit.para("Next: %s. A cleared floor counts %d, a building or a level of one counts %d. Nobody's death takes any of it away." % [
			str(next["text"]).to_lower(), int(Tables.table("base")["points"]["floor"]), int(Tables.table("base")["points"]["building"])], 15))
	for i: int in range(1, n):
		_content.add_child(UiKit.row([UiKit.glyph("check", 15, UiKit.SOFT), UiKit.para("%s." % BaseLevel.levels()[i]["text"], 15)], 7))
	var customs: Array[String] = Custom.words(s)
	if not customs.is_empty():
		_content.add_child(UiKit.section("How things are done here"))
		for line: String in customs:
			_content.add_child(UiKit.row([UiKit.glyph("duel", 15, UiKit.MARK), UiKit.para(line, 15)], 7))
	_schools(s)
	if BaseLevel.name_lock(s) != "":
		_sign()


## The schools of this house, those that still are first, and what is taught there.
func _schools(s: GameSession) -> void:
	if not Habits.on():
		return
	var pages: Array[Dictionary] = Schools.pages(s)
	if pages.is_empty() and not Onboarding.revealed(s, "ranking"):
		return
	_content.add_child(UiKit.section("Schools"))
	if pages.is_empty():
		_content.add_child(UiKit.para(str(Forms.table()["text"]["none"]), 15, UiKit.FAINT))
	for p: Dictionary in pages:
		var tone: Color = UiKit.FAINT if p["over"] > 0 else UiKit.TEXT
		var lines: Array = [UiKit.para(p["name"], 17, tone), UiKit.para(p["line"], 15, UiKit.FAINT if p["over"] > 0 else UiKit.SOFT)]
		for f: Dictionary in p["forms"]:
			lines.append(UiKit.para("%s. %s" % [f["name"], f["text"]], 15, tone))
		if p["tale"] != "":
			lines.append(UiKit.para(p["tale"], 14, UiKit.FAINT))
		if p["style"] != "":
			lines.append(UiKit.para(p["style"], 14, UiKit.FAINT))
		_content.add_child(UiKit.row([UiKit.glyph("duel", 16, UiKit.FAINT if p["over"] > 0 else UiKit.GOLD), UiKit.grow(UiKit.col(lines, 3))], 8))


## What is told of the Master outside, and how sure they are of it out there.
func _heard_of() -> void:
	var s: GameSession = GameState.session
	_content.add_child(UiKit.section("What they say about you"))
	_content.add_child(UiKit.para(Reputation.called(s), 17, UiKit.TEXT))
	for t: Dictionary in Reputation.tales(s).slice(0, 4):
		_content.add_child(UiKit.para(Reputation.line(t), 15))
	if Habits.on() and Onboarding.revealed(s, "towers"):
		_towers()


## What the enemies here know, as a code to give away, and what those of other Towers know.
func _towers() -> void:
	var s: GameSession = GameState.session
	_content.add_child(UiKit.section("Other Towers"))
	_content.add_child(UiKit.para(Rumour.words("what").format({"name": Rumour.called(Rumour.tag(s))}), 15))
	for line: String in Rumour.lines(s):
		_content.add_child(UiKit.row([_top(UiKit.glyph("eye", 14, UiKit.MARK)), UiKit.grow(UiKit.para(line, 15))], 7))
	var said: Label = UiKit.para("", 15, UiKit.GOLD)
	said.visible = false
	var code: String = Rumour.code(s)
	_content.add_child(UiKit.row([UiKit.grow(UiKit.button("Copy the code", "", func() -> void:
		if code != "":
			DisplayServer.clipboard_set(code)
		said.visible = true
		said.text = Rumour.words("copied" if code != "" else "nothing"), "archive")),
		UiKit.grow(UiKit.button("Hear one out", "", func() -> void:
			var r: Dictionary = GameState.hear(DisplayServer.clipboard_get().strip_edges().left(60))
			if not r["ok"]:
				said.visible = true
				said.text = r["reason"]
				return
			_show(), "eye"))], 8))
	_content.add_child(said)


## The season that is on, or how the last ones ended.
func _season() -> void:
	var s: GameSession = GameState.session
	if not Seasons.now(s).is_empty():
		var id: String = Seasons.now(s)["id"]
		_content.add_child(UiKit.section(Seasons.row(id)["name"], Seasons.words("head").format({"day": Seasons.day_of(s), "days": int(Seasons.table()["days"])})))
		_content.add_child(UiKit.para(Seasons.row(id)["goal"], 17, UiKit.TEXT))
		_content.add_child(UiKit.para(Seasons.progress(s) + ".", 15, UiKit.GOLD if Seasons.measure(s)["how"] == "kept" else UiKit.MARK))
		if Seasons.missing(s) != "":
			_content.add_child(UiKit.para(Seasons.missing(s), 15))
		for rule: String in Seasons.rules(id):
			_content.add_child(UiKit.row([_top(UiKit.glyph("next", 13, UiKit.FAINT)), UiKit.para(rule, 15)], 7))
	elif s.floors_cleared >= int(Seasons.table()["after_floor"]):
		_content.add_child(UiKit.section("Seasons"))
		_content.add_child(UiKit.para(Seasons.words("none").format({"fairy": Tables.word("fairy")}), 15))
	var was: Array = Seasons.done(s)
	for i: int in range(was.size() - 1, maxi(-1, was.size() - 5), -1):
		_content.add_child(UiKit.row([UiKit.grow(UiKit.para(Seasons.line(was[i]), 15)), _top(UiKit.label(Seasons.how(was[i]), 15, UiKit.GOLD if was[i]["how"] == "kept" else UiKit.FAINT))], 8))


static func _top(c: Control) -> Control:
	c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return c


## The fairy: how she stands with you, what she wants for herself and what she is doing about it. She has told you all of it before.
func _fairy() -> void:
	var s: GameSession = GameState.session
	_content.add_child(UiKit.section(Tables.word("fairy"), FairyWish.manner(s)))
	for l: String in FairyWish.about(s):
		_content.add_child(UiKit.para(l, 15))


## What the company says, and what turned out here.
func _small_print(s: GameSession) -> void:
	_content.add_child(UiKit.section(Company.words("print")))
	var known: Dictionary = Company.finds(s)
	if known.is_empty():
		_content.add_child(UiKit.para(Company.words("none"), 15))
	for id: String in Company.table()["order"]:
		if known.has(id):
			_content.add_child(UiKit.col([UiKit.row([UiKit.grow(UiKit.para(Company.claim(id), 15, UiKit.FAINT)), UiKit.label("Day %d" % int(known[id]["day"]), 15, UiKit.FAINT, "mono")], 8),
				TermsPage.by_hand(Company.margin(s.company, id))], 0))


func _sign() -> void:
	var s: GameSession = GameState.session
	_content.add_child(UiKit.section("Crest"))
	var open: Button = UiKit.button("Change it" if not s.crest.is_empty() else "Put one together", "", func() -> void:
		var p: CrestPage = CrestPage.new()
		p.sewn.connect(_show)
		get_parent().add_child(p))
	_content.add_child(UiKit.row([CrestView.make(s.crest, 56.0), UiKit.grow(UiKit.para("%s. Squads carry it to the door." % Crest.SIGNS[s.crest["sign"]][1] if not s.crest.is_empty() else "Nothing stands on your cloth yet.", 15)), open], 10))
	_content.add_child(UiKit.section("Name"))
	var why: String = BaseLevel.name_lock(s)
	if why != "":
		_content.add_child(UiKit.para("%s is what it says over the gate, and it stays." % s.base_name if s.base_name != "" else why + ", and you can name this place.", 15))
		return
	_content.add_child(UiKit.para("You can change it until dawn. After that people have read it. A name that belonged to somebody here is noticed.%s" % (" On this server the others see it too." if GameState.link != null else ""), 15))
	var typed: LineEdit = LineEdit.new()
	typed.text = s.base_name
	typed.placeholder_text = HomeDimension.place(s)
	typed.max_length = int(BaseLevel.rules()["most"])
	typed.custom_minimum_size.y = UiKit.TOUCH
	var said: Label = UiKit.para("", 15, UiKit.RED)
	var put_up: Callable = func() -> void:
		var r: Dictionary = GameState.name_base(typed.text)
		if r["ok"]:
			_show()
		else:
			said.text = r["reason"]
	typed.text_submitted.connect(func(_t: String) -> void: put_up.call())
	_content.add_child(UiKit.row([UiKit.grow(typed), UiKit.button("Put it up", "", put_up)], 8))
	_content.add_child(said)


func _atlas() -> void:
	var s: GameSession = GameState.session
	if s.gentle_start and s.floors_cleared < Onboarding.WORLD_FROM:      # what they were asked and told, and not a word about how it ends
		_wanted(s)
		if Saga.any_told(s):
			_stories(s)
		return
	if s.one_world:
		_one_world(s)
		return
	var here: Dictionary = {}
	for h: HeroData in s.heroes:
		here[h.home_dimension_id] = str(here.get(h.home_dimension_id, "")) + ("" if not here.has(h.home_dimension_id) else ", ") + h.given_name()
	_content.add_child(UiKit.para("%d other worlds are ending at once. These are the ones your people came from." % s.atlas.size(), 15))
	for w: DimensionData in s.atlas:
		if not here.has(w.dimension_id):
			continue
		var left: int = s.ends_at(w) - s.clock.hours
		_content.add_child(UiKit.pad(UiKit.col([
			UiKit.row([UiKit.fit("%s, Dimension #%04d" % [w.world_name, w.dimension_id], 17, UiKit.TEXT, "title"),
				UiKit.label("%d days left" % ceili(left / 24.0) if left > 0 else "Gone", 15, UiKit.GOLD if left > 0 else UiKit.RED, "mono")], 8),
			UiKit.para("%s: %s. They fight with %s." % [w.catastrophe_type, w.catastrophe_text, w.magic_system.to_lower()], 15),
			UiKit.para("Home of %s." % here[w.dimension_id], 15, UiKit.MARK)], 1), 0, 2, 0, 5))


## Every other Master has a world as well, made the same way as this one.
func _their_world(who: String) -> String:
	var s: GameSession = GameState.session
	if not s.one_world:
		return ""
	var w: Dictionary = OneWorld.glimpse(DeterministicStream.mix(s.root ^ DeterministicStream.hash_text(who)))
	return " From %s: %s." % [w["name"], str(w["end"]).to_lower()]


## The one world this account has: how it ends, how its people live, and what is still standing.
## What its people still want from it: the open ones first, then the ones that are done.
func _stories(s: GameSession) -> void:
	_content.add_child(UiKit.section(Saga.words("section")))
	var all: Array = Saga.of(s).get("stories", {}).keys().filter(func(id: String) -> bool: return not Saga.told(s, id).is_empty())
	if all.is_empty():
		_content.add_child(UiKit.para(Saga.words("none"), 15))
	for f: String in Keepers.kept(s) if not s.lived else {}:          # with a history they stand in it, each at its own event
		_content.add_child(UiKit.para("Floor %s. %s" % [f, Keepers.kept(s)[f]["text"]], 15, UiKit.SOFT))
	all.sort_custom(func(a: String, b: String) -> bool: return not Saga.finished(s, a) and Saga.finished(s, b))
	for id: String in all:
		var done: bool = Saga.finished(s, id)
		var rows: Array = [UiKit.fit(str(Saga.of(s)["stories"][id]["title"]), 17, UiKit.FAINT if done else UiKit.TEXT, "title")]
		for line: Dictionary in Saga.told(s, id).slice(-1 if done else -3):
			rows.append(UiKit.para(str(line["text"]), 15, UiKit.FAINT if done else UiKit.SOFT))
		if Saga.task(s, id) != "":
			rows.append(UiKit.para(Saga.task(s, id), 15, UiKit.GOLD))
		_content.add_child(UiKit.pad(UiKit.col(rows, 2), 0, 2, 0, 6))


func _wanted(s: GameSession) -> void:
	var open: Array = Errands.open(s)
	if open.is_empty():
		return
	_content.add_child(UiKit.section(Annals.words("asked")))
	for q: Dictionary in open:
		_content.add_child(UiKit.col([UiKit.fit(Errands.say(s, q, str(Errands.row(q["id"])["title"])), 17, UiKit.TEXT, "title"), UiKit.para(Errands.task(s, q), 15, UiKit.GOLD)], 0))


## What happened to this world, as far as anybody here knows: what is proven, what is only said, and where nobody says anything.
func _history(s: GameSession) -> void:
	var a: Dictionary = Lore.annals(s)
	_wanted(s)
	var plan: Dictionary = Moves.plan(s)
	if not plan.is_empty():
		_content.add_child(UiKit.section(str(Moves.table()["text"]["section"])))
		_content.add_child(UiKit.para("Floor %d. %s" % [plan["floor"], Moves.line(s, plan["floor"])], 15, UiKit.EMBER))
	var score: Dictionary = Lore.score(s)
	_content.add_child(UiKit.section(Annals.words("section"), Annals.words("found").format(score)))
	var silent: int = 0
	for e: Dictionary in a["events"]:
		var n: int = e["n"]
		if not Lore.told(s, n):
			silent += 1
			continue
		var years: String = "The last year" if int(e["year"]) == 0 else "%d year%s before" % [e["year"], "" if int(e["year"]) == 1 else "s"]
		var rows: Array = []
		if Lore.proven(s, n):
			rows.append(UiKit.para(str(e["truth"]), 15, UiKit.PAPER))
			if e["hidden"]:
				rows.append(UiKit.para(str(e["proof"]), 13, UiKit.SOFT))
		else:
			rows.append(UiKit.para(str(e["claim"]), 15, UiKit.SOFT))
			rows.append(UiKit.para(Annals.words("lost" if Lore.lost(s, n) else "unproven"), 13, UiKit.RED if Lore.lost(s, n) else UiKit.EMBER))
		rows.push_front(UiKit.label(years, 13, UiKit.GOLD, "mono"))
		_content.add_child(UiKit.pad(UiKit.col(rows, 1), 0, 1, 0, 6))
	if silent > 0:
		_content.add_child(UiKit.para("%d more thing%s happened that nobody has mentioned." % [silent, "" if silent == 1 else "s"], 15, UiKit.FAINT))
	_content.add_child(UiKit.section(Annals.words("who")))
	for id: String in a["sides"]:
		var n: int = Lore.standing(s, id)
		_content.add_child(UiKit.para("%s %s" % [Annals._line("{side} " + Lore.word(s, id) + ".", {"side": Lore.side_name(s, id)}), Moves.about(s, id)], 15, UiKit.RED if n <= Lore.FOE else UiKit.GREEN if n >= Lore.FRIEND else UiKit.SOFT))
		if s.lore.has("moves"):
			_content.add_child(_send(s, id))
	var log: Array = s.lore.get("log", [])
	if not log.is_empty():
		_content.add_child(UiKit.section(Annals.words("since")))
		for l: Dictionary in log.slice(-8):
			_content.add_child(UiKit.para("Day %d. %s" % [l["day"], l["text"]], 15))


func _one_world(s: GameSession) -> void:
	var w: Dictionary = s.world
	_content.add_child(UiKit.label("%s, Dimension #%s" % [w["name"], UiKit.commas(int(w["number"]))], 20, UiKit.TEXT, "title"))
	_content.add_child(UiKit.para("%s: %s. %s They blame %s." % [w["end"], w["end_text"], w["then"], w["blame"]], 15))
	if Saga.known(s):
		_content.add_child(TermsPage.by_hand(Saga.words("right").format(Saga.of(s)["truth"]), 17))
	if WhyUs.fit(s) != "":
		_content.add_child(UiKit.para(WhyUs.fit(s), 15))
	_stories(s)
	if s.lived:
		_history(s)
	_content.add_child(UiKit.section("Its lands"))
	if Course.open(s):
		_content.add_child(UiKit.para(Course.line(s), 15, UiKit.GOLD))
	for l: Dictionary in w["lands"]:
		var towns: Array = l["towns"]
		var up: Array = towns.filter(func(d: DimensionData) -> bool: return not s.collapsed.has(d.dimension_id))
		var last: int = 0
		var here: Array[String] = []
		for d: DimensionData in towns:
			last = maxi(last, d.collapse_clock_ticks)
			for h: HeroData in s.heroes:
				if h.home_dimension_id == d.dimension_id:
					here.append("%s (%s%s)" % [h.given_name(), d.world_name, "" if up.has(d) else ", gone"])
		var rows: Array = [UiKit.row([UiKit.fit("The " + str(l["name"]), 17, UiKit.TEXT if not up.is_empty() else UiKit.FAINT, "title"),
			UiKit.label("%d of %d towns, %d days left" % [up.size(), towns.size(), ceili((last - s.clock.hours) / 24.0)] if not up.is_empty() else "Gone", 15, UiKit.GOLD if not up.is_empty() else UiKit.RED, "mono")], 8),
			UiKit.para(str(l["word"]).left(1).to_upper() + str(l["word"]).substr(1) + ".", 15)]
		if not here.is_empty():
			rows.append(UiKit.para("From there: %s." % ", ".join(here), 15, UiKit.MARK))
		if Course.open(s) and not up.is_empty() and Course.going(s) < 0:      # on the way it is said once, above
			rows.append(_steer(s, (w["lands"] as Array).find(l)))
		_content.add_child(UiKit.pad(UiKit.col(rows, 1), 0, 2, 0, 5))
	_content.add_child(UiKit.section("Its people"))
	_content.add_child(UiKit.para("They %s." % Peoples.table()["peoples"][w["people"]["main"]]["word"], 15))
	_content.add_child(UiKit.para("Their magic is %s. %s They are known for their %s and their %s." % [str(w["magic"]).to_lower(), w["price"], Tables.table("one_world")["arms"][w["arms"][0]], Tables.table("one_world")["arms"][w["arms"][1]]], 15))
	_content.add_child(UiKit.para("To greet somebody they %s. Nobody there would %s." % [w["greeting"], w["never"]], 15))
	_content.add_child(UiKit.para(str(w["dead"]), 15))
	_content.add_child(UiKit.para("At the end they were divided. Some stood by %s, some rose with %s, and some had been sent away." % [w["crown"], w["risen"]], 15))


## What the client never meant you to read, as far as you have it.
## The book of enemies: a drawing for every kind somebody has met, and beside it what is known of it by now.
func _beasts() -> void:
	var s: GameSession = GameState.session
	var book: Dictionary = Bestiary.book(s)
	_content.add_child(UiKit.section("The book of enemies", "%d of %d" % [book.size(), Bestiary.total()]))
	var order: Array = Bestiary.kinds().filter(func(k: String) -> bool: return book.has(k))
	order.sort_custom(func(a: String, b: String) -> bool: return [-int(book[a]["day"]), a] < [-int(book[b]["day"]), b])
	for kind: String in order:
		var p: Dictionary = Bestiary.page(s, kind)
		var words: VBoxContainer = UiKit.col([UiKit.fit(p["name"], 20, UiKit.TEXT, "title"), UiKit.para(p["by"], 14, UiKit.FAINT)], 2)
		for line: String in Bestiary.lines(s, kind):
			words.add_child(UiKit.para(line, 15))
		words.add_child(UiKit.para("%s %s" % [p["met"], p["more"]], 14, UiKit.SOFT))
		var sheet: Control = BeastPicture.make(kind, float(book[kind]["hand"]), 132.0) if book[kind]["by"] != "" else _blank()
		_content.add_child(UiKit.pad(UiKit.row([sheet, UiKit.grow(words)], 14), 0, 4, 0, 8))


static func _blank() -> Control:
	var page: ColorRect = ColorRect.new()
	page.color = Color("d8ccb4")
	page.custom_minimum_size = Vector2(132, 132)
	page.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return page


func _codex() -> void:
	var s: GameSession = GameState.session
	var figures: HBoxContainer = UiKit.row([], 5)
	for n: int in Codex.coordinates(s):
		var l: Label = UiKit.label(str(n) if n >= 0 else "?", 24, UiKit.GOLD if n >= 0 else UiKit.LINE, "mono")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var p: PanelContainer = _niche(l, n >= 0)
		p.custom_minimum_size = Vector2(38, 44)
		figures.add_child(p)
	_content.add_child(figures)
	var other: String = Company.crack(s.root, s.clock.day(), s.company, "codex")
	_content.add_child(TermsPage.by_hand(other, 17) if other != "" else UiKit.para("Seven figures, and nobody at the client will say what they open. Each different Engraving that wakes gives one.", 15, UiKit.FAINT))
	_book(s)
	_small_print(s)
	_content.add_child(UiKit.section("Pages", "%d of %d" % [s.codex.size(), Codex.total()]))
	if s.codex.is_empty():
		_content.add_child(UiKit.para("Empty. A floor cleared for the first time, an Engraving waking, or a third star would each put a page here.", 15))
	for i: int in range(s.codex.size() - 1, -1, -1):
		var e: Dictionary = Codex.entry(s, s.codex[i]["id"])
		_content.add_child(UiKit.col([UiKit.row([UiKit.fit(e["name"], 17, UiKit.TEXT, "title"), UiKit.label("Day %d" % int(s.codex[i]["day"]), 15, UiKit.FAINT, "mono")], 8),
			UiKit.para(e["text"], 15), UiKit.para("Compare: %s." % e["see"] if e["see"] != "" else "It refers to a page you do not have.", 13, UiKit.MARK if e["see"] != "" else UiKit.FAINT)], 2))


## The others on this server, newly asked for whenever the page is opened. They come a moment later, and the page is drawn again.
func _ask_who_is_here() -> void:
	if GameState.link == null or _asked:
		return
	_asked = true
	GameState.link.heard_of.connect(func() -> void:
		if tab == "ranking":
			_show())
	GameState.link.ask_board()


static func _called(r: Dictionary) -> String:
	return str(r["name"]) if str(r["name"]) != "" else "A Master without a name"


## The floor that is the same for everybody this week: who is lent for it, and how it went.
func _week_floor() -> void:
	var s: GameSession = GameState.session
	if s.floors_cleared < 3:
		return
	var unix: float = Time.get_unix_time_from_system()
	var week: int = Weekly.number(unix)
	var m: Dictionary = Weekly.mine(s)
	var mine: bool = int(m.get("week", -1)) == week
	_content.add_child(UiKit.section(Weekly.table()["title"], "%d cleared" % int(m.get("done", 0)) if not m.is_empty() else ""))
	_content.add_child(UiKit.para("\u201c%s\u201d, the ground of Floor %d." % [Weekly.name_of(week), Weekly.floor_of(week)], 17, UiKit.TEXT))
	if mine:
		_content.add_child(UiKit.para("%s %s %s" % [Weekly.result(m), Weekly.table()["done"], Weekly.opens_in(unix)], 15))
		return
	_content.add_child(UiKit.para(Weekly.table()["say"], 15))
	var five: HBoxContainer = UiKit.row([], 6)
	for h: HeroData in Weekly.people(week):
		five.add_child(UiKit.grow(UiKit.col([Portrait.make(h.visual, h.star_rank, false, 2, true), UiKit.fit(h.given_name(), 14, UiKit.TEXT, "strong"), UiKit.fit(h.profession, 13, UiKit.FAINT)], 0)))
	_content.add_child(five)
	var go: Button = UiKit.button("Go up, once", "main", func() -> void:
		var r: Dictionary = GameState.start_weekly()
		if r["ok"]:
			weekly_begun.emit()
		else:
			_show(), "tower")
	go.disabled = Weekly.problem(s, week) != ""
	_content.add_child(go)
	if go.disabled:
		_content.add_child(UiKit.para(Weekly.problem(s, week) + ".", 14, UiKit.FAINT))


## Somebody real: what is known of them, and a way to look at their base.
func _real(r: Dictionary, place: Label) -> Control:
	var words: VBoxContainer = UiKit.col([UiKit.fit(_called(r), 17, UiKit.TEXT if str(r["name"]) != "" else UiKit.SOFT, "strong"),
		UiKit.para("On this server. Floor %d, day %d. %d people, %d on the wall.%s" % [r["floor"], r["day"], r["people"], r["dead"],
			" %d season%s kept." % [r["kept"], "" if int(r["kept"]) == 1 else "s"] if int(r["kept"]) > 0 else ""], 13, UiKit.MARK)], -2)
	var sign: Control = _shrink(UiKit.glyph("person", 24, UiKit.MARK))
	sign.custom_minimum_size = Vector2(32, 32)
	return UiKit.line_button(UiKit.row([place, sign, UiKit.grow(words), UiKit.label(UiKit.commas(int(r["renown"])), 20, UiKit.TEXT, "mono")], 11), false, func() -> void:
		get_parent().add_child(FarBase.make(int(r["place"]), _called(r))), 60.0)


func _ranking() -> void:
	var rows: Array[Dictionary] = GameState.session.rankings()
	var pays: int = GameState.session.my_rank()
	_ask_who_is_here()
	if GameState.link != null:
		rows = PublicBoard.merged(rows, GameState.link.board)
	var me: int = 0
	for i: int in rows.size():
		if rows[i]["you"]:
			me = i
	var line: String = "You are at the top. They are all looking down the list for your name."
	if me > 0:
		line = "%s Renown behind %s." % [UiKit.commas(int(rows[me - 1]["renown"]) - int(rows[me]["renown"]) + 1), _called(rows[me - 1])]
	_week_floor()
	for m: Dictionary in KnownMasters.three(GameState.session.root):
		_content.add_child(_known(m))
	_content.add_child(UiKit.section("Lately", ""))
	for n: Dictionary in GameState.session.rival_news(4).slice(0, 6):
		var got: String = " %+d" % int(n["gained"]) if int(n["gained"]) != 0 else ""
		_content.add_child(UiKit.para("Day %d. %s %s%s" % [n["day"], n["name"], n["text"], got], 14, UiKit.GOLD if n.get("yours", false) else UiKit.SOFT))
	_content.add_child(UiKit.section("Everybody", "You are number %d" % int(rows[me]["rank"])))
	_content.add_child(UiKit.para("Renown comes from first clears. " + line, 15))
	if GameState.link != null:
		_content.add_child(UiKit.para(("Nobody else on this server has cleared a floor yet." if GameState.link.board.is_empty() else "%d play on this server. Press one to look at their base." % GameState.link.board_of)
			+ " They see your numbers and the name over your gate%s. Pay goes by your place among the Masters of the client: %d." % ["" if GameState.session.base_name != "" else ", once it has one", pays], 15, UiKit.FAINT))
	for i: int in rows.size():
		var r: Dictionary = rows[i]
		var you: bool = r["you"]
		var place: Label = UiKit.label(str(int(r["rank"])), 20, UiKit.GOLD if i < 3 else UiKit.SOFT, "mono")
		place.custom_minimum_size.x = 28
		place.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if r.has("real"):
			_content.add_child(_real(r, place))
			continue
		var arms: Control = RivalEmblem.make(int(r["emblem"]) + 8 * (str(r["name"]).hash() % 9973), 32) if not you else _shrink(UiKit.icon("eye", 26))
		if you:
			arms.custom_minimum_size = Vector2(32, 32)
		var guild: String = ", %s" % r["guild"] if str(r["guild"]) != "" else ""
		var words: VBoxContainer = UiKit.col([UiKit.named(r["name"], 17, UiKit.MARK if you else UiKit.TEXT, 15, "strong"),
			UiKit.para("%s%s. %s%s" % [r["doctrine"], guild, r["line"], _their_world(r["name"])] if not you else "%s. %s" % [_address(), str(HomeDimension.row(GameState.session.citadel.dimension).get("begin", ""))], 13, UiKit.FAINT)], -2)
		var card: PanelContainer = _rank_line(UiKit.row([place, arms, UiKit.grow(words), UiKit.label(UiKit.commas(int(r["renown"])), 20, UiKit.MARK if you else UiKit.TEXT, "mono")], 11), you)
		_content.add_child(card)


## One of the three you know: who they are, how they stand with you, and whom of yours they have.
func _known(m: Dictionary) -> Control:
	var s: GameSession = GameState.session
	var met: bool = (s.known.get(m["name"], {}) as Dictionary).has("met")
	var name_of: Label = UiKit.named(m["name"], 20, UiKit.TEXT, 15, "title")
	var manner: Label = UiKit.label(KnownMasters.manner(s, m["name"]) if met else "Has not written yet", 15, UiKit.MARK if met else UiKit.FAINT)
	# With larger text the two do not fit side by side without the name shrinking under the words about it
	var head: Control = UiKit.col([name_of, manner], -2) if UiKit.large else UiKit.row([name_of, manner], 8)
	var c: VBoxContainer = UiKit.col([head,
		UiKit.para("%s. %s" % [m["doctrine"], m["habit"]], 15)], 0)
	var yours: Array[String] = KnownMasters.has_of_yours(s, m["name"])
	if not yours.is_empty():
		c.add_child(UiKit.para("Took from you: %s" % ", ".join(yours), 15, UiKit.VIOLET))
	return UiKit.row([RivalEmblem.make(int(m["emblem"]) + 8 * (str(m["name"]).hash() % 9973), 48), UiKit.grow(c)], 12)


static func _rank_line(c: Control, you: bool) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = UiKit.box(Color(UiKit.MARK, 0.13 if you else 0.0), UiKit.MARK if you else UiKit.LINE, 0, 6.0, 0)
	s.border_width_left = 3 if you else 0
	s.border_width_bottom = 0 if you else 1
	p.add_theme_stylebox_override("panel", s)
	p.add_child(c)
	return p


func _log() -> void:
	var tint: Dictionary = {"bad": UiKit.RED, "good": UiKit.GREEN, "bond": UiKit.GOLD, "feud": UiKit.VIOLET}
	var notes: Array[Dictionary] = GameState.session.notes
	if notes.is_empty():
		_content.add_child(UiKit.para("Nothing has happened yet. Call somebody, give them work and let a day go by: what they do is written down here.", 15, UiKit.FAINT))
	if not Scenes.book(GameState.session).is_empty():
		_content.add_child(UiKit.button("The house book", "", func() -> void: HouseBook.read_on(self)))
	for i: int in range(notes.size() - 1, -1, -1):
		var when: Label = UiKit.label(notes[i]["at"], 15, UiKit.FAINT, "mono")
		when.custom_minimum_size.x = 100
		when.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_content.add_child(UiKit.row([when, UiKit.para(notes[i]["text"], 15, tint.get(notes[i]["tone"], UiKit.TEXT))], 10))
