class_name MarketOverlay extends SidePanel
## The stalls of the village. Opened from the list of people, so it is there before anything is built. See core/citadel/Market.gd.

var _said: Label


func _ready() -> void:
	setup("What will you trade?", "gift", 0.42)
	_said = UiKit.para("", 15, UiKit.GOLD)
	foot.add_child(_said)
	_refresh()


func _refresh() -> void:
	UiKit.clear(body)
	_market()


func _say(text: String, good: bool) -> void:
	_said.text = text
	_said.add_theme_color_override("font_color", UiKit.GOLD if good else UiKit.SOFT)


## What there is to buy and sell today, and why it costs what it costs.
func _market() -> void:
	var s: GameSession = GameState.session
	body.add_child(UiKit.para(Market.why(s), 15, UiKit.SOFT))
	if Week.line(s) != "":
		body.add_child(UiKit.para(Week.line(s), 15, UiKit.GOLD if Week.today(s) == "market" else UiKit.FAINT))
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
