class_name ShopTray extends PanelContainer
## The Combat Shop, in the middle of a fight. It takes the place of the squad cards while it is open.
## The first press reads an item, the second buys it, because Gems are hard to come by. What has to
## land somewhere is placed by a tap or a drag on the ground.

signal bought(item: Dictionary)
signal placing(item: Dictionary)
signal closed

var _picked: String = ""
var _line: Label
var _gems: Label
var _grid: GridContainer


func _ready() -> void:
	theme = UiKit.theme()
	add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.SLATE, 0.96), UiKit.MARK, 0, 12.0))
	_line = UiKit.fit("", 15, UiKit.TEXT)
	_gems = UiKit.label("", 20, UiKit.TEXT, "mono")
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	add_child(UiKit.col([UiKit.row([UiKit.glyph("drop", 20, UiKit.BLUE), _line, UiKit.icon("gem", 16), _gems], 9), _grid], 6))
	refresh()


func refresh() -> void:
	var s: GameSession = GameState.session
	_gems.text = UiKit.commas(s.citadel.gems)
	UiKit.clear(_grid)
	var words: String = "Tap once to read, twice to buy."
	for item: Dictionary in s.combat_shop():
		var why: String = problem(s, item)
		var chosen: bool = _picked == str(item["id"])
		if chosen:
			words = "%s %s." % [item["text"], why if why != "" else "You choose where it lands" if bool(item["needs_target"]) else "It reaches everyone"]
		_grid.add_child(_cell(item, why, chosen))
	var shut: Button = UiKit.button("Close", "", func() -> void: closed.emit(), "close")
	shut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_child(shut)
	_line.text = words


static func price(item: Dictionary) -> int:
	return int(item.get("price", item["gems"]))


## "" when it can be bought right now.
static func problem(s: GameSession, item: Dictionary) -> String:
	if s.raid != null and s.raid.bought.has(str(item["id"])):
		return "Already used in this raid"
	if item.get("empty", false):
		return "None on the shelf. The Workshop makes them"
	if s.citadel.gems < price(item):
		return "Needs %d Gems" % price(item)
	return ""


func _cell(item: Dictionary, why: String, chosen: bool) -> Button:
	var b: Button = UiKit.button("", "on" if chosen and why == "" else "", func() -> void: _press(item, why))
	b.custom_minimum_size = Vector2(120, 50)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var used: bool = why.begins_with("Already")
	var name_text: String = str(item["name"]).trim_prefix("Skill book: ")
	var below: String = "used" if used else "none left" if item.get("empty", false) else "in stock" if price(item) == 0 else str(price(item))
	var second: HBoxContainer = UiKit.row([UiKit.label(below, 15, UiKit.FAINT if used else UiKit.TEXT if why == "" else UiKit.RED, "mono")], 4)
	if not used and price(item) > 0:
		second.add_child(UiKit.icon("gem", 12))
		second.move_child(second.get_child(1), 0)
	if chosen and why == "":
		second.add_child(UiKit.label("tap again", 13, UiKit.MARK))
	var known: Dictionary = {"potion": "flare", "weapon": "hammer", "wood": "tower"}
	UiKit.face_line(b, UiKit.icon(safe_icon(str(item["icon"]), known.get(item["icon"], "star")), 30), UiKit.col([UiKit.fit(name_text, 15, UiKit.TEXT if why == "" else UiKit.FAINT, "strong"), second], 0))
	(b.get_child(0).get_child(0) as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


static var _icons: Dictionary = {}
## The icon sheet grows with other work. Until a picture exists, a plain one stands in for it.
static func safe_icon(id: String, instead: String) -> String:
	if _icons.is_empty():
		_icons = JSON.parse_string(FileAccess.get_file_as_string("res://assets/icons.json"))
	return id if _icons.has(id) else instead


func _press(item: Dictionary, why: String) -> void:
	if _picked != str(item["id"]):
		_picked = str(item["id"])
		refresh()
		return
	if why != "":
		return
	_picked = ""
	if bool(item["needs_target"]):
		placing.emit(item)
	else:
		bought.emit(item)
