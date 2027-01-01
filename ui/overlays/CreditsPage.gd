class_name CreditsPage extends Sheet
## What the game is made of, and under which licence. The words come from data/licenses.json, which is
## written from docs/licenses.md. Godot's own texts are asked of the engine, so they stay the ones it ships.


func _ready() -> void:
	setup("Who made this?", 0.86, 0.90, true, "log")
	var list: VBoxContainer = UiKit.col([], 8)
	for block: Dictionary in table()["blocks"]:
		match str(block["kind"]):
			"head":
				var level: int = int(block["level"])
				if level <= 1:
					list.add_child(UiKit.label(str(block["text"]), 20, UiKit.TEXT, "title"))
				else:
					list.add_child(UiKit.pad(UiKit.section(str(block["text"])), 0, 6, 0, 0))
			"para":
				list.add_child(UiKit.para(str(block["text"]), 15, UiKit.TEXT))
			"table":
				_table(list, block)
	list.add_child(UiKit.pad(UiKit.section("Godot"), 0, 8, 0, 0))
	list.add_child(UiKit.para("The engine this game is built with. Its own licence texts follow.", 15, UiKit.TEXT))
	for row: Dictionary in Engine.get_copyright_info():
		list.add_child(UiKit.para(str(row.get("name", "")), 15, UiKit.MARK))
		for part: Dictionary in row.get("parts", []):
			var who: String = ", ".join(part.get("copyright", PackedStringArray()))
			var licence: String = str(part.get("license", ""))
			if who != "" or licence != "":
				list.add_child(UiKit.para("%s%s%s" % [who, " · " if who != "" and licence != "" else "", licence], 13, UiKit.SOFT))
	list.add_child(UiKit.para(Engine.get_license_text().strip_edges(), 13, UiKit.FAINT))
	var extras: Dictionary = Engine.get_license_info()
	for key: String in extras:
		list.add_child(UiKit.pad(UiKit.section(key), 0, 6, 0, 0))
		list.add_child(UiKit.para(str(extras[key]).strip_edges(), 13, UiKit.FAINT))
	body.add_child(UiKit.scroll(UiKit.pad(list, 0, 0, 8, 0)))


static func table() -> Dictionary:
	return Tables.table("licenses")


func _table(list: VBoxContainer, block: Dictionary) -> void:
	var head: Array = block["head"]
	for row: Array in block["rows"]:
		var bits: PackedStringArray = PackedStringArray()
		for i: int in row.size():
			var cell: String = str(row[i])
			if cell == "":
				continue
			if i < head.size() and str(head[i]) != "":
				bits.append("%s: %s" % [head[i], cell])
			else:
				bits.append(cell)
		if not bits.is_empty():
			list.add_child(UiKit.para(" · ".join(bits), 15, UiKit.SOFT))
