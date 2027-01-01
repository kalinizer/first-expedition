extends TestCase
## The credits page shows what docs/licenses.md says, and Godot's own licence texts.


func title() -> String:
	return "Credits follow the licences file, and Godot's own texts"


func run() -> void:
	_same_words()
	await _page()
	finished = true


func _same_words() -> void:
	var md: String = FileAccess.get_file_as_string("res://docs/licenses.md")
	check(md != "", "the licences file can be read from the source")
	var data: Dictionary = Tables.table("licenses")
	same(str(data.get("markdown", "")), md, "the packed credits are the licences file, word for word")
	check((data.get("blocks", []) as Array).size() > 8, "and they are laid out as parts")
	var shown: String = JSON.stringify(data["blocks"])
	check(shown.contains("Godot 4.8") and shown.contains("MakeHuman") and shown.contains("Poly Haven"), "the engine, the body and the surfaces are named")
	check(shown.contains("National Park Service"), "and the Service that asks to be credited")


func _words(n: Node, out: Array[String] = []) -> Array[String]:
	for c: Node in n.get_children():
		if c is Label or c is Button:
			out.append(str(c.get("text")))
		_words(c, out)
	return out


func _page() -> void:
	var settings: SettingsOverlay = SettingsOverlay.new()
	suite.root.add_child(settings)
	await suite.process_frame
	var credits: Array[Node] = settings.find_children("*", "Button", true, false).filter(func(n: Node) -> bool: return (n as Button).text == "Credits")
	same(credits.size(), 1, "Settings opens the credits")
	(credits[0] as Button).pressed.emit()
	await suite.process_frame
	var page: CreditsPage = null
	for c: Node in settings.get_children():
		if c is CreditsPage:
			page = c
	check(page != null, "and the page is there")
	if page == null:
		settings.queue_free()
		return
	var words: String = " | ".join(_words(page))
	check(words.contains("Godot 4.8") and words.contains("MakeHuman"), "the page shows the licences file")
	var licence: String = Engine.get_license_text().strip_edges()
	check(licence != "" and words.contains(licence.left(40)), "and Godot's own licence text")
	check(not Engine.get_copyright_info().is_empty() and words.contains(str(Engine.get_copyright_info()[0].get("name", "Godot"))), "with the copyright the engine reports")
	settings.queue_free()
	await suite.process_frame
