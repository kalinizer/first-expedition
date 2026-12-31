class_name SalinHud extends Control
## The words over a fight: a button for each, the one line about what came of it, and the marks over the shadows of SalinShadows.
## It only reads sim.mind["salin"] and calls GameState. What the marks mean is explained the first times, see _teach.

const MOST: int = 3
const TALL: float = 52.0
const GAP: float = 4.0
const LINE_SIZE: int = 20
const LESSONS: int = 2                    # how many shouts come with what the marks mean
const INK: Color = Color("14100f")
const PALE: Color = Color("fff6e0")

var hud: CombatHUD
var ask: Callable = SalinFight.words      # -> [{id, word}], the words there are
var _row: HBoxContainer
var _line: PanelContainer
var _said: Label
var _left: float = 0.0                    # seconds the line still stays
var _last: String = ""
var _why: String = ""
var _since: float = -1.0                  # when the word that is out was shouted
var _page: int = 0                        # which three of them
var _legend: PanelContainer
var _learned: float = 0.0                 # seconds what the marks mean still stays
static var _lessons: int = -1             # so far, on this device
var _showing: Array = []                  # what the buttons were made for
var _wait: float = 0.0
var _marks: Array[Dictionary] = []        # this frame's {at, how, text, rect}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row = UiKit.row([], int(GAP))
	add_child(_row)
	_said = UiKit.label("", LINE_SIZE, UiKit.MARK, "strong")
	_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_line = PanelContainer.new()
	_line.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.SLATE, 0.94), UiKit.LINE, 0, 12.0, 0))
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.visible = false
	_line.add_child(_said)
	add_child(_line)
	_legend = _what_marks_mean()
	add_child(_legend)
	_last = str(_fight().get("last", ""))        # said before this screen was there
	GameState.raid_ticked.connect(_on_tick)
	_ask()


func _fight() -> Dictionary:
	return (hud.sim.mind.get("salin", {}) as Dictionary).get("fight", {})


func _on_tick(s: CombatSimulator) -> void:
	if s != hud.sim:
		return
	for e: Dictionary in s.events:
		if e.get("t", "") == "salin_line":        # the same words a second time are news as well
			_last = ""


# ------------------------------------------------------------------ the buttons

## Whether anybody standing here has this word, however they came by it.
static func answered(sim: CombatSimulator, id: String) -> bool:
	for w: Dictionary in ((sim.mind["salin"] as Dictionary).get("fight", {}) as Dictionary).get("words", []):
		if w["id"] == id:
			return sim.living(0).any(func(u: CombatUnit) -> bool: return u.hero != null and (w["carriers"] as Dictionary).has(u.hero.hero_id))
	return false


## Three of the words there are: first those somebody here would answer, the dead ones last.
static func turned(sim: CombatSimulator, all: Array, page: int) -> Array:
	var sorted: Array = all.filter(func(w: Dictionary) -> bool: return answered(sim, w["id"])) + all.filter(func(w: Dictionary) -> bool: return not answered(sim, w["id"]))
	var pages: int = maxi(1, ceili(sorted.size() / float(MOST)))
	return sorted.slice(page % pages * MOST, (page % pages + 1) * MOST)


## Makes the buttons anew when anything about them has changed.
func _ask() -> void:
	var now: Array = []
	var all: Array = ask.call(hud.sim)
	var more: bool = all.size() > MOST
	for w: Dictionary in turned(hud.sim, all, _page):
		now.append([str(w["id"]), str(w["word"]), answered(hud.sim, w["id"]), Theft.knows(hud.sim, w["id"]), (_fight().get("now", {}) as Dictionary).get("id", "") == w["id"]])
	if [now, more] == _showing:
		return
	_showing = [now, more]
	for old: Node in _row.get_children():
		_row.remove_child(old)
		old.queue_free()
	for w: Array in now:
		_row.add_child(_button(w[0], w[1], w[2], w[4], MOST if more else now.size()))
		if w[3]:
			var b: Button = _small("Bluff", _shout.bind(w[0], true))
			b.accessibility_description = "Shout %s, and they do the opposite" % w[1]
			_row.add_child(b)
	if more:
		_row.add_child(_small("More", _turn_page))
	_row.reset_size()


func _small(word: String, does: Callable) -> Button:
	var b: Button = UiKit.button(word, "", does)
	b.custom_minimum_size = Vector2(52, 48)
	b.size_flags_vertical = Control.SIZE_SHRINK_END
	b.add_theme_stylebox_override("normal", UiKit.cut(Color(UiKit.SLATE, 0.86), UiKit.LINE, 6.0))
	return b


func _turn_page() -> void:
	_page += 1
	_ask()


func _button(id: String, word: String, known: bool, out: bool, of: int) -> Button:
	var b: Button = UiKit.button(word, "on" if known else "", _shout.bind(id, false))
	b.name = "Word_" + id
	b.add_theme_font_override("font", UiKit.font("title"))
	var most: float = 210.0 if of == 1 else 132.0 if of == 2 else 104.0
	var size_of: int = 26 if of == 1 else 24
	while size_of > 15 and UiKit.font("title").get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.pt(size_of)).x > most - 20.0:
		size_of -= 1
	b.add_theme_font_size_override("font_size", size_of)
	b.custom_minimum_size = Vector2(118.0 if of == 1 else 76.0, TALL)
	if out:                                   # it has just been shouted
		b.add_theme_stylebox_override("normal", UiKit.cut(UiKit.MARK, UiKit.MARK))
		b.add_theme_color_override("font_color", INK)
	else:
		b.add_theme_stylebox_override("normal", UiKit.cut(Color(UiKit.SLATE, 0.90 if known else 0.62), Color(UiKit.MARK, 0.85) if known else UiKit.LINE))
	if not known:                             # nobody would answer. It can still be shouted
		for c: String in ["font_color", "font_hover_color"]:
			b.add_theme_color_override(c, Color(UiKit.FAINT, 0.9))
	return b


func _shout(id: String, bluff: bool) -> void:
	var r: Dictionary = GameState.shout_word(id, bluff)
	if not r["ok"]:
		hud.flash_reason(r["reason"], 2.4)
	else:
		_last = ""                            # what an order says at once is gone from the events before the next tick
	_wait = 0.0


# ------------------------------------------------------------------ every frame

## What names and tags keep out of, in screen units. See CombatHUD.covered.
func covered() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c: Control in [_row, _line, _legend]:
		if c != null and c.is_visible_in_tree() and c.size.x > 1.0:
			out.append(c.get_global_rect())
	for m: Dictionary in _marks:
		out.append(Rect2((m["rect"] as Rect2).position + global_position, (m["rect"] as Rect2).size))
	return out


## How long a line has to stay to be read.
static func reading_time(text: String) -> float:
	return clampf(2.0 + text.length() * 0.065, 4.0, 9.0)


func _process(delta: float) -> void:
	var over: bool = hud.sim.outcome != ""
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.2
		_ask()
	# On top of the orders, on the same side, and gone while a list or a question stands there
	_row.visible = not over and hud._right.is_visible_in_tree() and hud._stances == null and hud._leaving == null and hud._question == null and _row.get_child_count() > 0
	_row.position = Vector2(hud._right.get_rect().end.x - _row.size.x, hud._right.position.y - TALL - GAP)
	_tell(delta)
	_place_marks()
	queue_redraw()


static func _wide(text: String, size_of: int) -> float:
	return UiKit.font("strong").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.pt(size_of)).x


func _tell(delta: float) -> void:
	var text: String = str(_fight().get("last", ""))
	var now: Dictionary = _fight().get("now", {})
	var why: String = str(now.get("why", ""))
	if not now.is_empty() and float(now.get("since", 0.0)) != _since:
		_since = float(now.get("since", 0.0))
		_teach()
	if not GameState.paused:
		_left -= delta
		_learned -= delta
	if why != _why:                           # what somebody has wrong is said while it can still be seen
		_why = why
		_news(why)
	if text != _last:
		_last = text
		_news(text)
	text = _said.text
	_line.visible = _left > 0.0 and hud._tray == null and hud._question == null
	if _line.visible:
		var room: Rect2 = Rect2(12.0, 0.0, hud._right.position.x - 24.0, hud._cards.position.y - 9.0)      # a card may stand 7 out of its row
		var wide: float = room.size.x - 26.0
		var size_of: int = LINE_SIZE
		var one: float = _wide(text, size_of)
		if one > wide:                        # two lines at most, or it hides the fight
			size_of = 17 if _wide(text, 17) < wide * 1.85 else 15
		var wraps: bool = _wide(text, size_of) > wide
		_said.add_theme_font_size_override("font_size", UiKit.pt(size_of))
		_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wraps else TextServer.AUTOWRAP_OFF
		_said.custom_minimum_size.x = wide if wraps else 0.0
		_line.reset_size()
		_line.position = Vector2(room.position.x + (room.size.x - _line.size.x) / 2.0, room.end.y - _line.size.y)
		_line.modulate.a = minf(1.0, _left * 3.0)
	_legend.visible = _learned > 0.0 and hud._tray == null and hud._question == null
	if _legend.visible:                       # over the line, when there is one
		_legend.position = Vector2(12.0, (_line.position.y if _line.visible else hud._cards.position.y - 9.0) - _legend.size.y - (4.0 if _line.visible else 0.0))
	if is_instance_valid(hud.view):           # the camera keeps feet out from under it
		hud.view.side_room = maxf(0.0, _row.size.x - 240.0) if _row.visible else 0.0
		hud.view.foot_room = (_line.size.y + 8.0 if _line.visible else 0.0) + (_legend.size.y + 4.0 if _legend.visible else 0.0)


## Something to read. The same words again, while they still stand there, only stay a little longer.
func _news(text: String) -> void:
	if text == "":
		return
	_left = maxf(_left, reading_time(text) * 0.5) if _left > 0.0 and text == _said.text else reading_time(text)
	_said.text = text


# ------------------------------------------------------------------ what the marks mean

func _what_marks_mean() -> PanelContainer:
	var row: HBoxContainer = UiKit.row([], 8)
	var words: Dictionary = Tables.table("salin_hud")["legend"]
	for how: String in words:
		var mark: Control = Control.new()
		mark.custom_minimum_size = Vector2(28, 26)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.draw.connect(func() -> void: badge(mark, Rect2(5, 4, 19, 15), how, ""))
		row.add_child(mark)
		row.add_child(UiKit.label(words[how], 17, UiKit.TEXT, "strong"))
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.SLATE, 0.94), UiKit.LINE, 0, 8.0, 0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.visible = false
	p.add_child(row)
	return p


## A word was shouted. How often this was explained is kept with the settings: it is about the player, not the account.
func _teach() -> void:
	var c: ConfigFile = ConfigFile.new()
	if _lessons < 0:
		c.load(Sound.settings_path)
		_lessons = int(c.get_value("salin", "lessons", 0))
	if _lessons >= LESSONS:
		return
	_lessons += 1
	_learned = 7.0
	c.load(Sound.settings_path)
	c.set_value("salin", "lessons", _lessons)
	c.save(Sound.settings_path)


# ------------------------------------------------------------------ the marks over the shadows

const HALF: Vector2 = Vector2(12, 11)

func _place_marks() -> void:
	_marks.clear()
	if not is_instance_valid(hud.view) or hud.view.salin == null or hud.view.camera == null:
		return
	var top: float = 82.0 if hud._boss.visible else 46.0          # below the bar, and below the hint while it is up
	if hud._hint.visible:
		top = hud._hint.get_rect().end.y + 3.0
	for s: Dictionary in SalinShadows.places(hud.sim):
		var at: Vector2 = hud.view.camera.unproject_position(ArenaView.to3(s["shown"], ArenaView.HEAD_TOP + 0.1)) - global_position
		var wide: Vector2 = HALF + Vector2(5.0 * (str(s["steps"]).length() - 1), 0)
		var r: Rect2 = Rect2(at - Vector2(wide.x, wide.y * 2.0 + 5.0), wide * 2.0)
		r.position.y = maxf(r.position.y, top)
		if _row.visible and _row.get_rect().grow(4.0).intersects(r):      # nor under the words
			r.position.x = _row.position.x - r.size.x - 5.0
		while _marks.any(func(m: Dictionary) -> bool: return (m["rect"] as Rect2).grow(3.0).intersects(r)):
			if r.position.y - 4.0 >= top:
				r.position.y -= 4.0
			else:                                 # no room above it, so beside it
				r.position.x -= 4.0
		_marks.append({"rect": r, "head": at, "how": s["how"], "text": s["steps"]})


func _draw() -> void:
	for m: Dictionary in _marks:              # one that had to step aside keeps a line to its figure
		var foot: Vector2 = Vector2((m["rect"] as Rect2).get_center().x, (m["rect"] as Rect2).end.y)
		if foot.distance_to(m["head"]) > 12.0:
			draw_line(foot, m["head"], INK, 5.0, true)
			draw_line(foot, m["head"], PALE, 2.0, true)
	for m: Dictionary in _marks:
		badge(self, m["rect"], m["how"], m["text"])


## did: a full block. heard: an empty speech bubble. saw: an empty eye. The shape says it, not the colour.
static func badge(c: CanvasItem, r: Rect2, how: String, text: String) -> void:
	var mid: Vector2 = r.get_center()
	var shape: PackedVector2Array = []
	match how:
		"heard":
			shape = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(mid.x + 1, r.end.y), Vector2(mid.x - 9, r.end.y + 9), Vector2(mid.x - 8, r.end.y), Vector2(r.position.x, r.end.y)])
		"saw":
			for i: int in 17:
				var k: float = i / 8.0
				shape.append(Vector2(lerpf(r.position.x - 6, r.end.x + 6, k if k <= 1.0 else 2.0 - k), mid.y + (-1.0 if k <= 1.0 else 1.0) * sin(k * PI if k <= 1.0 else (k - 1.0) * PI) * r.size.y * 0.58))
			shape.remove_at(16)
		_:
			shape = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var solid: bool = how == "did"
	var ring: PackedVector2Array = shape.duplicate()
	ring.append(shape[0])
	c.draw_polyline(ring, INK, 6.0, true)
	c.draw_colored_polygon(shape, PALE if solid else INK)
	c.draw_polyline(ring, PALE, 2.5, true)
	if text != "":
		var f: Font = UiKit.font("heavy")
		c.draw_string(f, Vector2(r.position.x, mid.y + 6.0), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 17, INK if solid else PALE)
