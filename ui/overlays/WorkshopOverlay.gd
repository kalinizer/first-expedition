class_name WorkshopOverlay extends SidePanel
## Woodwork on one side of the room, glass on the other. One press makes one thing. Through the back door is the market of the village.

var _said: Label


func _ready() -> void:
	setup("Workshop", "flask", 0.5)
	_said = UiKit.para("", 15, UiKit.GOLD)
	foot.add_child(_said)
	_refresh()


func _refresh() -> void:
	UiKit.clear(body)
	_market()
	var trade: String = ""
	for i: Dictionary in GameState.session.workshop_catalog():
		if i["skill"] != trade:
			trade = i["skill"]
			body.add_child(UiKit.section({"carpentry": "At the bench", "alchemy": "On the fire"}[trade], i["maker"] if i["maker"] != "" else "nobody yet"))
		var why: String = i["locked"]
		var make: Button = UiKit.button("Make", "", _make.bind(i["id"]))
		make.disabled = why != ""
		make.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		make.custom_minimum_size.x = 72
		var price: HBoxContainer = UiKit.row([UiKit.cost("gold", str(int(i["gold"])), GameState.session.citadel.gold >= int(i["gold"]))], 10)
		if int(i["scrap"]) > 0:
			price.add_child(UiKit.cost("scrap", str(int(i["scrap"])), GameState.session.citadel.scrap >= int(i["scrap"])))
		if i["makes"] == "stock":
			price.add_child(UiKit.label("%d in stock" % int(i["count"]), 15, UiKit.MARK if int(i["count"]) > 0 else UiKit.FAINT))
		body.add_child(UiKit.pad(UiKit.row([UiKit.icon(i["icon"], 42), UiKit.grow(UiKit.col([UiKit.label(i["name"], 20, UiKit.TEXT, "title"),
			UiKit.para(i["text"], 15), price], 2)), make], 13), 0, 2, 0, 6))
	if _said.text == "":
		for i: Dictionary in GameState.session.workshop_catalog():
			if i["maker"] == "":
				_say(i["locked"], false)


## What there is to buy and sell today, and why it costs what it costs.
func _market() -> void:
	var s: GameSession = GameState.session
	if s.market.is_empty():
		return
	body.add_child(UiKit.section("Market"))
	body.add_child(UiKit.para(Market.why(s), 15, UiKit.SOFT))
	for good: String in Market.table()["goods"]:
		var g: Dictionary = Market.table()["goods"][good]
		var buttons: Array = []
		for n: int in [1, 5]:
			var b: Button = UiKit.button("Buy %d" % n, "", _trade.bind(true, good, n))
			b.disabled = Market.buy_problem(s, good, n) != ""
			buttons.append(b)
		var off: Button = UiKit.button("Sell 5", "", _trade.bind(false, good, 5))
		off.disabled = Market.sell_problem(s, good, 5) != ""
		buttons.append(off)
		for b: Button in buttons:
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.custom_minimum_size.x = 72
		body.add_child(UiKit.pad(UiKit.col([UiKit.row([UiKit.label(g["name"], 20, UiKit.TEXT, "title"), UiKit.cost("gold", str(Market.price(s, good)), s.citadel.gold >= Market.price(s, good)),
			UiKit.label("you get %d" % Market.price(s, good, true), 15, UiKit.FAINT), UiKit.label("%d left" % Market._stock(s, good), 15, UiKit.SOFT)], 10), UiKit.row(buttons, 8)], 4), 0, 2, 0, 6))
	var shops: Array[String] = Market.shops(s)
	for line: String in shops:
		body.add_child(UiKit.para(line, 15, UiKit.SOFT))
	if shops.is_empty():
		body.add_child(UiKit.para(str(Market.table()["text"]["none"]), 14, UiKit.FAINT))


func _trade(buys: bool, good: String, n: int) -> void:
	var r: Dictionary = GameState.market_buy(good, n) if buys else GameState.market_sell(good, n)
	_say(str(r["text"]) if r["ok"] else str(r["reason"]), r["ok"])
	_refresh()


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
