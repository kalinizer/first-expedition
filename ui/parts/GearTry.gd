class_name GearTry extends Sheet
## Somebody as they stand, and the same one with what hangs on the rack. Looking gives nothing away: only the button does.

signal given

var _h: HeroData
var _item: Dictionary
var _worn: bool = false
var _give: Callable
var _two: Array[TurnedHero] = []


## give: a command that answers {ok, reason}.
static func of(h: HeroData, item: Dictionary, worn: bool, give: Callable) -> GearTry:
	var g: GearTry = GearTry.new()
	g._h = h
	g._item = item
	g._worn = worn
	g._give = give
	return g


## A copy of somebody with the thing on. The one who lives here is not touched.
static func dressed(h: HeroData, item: Dictionary, worn: bool) -> HeroData:
	var c: HeroData = HeroData.new()
	for p: Dictionary in h.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var v: Variant = h.get(p["name"])
			c.set(p["name"], v.duplicate(true) if v is Dictionary or v is Array else v)
	if worn:
		c.armour = item.duplicate(true)
		c.visual["body"] = "body_" + str(Tables.table("heroes")["armours"][item["kind"]]["body"])
	else:
		c.weapon = item.duplicate(true)
		c.equipped_weapon_durability = float(item.get("durability", 100.0))
		c.visual["main"] = "main_" + str(item["look"])
		c.visual["off"] = c.off_hand(str(item.get("off", "off_kite" if c.star_rank >= 2 else "off_round")))
	return c


func _ready() -> void:
	setup("How does %s look with the %s?" % [_h.given_name(), _item["name"]], 0.62, 0.94)
	var then: HeroData = dressed(_h, _item, _worn)
	var pair: HBoxContainer = UiKit.row([_side(_h, "Now"), _side(then, "With it")], 14)
	pair.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pair.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:       # both turn together
			for t: TurnedHero in _two:
				t.turn(e.relative.x))
	body.add_child(pair)
	var said: Label = UiKit.para("", 15, UiKit.RED)
	said.visible = false
	body.add_child(said)
	if hides(_h, then):
		body.add_child(UiKit.para("It goes under what they wear, so nobody will see it. It turns blows away all the same." if _worn else "It looks the same in the hand. It is not.", 15, UiKit.SOFT))
	body.add_child(UiKit.row([UiKit.grow(UiKit.button("Leave it on the rack", "", close)), UiKit.grow(UiKit.button("Give it to %s" % _h.given_name(), "main", func() -> void:
		var r: Dictionary = _give.call()
		if not r["ok"]:
			said.text = str(r["reason"]) + "."
			said.visible = true
			return
		given.emit()
		close()))], 8))


static func _seen(h: HeroData) -> Array:
	var look: PackedByteArray = StarLook.of(h.visual, h.star_rank)
	return [StarLook.pieces(look), Worn.pieces(look)]


## Nothing of it can be seen on them: clothes from home are whole and cover most of what is worn under them.
static func hides(now: HeroData, then: HeroData) -> bool:
	return str([_seen(now), now.visual.get("main", ""), now.visual.get("off", "")]) == str([_seen(then), then.visual.get("main", ""), then.visual.get("off", "")])


func _side(h: HeroData, head: String) -> Control:
	var stand: Control = Control.new()
	stand.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if TurnedHero.can(h):
		var t: TurnedHero = TurnedHero.of(h, false)
		t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stand.add_child(t)
		_two.append(t)
	var g: Dictionary = h.armour if _worn else h.weapon
	var words: Array = [UiKit.label(head, 15, UiKit.MARK, "title"), stand, UiKit.fit("No armour" if g.is_empty() else str(g["name"]), 17, UiKit.TEXT, "strong")]
	for line: Array in lines(h, _worn):
		words.append(UiKit.row([UiKit.grow(UiKit.fit(line[0], 15, UiKit.FAINT)), UiKit.label(line[1], 17, UiKit.GOLD, "mono")], 8))
	var c: VBoxContainer = UiKit.grow(UiKit.col(words, 2))
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## [[what, how much]]: only what the rules read.
static func lines(h: HeroData, worn: bool) -> Array[Array]:
	if not worn:
		return [["Quality", "%d%%" % roundi(float(h.weapon["quality"]) * 100.0)], ["Condition", "%d%%" % roundi(h.equipped_weapon_durability)]]
	if h.armour.is_empty():
		return [["Turns away", "0.0"], ["Slower by", "0%"]]
	return [["Turns away", "%.1f" % h.armour_worth()], ["Slower by", "%d%%" % roundi(float(Tables.table("heroes")["armours"][h.armour["kind"]]["drag"]) * 100.0)]]
