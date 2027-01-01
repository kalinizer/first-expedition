extends "res://tests/cases/TestCase.gd"
## Somebody who has never seen this: one thing to press, one place to look at, and a way to say that something broke.


func title() -> String:
	return "The first minute of somebody new, and the report"


func run() -> void:
	var g: Node = suite.root.get_node("GameState")
	var old: String = g.slot
	var was: GameSession = g.session
	g.slot = "user://suite_newcomer_%d.sav" % OS.get_process_id()
	IronmanSerializer.erase(g.slot)
	g.session = null
	var main: Node = (load("res://Main.tscn") as PackedScene).instantiate()
	suite.root.add_child(main)
	for i: int in 3:
		await suite.process_frame
	var words: Array[String] = _seen(main)
	check(words.has("Begin") and not words.has("Register") and not words.has("Continue"), "one large way in, and no form in front of it", str(words))
	_find(main, "Choose a world").pressed.emit()
	words = _seen(main)
	check(words.has("Register") and words.has("Back") and not words.has("Begin"), "the seed and the odds are one press away", str(words))
	_find(main, "Back").pressed.emit()
	_find(main, "Begin").pressed.emit()
	for i: int in 3:
		await suite.process_frame
	var s: GameSession = g.session
	check(s != null and s.heroes.is_empty(), "and that press is enough to be in")
	check(main._daylight() >= 9.0 and s.clock.hour_of_day() == 6, "the first morning is shown bright, and the clock still says six")
	check(not main.hud._map.visible, "no rings with noughts in them yet")
	same(main.hud.pins._wanted, "plaza", "the plaza keeps its name while she talks about it")
	for i: int in 5:
		g.summon("normal")
	await suite.process_frame
	check(main.hud._map.visible and main.hud.pins._wanted == "", "with five people the map is there and the name may fade")
	g.wait_until_dawn()
	near(fmod(main._daylight(), 24.0), s.clock.smooth_hour(), "from the second day on the sky keeps the clock", 0.001)
	same(int(main._daylight() / 24.0), s.clock.day() - 1, "and knows which day it is, or every day would have the same weather")

	var path: String = Report.write(s)
	var zip: ZIPReader = ZIPReader.new()
	check(path != "" and zip.open(path) == OK, "a report is one zip", path)
	check(zip.get_files().has("what-happened.txt") and zip.get_files().has("account.sav"), "with the facts and the account in it", str(zip.get_files()))
	var facts: String = zip.read_file("what-happened.txt").get_string_from_utf8()
	check(facts.contains(str(s.root)) and facts.contains("build " + Report.build()), "which name the seed and the build", facts)
	var copy: String = "user://suite_newcomer_copy_%d.sav" % OS.get_process_id()
	var f: FileAccess = FileAccess.open(copy, FileAccess.WRITE)
	f.store_buffer(zip.read_file("account.sav"))
	f.close()
	var back: Dictionary = IronmanSerializer.newest(copy)
	check(back["status"] == IronmanSerializer.Status.OK and int(back["data"]["root"]) == s.root, "and the account in it opens again")
	zip.close()
	var home: String = OS.get_environment("HOME")
	check(home.length() < 4 or not Report.anonymous("at %s/x.gd" % home).contains(home), "whose computer it is stays out of the log")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	IronmanSerializer.erase(copy)
	main.queue_free()
	await suite.process_frame
	IronmanSerializer.erase(g.slot)
	g.slot = old
	g.session = was
	finished = true


func _buttons(under: Node) -> Array[Button]:
	var out: Array[Button] = []
	for b: Node in under.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree():
			out.append(b)
	return out


## What a button says, wherever in it the words are.
func _says(b: Button) -> String:
	if b.text != "":
		return b.text
	for l: Node in b.find_children("*", "Label", true, false):
		if (l as Label).text != "":
			return (l as Label).text
	return b.accessibility_name


func _seen(under: Node) -> Array[String]:
	var out: Array[String] = []
	for b: Button in _buttons(under):
		out.append(_says(b))
	return out


func _find(under: Node, words: String) -> Button:
	for b: Button in _buttons(under):
		if _says(b) == words:
			return b
	return null
