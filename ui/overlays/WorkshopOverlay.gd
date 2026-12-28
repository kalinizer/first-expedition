class_name WorkshopOverlay extends SidePanel
## Woodwork on one side of the room, glass on the other. One press makes one thing.

var _said: Label


func _ready() -> void:
	setup("Woodworking and Alchemy", "potion_blue", 0.5)
	_said = UiKit.para("", 14, UiKit.GOLD)
	foot.add_child(_said)
	_refresh()


func _refresh() -> void:
	UiKit.clear(body)
	var trade: String = ""
	for i: Dictionary in GameState.session.workshop_catalog():
		if i["skill"] != trade:
			trade = i["skill"]
			body.add_child(UiKit.label({"carpentry": "At the bench", "alchemy": "On the fire"}[trade] + (", %s" % i["maker"] if i["maker"] != "" else ", nobody yet"), 14, UiKit.FAINT))
		var why: String = i["locked"]
		var make: Button = UiKit.button("Make", "main", _make.bind(i["id"]))
		make.disabled = why != ""
		make.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		make.custom_minimum_size.x = 64
		var price: HBoxContainer = UiKit.row([UiKit.cost("gold", str(int(i["gold"])), GameState.session.citadel.gold >= int(i["gold"]))], 10)
		if int(i["scrap"]) > 0:
			price.add_child(UiKit.cost("scrap", str(int(i["scrap"])), GameState.session.citadel.scrap >= int(i["scrap"])))
		if i["makes"] == "stock":
			price.add_child(UiKit.label("%d on the shelf" % int(i["count"]), 14, UiKit.CYAN if int(i["count"]) > 0 else UiKit.FAINT))
		body.add_child(UiKit.card(UiKit.row([UiKit.icon(i["icon"], 36), UiKit.grow(UiKit.col([UiKit.label(i["name"], 17, UiKit.TEXT, "strong"),
			UiKit.para(i["text"], 13), price], 2)), make], 11), UiKit.SLATE))
	if _said.text == "":
		for i: Dictionary in GameState.session.workshop_catalog():
			if i["maker"] == "":
				_say(i["locked"], false)


func _make(id: String) -> void:
	var r: Dictionary = GameState.craft_item(id)
	if not r["ok"]:
		_say(r["reason"], false)
		return
	Sound.play("block" if not (r["weapon"] as Dictionary).is_empty() else "burst", -6.0)
	if not (r["weapon"] as Dictionary).is_empty():
		_say("%s, %d%%. %s. It is on the weapon rack." % [r["weapon"]["name"], roundi(float(r["weapon"]["quality"]) * 100.0), r["weapon"]["mark"]], true)
	elif int(r["count"]) > 1:
		_say("The pot had enough in it for two.", true)
	else:
		_say("Done, and on the shelf.", true)
	_refresh()


func _say(text: String, good: bool) -> void:
	_said.text = text
	_said.add_theme_color_override("font_color", UiKit.GOLD if good else UiKit.SOFT)
