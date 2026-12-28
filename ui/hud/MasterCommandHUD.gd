class_name MasterCommandHUD extends Control
## The base screen's frame: a thin bar on top, the fairy on the left, three big buttons by the thumb.

signal open_requested(screen: String)

const STATIONS_NOTE: float = 7.0

var _day: Label
var _gold: Label
var _gems: Label
var _food: Label
var _scrap: Label
var _stones: Label
var _beds: Label
var _beds_card: PanelContainer
var _place: Label
var _place_card: PanelContainer
var _seal: Control
var _goal: Label
var _goal_card: PanelContainer
var _archive: Button
var _build: Button
var _tower: Button
var _plaza: Button
var _cluster: Control
var _aside: bool = false
var _listen: bool = true           # something changed since the fairy last looked for news
var _fairy: Label
var _fairy_card: PanelContainer
var _orb: FairyOrb
var _dawn: Button
var _levy: Button
var _decide: Button
var _fairy_left: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	_top_bar()
	_left_dock()
	_thumb_cluster()
	EventBus.state_changed.connect(refresh)
	EventBus.lobby_note.connect(_on_note)
	refresh()


## Left: who you are, which world, what time it is. Right: what you own, how full it is, where you stand.
func _top_bar() -> void:
	var bar: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = UiKit.box(Color(UiKit.SLATE, 0.90), UiKit.LINE, 0, 12.0)
	s.set_border_width_all(0)
	s.border_width_bottom = 1
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	bar.add_theme_stylebox_override("panel", s)
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.custom_minimum_size.y = 36
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	_day = UiKit.label("", 14, UiKit.CYAN, "mono")
	_gold = UiKit.label("", 14, UiKit.TEXT, "mono")
	_gems = UiKit.label("", 14, UiKit.TEXT, "mono")
	_food = UiKit.label("", 14, UiKit.TEXT, "mono")
	_scrap = UiKit.label("", 14, UiKit.TEXT, "mono")
	_stones = UiKit.label("", 14, UiKit.TEXT, "mono")
	_beds = UiKit.label("", 14, UiKit.TEXT, "mono")
	_beds_card = UiKit.card(UiKit.row([UiKit.icon("bed", 16), _beds], 5), UiKit.RAISED, UiKit.LINE, 6.0)
	_beds_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place = UiKit.label("", 14, UiKit.GOLD, "mono")
	_place_card = UiKit.card(UiKit.row([UiKit.icon("rank", 16), _place], 4), UiKit.RAISED, UiKit.LINE, 6.0)
	_place_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hard: Color = {"Hardcore": UiKit.GOLD, "Unmeasurable": UiKit.RED}.get(GameState.session.difficulty if GameState.session != null else "", UiKit.FAINT)
	_seal = UiKit.row([UiKit.label("%s #%04d" % [Tables.word("settlement"), int(GameState.session.home["dimension"]) if GameState.session != null else 0], 15, UiKit.TEXT, "strong"),
		UiKit.label(_rank(), 14, hard, "strong")], 7)
	bar.add_child(UiKit.row([_seal, _day, UiKit.spacer(),
		UiKit.row([UiKit.icon("gold", 16), _gold], 5), UiKit.row([UiKit.icon("gem", 16), _gems], 5),
		UiKit.row([UiKit.icon("ration", 16), _food], 5), UiKit.row([UiKit.icon("scrap", 16), _scrap], 5),
		UiKit.row([UiKit.icon("stone", 16), _stones], 5), UiKit.row([_beds_card, _place_card], 6)], 13))
	# The words are thinner than a fingertip, so the part that takes the touch hangs below the bar
	_hot(_seal, func() -> void: open_requested.emit("home"))
	_hot(_place_card, func() -> void: open_requested.emit("ranking"))


func _hot(over: Control, on_press: Callable) -> void:
	var b: Button = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.pressed.connect(on_press)
	add_child(b)
	var fit: Callable = func() -> void:
		var wide: float = maxf(over.size.x + 8.0, UiKit.TOUCH)
		b.size = Vector2(wide, UiKit.TOUCH)
		b.position = Vector2(clampf(over.global_position.x - global_position.x + over.size.x / 2.0 - wide / 2.0, 0.0, maxf(0.0, size.x - wide)), 0)
		b.visible = over.is_visible_in_tree()
	over.resized.connect(fit)
	over.item_rect_changed.connect(fit)
	over.visibility_changed.connect(fit)
	resized.connect(fit)
	fit.call_deferred()


func _rank() -> String:
	var s: GameSession = GameState.session
	return "??? " + Tables.word("unmeasurable_label") if s != null and s.difficulty == "Unmeasurable" else s.difficulty if s != null else ""


func _left_dock() -> void:
	_orb = FairyOrb.new()
	_orb.position = Vector2(12, 50)
	add_child(_orb)
	_orb.pressed.connect(func() -> void: say(_advice()))
	_fairy = UiKit.para("", 15, UiKit.TEXT)
	_fairy.custom_minimum_size.x = 290
	_fairy_card = UiKit.card(_fairy, Color(UiKit.SLATE, 0.92), Color(UiKit.CYAN, 0.5), 10.0)
	_fairy_card.position = Vector2(72, 52)
	_fairy_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fairy_card.visible = false
	add_child(_fairy_card)
	_goal = UiKit.label("", 15, UiKit.TEXT)
	var goal_box: StyleBoxFlat = UiKit.box(Color(UiKit.SLATE, 0.80), UiKit.CYAN, 0, 9.0, 0)
	goal_box.border_width_left = 2
	_goal_card = PanelContainer.new()
	_goal_card.add_theme_stylebox_override("panel", goal_box)
	_goal_card.add_child(UiKit.row([UiKit.label("Next", 14, UiKit.CYAN, "strong"), _goal], 8))
	_goal_card.position = Vector2(72, 60)
	_goal_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_card.visible = false
	add_child(_goal_card)
	var archive: Button = UiKit.button("Archive", "", func() -> void: open_requested.emit("archive"))
	archive.anchor_top = 1.0
	archive.anchor_bottom = 1.0
	archive.offset_left = 12
	archive.offset_top = -60
	archive.offset_bottom = -12
	add_child(archive)
	_archive = archive


func _thumb_cluster() -> void:
	_tower = UiKit.button("Tower Expedition", "main", func() -> void: open_requested.emit("expedition"))
	_tower.custom_minimum_size = Vector2(190, 64)
	_tower.add_theme_font_size_override("font_size", 20)
	_tower.add_theme_font_override("font", UiKit.font("title"))
	_plaza = UiKit.button("Summoning Plaza", "", func() -> void: open_requested.emit("summon"))
	_build = UiKit.button("Build", "", func() -> void: open_requested.emit("build"))
	_dawn = UiKit.button("Wait until dawn", "", func() -> void: open_requested.emit("dawn"))
	_levy = UiKit.button("Emergency levy", "gold", func() -> void: open_requested.emit("levy"))
	_decide = UiKit.button("They are waiting", "gold", func() -> void: open_requested.emit("decision"))
	var c: VBoxContainer = UiKit.col([UiKit.row([_levy, _decide], 8), UiKit.row([_dawn, _build, _plaza, _tower], 8)], 8)
	(c.get_child(0) as HBoxContainer).alignment = BoxContainer.ALIGNMENT_END
	(c.get_child(1) as HBoxContainer).alignment = BoxContainer.ALIGNMENT_END
	for b: Button in [_plaza, _build, _dawn]:
		b.size_flags_vertical = Control.SIZE_SHRINK_END
	c.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN
	c.offset_right = -12
	c.offset_bottom = -12
	add_child(c)
	_cluster = c


## While the dossier is open the bottom buttons step aside, so nothing is half covered.
func step_aside(on: bool) -> void:
	_aside = on
	_cluster.visible = not on
	if on:
		_fairy_card.visible = false
	refresh()


func refresh() -> void:
	var s: GameSession = GameState.session
	if s == null or _gold == null:
		return
	_gold.text = UiKit.commas(s.citadel.gold)
	_gems.text = UiKit.commas(s.citadel.gems)
	_food.text = str(int(s.citadel.rations))
	_food.add_theme_color_override("font_color", UiKit.RED if s.citadel.rations < s.heroes.size() else UiKit.TEXT)
	_scrap.text = str(s.citadel.scrap)
	_stones.text = str(s.citadel.stones)
	_beds.text = "%d/%d" % [s.heroes.size(), s.citadel.housing_cap()]
	_beds.add_theme_color_override("font_color", UiKit.RED if s.overcrowded() else UiKit.GOLD if s.beds_left() == 0 else UiKit.TEXT)
	_levy.visible = s.levy_available()
	_decide.visible = not s.decision.is_empty()
	# On the first day there is one thing to press, and then two. The rest arrives with something to use it on
	var started: bool = Onboarding.been_up(s) or s.heroes.size() >= 5
	_tower.visible = started or not s.heroes.is_empty()
	_build.visible = started
	_dawn.visible = started
	_archive.visible = started and not _aside
	_place_card.visible = Onboarding.revealed(s, "ranking")
	if _place_card.visible:
		for row: Dictionary in s.rankings():
			if row["you"]:
				_place.text = "#%d" % int(row["rank"])
	_listen = true
	_goal.text = Onboarding.goal(s)
	_goal_card.reset_size()
	_show_goal()


func _show_goal() -> void:
	_goal_card.visible = _goal.text != "" and not _fairy_card.visible and not _aside


func _process(delta: float) -> void:
	if GameState.session != null:
		_day.text = GameState.session.clock.label()
	if _fairy_left > 0.0:
		_fairy_left -= delta
		if _fairy_left <= 0.0:
			_fairy_card.visible = false
			_show_goal()
	elif _listen and not _aside and is_visible_in_tree() and GameState.session != null and GameState.session.busy() == "":
		_listen = false
		var news: String = Onboarding.next_news(GameState.session)      # one new thing at a time, once she has finished speaking
		if news != "":
			say(news, "good")
			_listen = true


func say(text: String, tone: String = "plain") -> void:
	_fairy.text = text
	_fairy_card.reset_size()
	_fairy_card.visible = true
	_goal_card.visible = false
	_fairy_left = 4.0 + text.length() * 0.045
	_orb.alert(tone)


func _on_note(text: String, tone: String) -> void:
	say(text, tone)


## One useful thing, chosen from what is actually true right now.
func _advice() -> String:
	var s: GameSession = GameState.session
	if s.heroes.is_empty():
		return "The beds are empty, Master. The plaza is lit. Try the Normal banner; it is what we can afford."
	if not s.decision.is_empty():
		return "They are waiting for you to say something about the last expedition."
	if s.citadel.rations < s.heroes.size() * 1.5:
		return "We have about a day of food. Hold someone and drop them on the Mess Hall."
	if s.heroes.size() < 5 and s.citadel.gold >= 1000:
		return "Five go up the Tower together. We have %d." % s.heroes.size()
	for h: HeroData in s.heroes:
		if h.stress >= 80.0:
			return "%s has stopped sleeping. I would leave them home." % h.given_name()
	for h: HeroData in s.heroes:
		if PromotionEngine.problem(h, s.citadel.stones) == "":
			return "%s has gone as far as they can like this. The Chamber would take them. I am only reporting." % h.given_name()
	if best_untrained(s) != "":
		return "%s is idle. Hold them, then drop them on the Training Yard." % best_untrained(s)
	if s.floors_cleared == 0:
		return "Floor 1 is goblins. Mostly. Drag from your people to where you want them, and tap the ground for a flare."
	if s.floors_cleared < 3:
		return "Floor %d is open. Two patrols first would not hurt anyone. Well." % (s.floors_cleared + 1)
	for id: String in ["tactics", "arena", "altar", "workshop", "quarters", "gifts"]:
		if not s.citadel.built(id) and s.citadel.gold >= s.citadel.upgrade_cost(id):
			return "We have the gold for the %s. It is in Build, if you want it." % CitadelState.rows()[id]["name"]
	return str(s.home["fairy_lines"]["idle"])


static func best_untrained(s: GameSession) -> String:
	for h: HeroData in s.heroes:
		if h.station == "barracks" and h.persistent_injuries.is_empty():
			return h.given_name()
	return ""
