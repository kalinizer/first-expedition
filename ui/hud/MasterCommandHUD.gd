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
var _fairy: Label
var _fairy_card: PanelContainer
var _orb: FairyOrb
var _dawn: Button
var _levy: Button
var _decide: Button
var _fairy_left: float = 0.0
var _bottom: Array[Control] = []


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
	var seed_text: String = "%s, %s" % [Tables.word("settlement"), _rank()]
	bar.add_child(UiKit.row([
		UiKit.label(seed_text, 15, UiKit.SOFT, "strong"), _day, UiKit.spacer(),
		UiKit.row([UiKit.icon("gold", 16), _gold], 5), UiKit.row([UiKit.icon("gem", 16), _gems], 5),
		UiKit.row([UiKit.icon("ration", 16), _food], 5), UiKit.row([UiKit.icon("scrap", 16), _scrap], 5),
		UiKit.row([UiKit.icon("stone", 16), _stones], 5), _beds_card], 16))


func _rank() -> String:
	var s: GameSession = GameState.session
	return Tables.word("unmeasurable_label") if s != null and s.difficulty == "Unmeasurable" else s.difficulty if s != null else ""


func _left_dock() -> void:
	_orb = FairyOrb.new()
	_orb.position = Vector2(12, 50)
	add_child(_orb)
	_orb.pressed.connect(func() -> void: say(_advice()))
	_fairy = UiKit.para("", 15, UiKit.TEXT)
	_fairy.custom_minimum_size.x = 230
	_fairy_card = UiKit.card(_fairy, Color(UiKit.SLATE, 0.92), Color(UiKit.CYAN, 0.5), 10.0)
	_fairy_card.position = Vector2(72, 52)
	_fairy_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fairy_card.visible = false
	add_child(_fairy_card)
	var archive: Button = UiKit.button("Archive", "", func() -> void: open_requested.emit("archive"))
	archive.anchor_top = 1.0
	archive.anchor_bottom = 1.0
	archive.offset_left = 12
	archive.offset_top = -60
	archive.offset_bottom = -12
	add_child(archive)
	_bottom.append(archive)


func _thumb_cluster() -> void:
	var tower: Button = UiKit.button("Tower Expedition", "main", func() -> void: open_requested.emit("expedition"))
	tower.custom_minimum_size = Vector2(190, 64)
	tower.add_theme_font_size_override("font_size", 20)
	tower.add_theme_font_override("font", UiKit.font("title"))
	var plaza: Button = UiKit.button("Summoning Plaza", "", func() -> void: open_requested.emit("summon"))
	var build: Button = UiKit.button("Build", "", func() -> void: open_requested.emit("build"))
	_dawn = UiKit.button("Wait until dawn", "", func() -> void: open_requested.emit("dawn"))
	_levy = UiKit.button("Emergency levy", "gold", func() -> void: open_requested.emit("levy"))
	_decide = UiKit.button("They are waiting", "gold", func() -> void: open_requested.emit("decision"))
	var c: VBoxContainer = UiKit.col([UiKit.row([_levy, _decide], 8), UiKit.row([_dawn, build, plaza, tower], 8)], 8)
	(c.get_child(0) as HBoxContainer).alignment = BoxContainer.ALIGNMENT_END
	(c.get_child(1) as HBoxContainer).alignment = BoxContainer.ALIGNMENT_END
	for b: Button in [plaza, build, _dawn]:
		b.size_flags_vertical = Control.SIZE_SHRINK_END
	c.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN
	c.offset_right = -12
	c.offset_bottom = -12
	add_child(c)
	_bottom.append(c)


## While the dossier is open the bottom buttons step aside, so nothing is half covered.
func step_aside(on: bool) -> void:
	for c: Control in _bottom:
		c.visible = not on
	if on:
		_fairy_card.visible = false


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
	_beds.text = "%d/%d" % [s.heroes.size(), CitadelState.housing_cap()]
	_beds.add_theme_color_override("font_color", UiKit.RED if s.overcrowded() else UiKit.GOLD if s.beds_left() == 0 else UiKit.TEXT)
	_levy.visible = s.levy_available()
	_decide.visible = not s.decision.is_empty()


func _process(delta: float) -> void:
	if GameState.session != null:
		_day.text = GameState.session.clock.label()
	if _fairy_left > 0.0:
		_fairy_left -= delta
		if _fairy_left <= 0.0:
			_fairy_card.visible = false


func say(text: String, tone: String = "plain") -> void:
	_fairy.text = text
	_fairy_card.reset_size()
	_fairy_card.visible = true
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
	return "The Chieftain is down. That is as far as this Tower goes, for now."


static func best_untrained(s: GameSession) -> String:
	for h: HeroData in s.heroes:
		if h.station == "barracks" and h.persistent_injuries.is_empty():
			return h.given_name()
	return ""
