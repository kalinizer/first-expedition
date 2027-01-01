class_name EnemyReading extends RefCounted
## What an enemy can do, said in a few plain lines while a finger rests on them and time stands still.


static func words(u: CombatUnit) -> Array[String]:
	var table: Dictionary = Tables.table("enemy_words")
	var row: Dictionary = MonsterFactory.row(u.kind)
	var out: Array[String] = []
	var style: String = str(table["style"].get(u.style, ""))
	var way: String = str(table["way"].get(str(row.get("way", "")), ""))
	if style != "":
		out.append(style)
	if way != "":
		out.append(way)
	for key: String in table["has"]:
		if row.has(key):
			out.append(str(table["has"][key]))
	out = out.slice(0, int(table["most"]))
	out.append(str(table["hurt"][2 if u.ratio() < ArenaView.QUARTER else 1 if u.ratio() < 0.995 else 0]))
	return out


## right: on the right of the screen, away from the finger.
static func card(u: CombatUnit, right: bool) -> PanelContainer:
	var table: Dictionary = Tables.table("enemy_words")
	var rows: Array[Control] = [UiKit.label(u.label, 20, UiKit.TEXT, "title")]
	for line: String in words(u):
		rows.append(UiKit.label(line, 14, UiKit.TEXT))
	rows.append(UiKit.label(str(table["close"]), 12, UiKit.SOFT))
	var out: PanelContainer = UiKit.card(UiKit.col(rows, 4), Color(UiKit.SLATE, 0.95), UiKit.LINE, 12.0)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# At the top, on the other side from the finger: whoever is read stays in sight, and so do the faces and the orders
	out.set_anchors_preset(Control.PRESET_TOP_RIGHT if right else Control.PRESET_TOP_LEFT)
	out.grow_horizontal = Control.GROW_DIRECTION_BEGIN if right else Control.GROW_DIRECTION_END
	out.offset_right = -8 if right else 0
	out.offset_left = -8 if right else 8
	out.offset_top = 46
	return out
