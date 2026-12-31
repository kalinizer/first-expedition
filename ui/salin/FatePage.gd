class_name FatePage extends Control
## "Was it my order?" The last fight is counted again in the background, with the order and without it. No fight is shown:
## one mark for each, and one sentence when all are there.

const SLICE: float = 4.0                 # milliseconds of each frame

var work: Fate.Work
var _rows: Array[Tally] = []
var _said: Label


static func make(of: Fate.Work) -> FatePage:
	var p: FatePage = FatePage.new()
	p.work = of
	return p


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiKit.theme()
	var text: Dictionary = Fate.table()["text"]
	var soft: Color = Color("6b5548")
	var s: int = roundi(work.ago)
	var before: String = text["moment"] if s < 1 else text["second"] if s == 1 else str(text["seconds"]).format({"n": s})
	var page: VBoxContainer = UiKit.col([
		UiKit.label(text["ask"], 30, UiKit.SEPIA, "title"),
		UiKit.para(str(text["what"]).format({"order": work.order, "seconds": before, "name": work.given}), 17, soft)], 4)
	page.add_child(UiKit.pad(Control.new(), 0, 6, 0, 0))
	for arm: String in ["with", "without"]:
		var name_of: Label = UiKit.label(text[arm], 17, UiKit.SEPIA, "strong")
		name_of.custom_minimum_size.x = 96
		var marks: Tally = Tally.new()
		marks.work = work
		marks.arm = arm
		_rows.append(marks)
		page.add_child(UiKit.row([name_of, UiKit.grow(marks)], 10))
	page.add_child(UiKit.para(str(text["legend"]).format({"n": work.of, "name": work.given}), 15, soft))
	_said = UiKit.para("", 20, UiKit.SEPIA)
	_said.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var shut: Button = LostPage._pen("Close", close)
	shut.custom_minimum_size = Vector2(120, UiKit.TOUCH)
	page.add_child(UiKit.grow(UiKit.row([UiKit.grow(_said), shut], 16)))
	page.get_child(-1).size_flags_vertical = Control.SIZE_EXPAND_FILL
	shut.size_flags_vertical = Control.SIZE_SHRINK_END
	var all: MarginContainer = UiKit.pad(page, 44, 26, 48, 24)
	all.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(all)
	_say()
	UiKit.fade_in(self, 0.3)


func close() -> void:
	queue_free()


func _process(_delta: float) -> void:
	if work.done:
		set_process(false)
		return
	work.step(SLICE)
	for m: Tally in _rows:
		m.queue_redraw()
	if work.done:
		_say()
		UiKit.fade_in(_said, 0.6)


func _say() -> void:
	_said.text = work.sentence()
	_said.add_theme_color_override("font_color", UiKit.SEPIA if work.done else Color("6b5548"))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiKit.PAPER)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-12), Color(UiKit.SEPIA, 0.28), false, 1.0)


## One row: a full mark for a run in which they died, an open one for a run in which they lived, a dot for one still to come.
class Tally extends Control:
	var work: Fate.Work
	var arm: String


	func _init() -> void:
		custom_minimum_size = Vector2(240, 30)


	func _draw() -> void:
		var over: Array = work.marks[arm]
		var count: String = "%d" % over.count(true)
		var font: Font = UiKit.font("title")
		var pitch: float = floorf((size.x - 44.0) / work.of)
		var wide: float = maxf(3.0, pitch - 4.0)
		for i: int in work.of:
			var r: Rect2 = Rect2(i * pitch, 5, wide, size.y - 10)
			if i >= over.size():
				draw_rect(Rect2(i * pitch + wide / 2.0 - 1.0, size.y / 2.0 - 1.0, 2, 2), Color(UiKit.SEPIA, 0.4))
			elif over[i]:
				draw_rect(r, UiKit.SEPIA)
			else:
				draw_rect(r.grow(-0.75), Color(UiKit.SEPIA, 0.7), false, 1.5)
		draw_string(font, Vector2(work.of * pitch + 6.0, size.y / 2.0 + 8.0), count, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.pt(22), UiKit.SEPIA)
