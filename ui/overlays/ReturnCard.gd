class_name ReturnCard extends Sheet
## For whoever comes back after hours: three lines on what happened, the question they left with, and what to do first. One tap and
## the game goes on. See core/world/OpenEnds.gd.

signal wanted(goal: Dictionary)          # what they chose to see to first

var hours: int = 0


static func make(away: int) -> ReturnCard:
	var c: ReturnCard = ReturnCard.new()
	c.hours = away
	return c


func _ready() -> void:
	var s: GameSession = GameState.session
	setup("What happened while you were gone?", 0.6, 0.86, true, "again")
	var told: VBoxContainer = UiKit.col([], 8)
	body.add_child(UiKit.grow(UiKit.scroll(told)))
	(body.get_child(-1) as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	told.add_child(UiKit.para("%d hours went by here." % hours, 14, UiKit.FAINT))
	var lines: Array[String] = OpenEnds.meanwhile(s, hours)
	for line: String in lines:
		told.add_child(UiKit.para(line, 16, UiKit.TEXT))
	if lines.is_empty():
		told.add_child(UiKit.para("Nothing that you need to know. They worked, ate and slept.", 16, UiKit.TEXT))
	var left: String = OpenEnds.left_with(s)
	if left != "":
		told.add_child(UiKit.section("Still open"))
		told.add_child(UiKit.para(left, 17, UiKit.MARK))
	var first: Array[Dictionary] = OpenEnds.goals(s).slice(0, 2)
	body.add_child(UiKit.section("What first?"))
	for g: Dictionary in first:
		var b: Button = UiKit.line_button(UiKit.row([UiKit.glyph("tower" if int(g["floor"]) > 0 else "person", 20, UiKit.GOLD), UiKit.grow(UiKit.para(str(g["text"]), 15, UiKit.TEXT))], 10), false, func() -> void:
			wanted.emit(g)
			close(), 60.0)
		b.accessibility_name = str(g["text"])
		body.add_child(b)
	body.add_child(UiKit.button("Look around first", "main" if first.is_empty() else "", close))
