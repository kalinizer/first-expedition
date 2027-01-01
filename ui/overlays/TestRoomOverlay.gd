class_name TestRoomOverlay extends Sheet
## A side room that asks something of the people. Left what it asks and who does it, right who there is, each with their own number for the
## role that is being filled.

var picked: Array[String] = []
var _role: int = 0
var _cols: HBoxContainer
var _said: String = ""


func _ready() -> void:
	setup("Who goes into the side room?", 1.0, 1.0, true, "door")
	_cols = UiKit.row([], 16)
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_cols)
	_refresh()


func _refresh() -> void:
	var s: GameSession = GameState.session
	UiKit.clear(_cols)
	if TestRooms.open(s).is_empty():
		_cols.add_child(UiKit.para("The door is shut.", 17))
		return
	picked.resize(TestRooms.roles(s).size())
	_cols.add_child(UiKit.grow(_room(s)))
	_cols.add_child(UiKit.hairline(true))
	_cols.add_child(UiKit.grow(_people(s)))


func _going(s: GameSession) -> Array:
	return picked.map(func(id: String) -> HeroData: return s.hero(id))


func _room(s: GameSession) -> Control:
	var row: Dictionary = TestRooms.row(s)
	var c: VBoxContainer = UiKit.col([UiKit.fit(str(row["name"]), 30, UiKit.TEXT, "title"), UiKit.para(str(row["asks"]), 15)], 8)
	for i: int in TestRooms.roles(s).size():
		var h: HeroData = s.hero(picked[i])
		c.add_child(UiKit.button("%s: %s" % [TestRooms.roles(s)[i]["does"], h.given_name() if h != null else "nobody yet"], "on" if i == _role else "", func() -> void:
			_role = i
			_refresh(), "person"))
	var all: bool = not picked.has("")
	if all:
		var odds: int = TestRooms.chance(s, _going(s), true)
		c.add_child(UiKit.section("What speaks for it", "%d%%" % odds))
		c.add_child(UiKit.para("%d%% to begin with" % int(row["base"]), 13, UiKit.SOFT))
		for line: String in TestRooms.lines(s, _going(s)):
			c.add_child(UiKit.para(line, 13, UiKit.SOFT))
	var pays: HFlowContainer = HFlowContainer.new()
	pays.add_theme_constant_override("h_separation", 14)
	var prize: Dictionary = TestRooms.prize(s)
	for k: String in prize:
		pays.add_child(UiKit.cost({"gems": "gem", "stones": "stone", "scrap": "scrap", "rations": "ration", "gold": "gold"}[k], UiKit.commas(int(prize[k]))))
	c.add_child(UiKit.section("What lies in there"))
	c.add_child(pays)
	c.add_child(UiKit.para(str(TestRooms.table()["risk"]), 13, UiKit.SOFT))
	if _said != "":
		c.add_child(UiKit.para(_said, 15, UiKit.RED))
	var go: Button = UiKit.button("Send them in", "main", _enter, "next")
	go.disabled = not all
	go.custom_minimum_size.y = 54
	return UiKit.col([UiKit.scroll(c), go], 8)


func _people(s: GameSession) -> Control:
	var list: VBoxContainer = UiKit.col([], 0)
	for h: HeroData in s.heroes:
		var why: String = TestRooms.objection(s, h.hero_id)
		var own: Array[Dictionary] = TestRooms.parts(s, h, _role).filter(func(p: Dictionary) -> bool: return not bool(p["hidden"]))
		var sum: int = 0
		for p: Dictionary in own:
			sum += int(p["n"])
		var about: String = why if why != "" else "%+d" % sum if h.trait_known else "%+d, as far as you know" % sum
		var b: Button = PersonRow.make(h, picked.has(h.hero_id), _pick.bind(h.hero_id), about, UiKit.RED if why != "" or sum < 0 else UiKit.GREEN if sum > 0 else UiKit.FAINT)
		b.disabled = why != ""
		list.add_child(b)
	return UiKit.col([UiKit.section(str(TestRooms.roles(s)[_role]["does"])), UiKit.scroll(list)], 6)


## Into the role that is being filled, and on to the next empty one.
func _pick(id: String) -> void:
	if picked.has(id):
		picked[picked.find(id)] = ""
	picked[_role] = id
	_said = ""
	if picked.has(""):
		_role = picked.find("")
	_refresh()


func _enter() -> void:
	var r: Dictionary = GameState.enter_test_room(picked)
	if not r["ok"]:
		_said = str(r["reason"]) + "."
		_refresh()
		return
	UiKit.clear(_cols)
	var c: VBoxContainer = UiKit.col([UiKit.label("Done" if r["held"] else "Not this time", 40, UiKit.GOLD if r["held"] else UiKit.RED, "title"), UiKit.para(str(r["text"]), 17)], 10)
	if str(r["because"]) != "":
		c.add_child(UiKit.para(str(r["because"]), 15, UiKit.SOFT))
	c.add_child(UiKit.label("It stood at %d%%" % int(r["odds"]), 15, UiKit.SOFT, "mono"))
	c.add_child(UiKit.button("Go back", "main", close, "back"))
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	_cols.add_child(UiKit.grow(c))
