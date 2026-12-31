extends TestCase
## The market of the village: prices with reasons, shops of people who have stopped, and no way to get rich by standing at a stall.


func title() -> String:
	return "Prices follow what grows and who holds the road, and people open shops"


func run() -> void:
	_long()
	_trade()
	_shops()
	_saved()
	_refused()
	finished = true


func _account(won: int = 9) -> GameSession:
	var s: GameSession = account(31)
	calm(s)
	s.floors_cleared = won
	s.citadel.gold = 100000
	return s


func _day(s: GameSession) -> void:
	s.clock.hours += 24
	Wild.dawn(s)
	Market.dawn(s)


func _long() -> void:
	var s: GameSession = _account(30)
	var low: float = 9.0
	var high: float = 0.0
	var together: float = 0.0
	var crises: int = 0
	var was: int = 0
	for d: int in 400:
		_day(s)
		var p: float = s.market["price"]["rations"]
		low = minf(low, p)
		high = maxf(high, p)
		together += (p - 1.0) * (Market.harvest(s) - 1.0)
		crises += int(int(s.market["crisis"]) > 0 and was == 0)
		was = int(s.market["crisis"])
	check(high - low > 0.25 and high <= 2.0 and low >= 0.6, "400 days: food gets dear and cheap again", "%.2f to %.2f, %d crises" % [low, high, crises])
	check(together < 0.0, "dear when little grows, cheap when much does")
	var t: GameSession = _account(9)
	_day(t)
	var plain: float = Market._goal(t, "rations")
	t.market["stock"]["rations"] = 0
	check(Market._goal(t, "rations") > plain, "empty stalls are dear")


func _trade() -> void:
	var s: GameSession = _account()
	_day(s)
	for good: String in Market.table()["goods"]:
		var g: Dictionary = Market.table()["goods"][good]
		check(float(g["least"]) > Market.rule("sell") * float(g["most"]), "%s: never worth more to sell on the best day than it cost on the worst" % good)
	var before: float = s.citadel.rations
	var first: int = Market.price(s, "rations")
	var r: Dictionary = s.market_buy("rations", 5)
	check(r["ok"] and s.citadel.rations == before + 5.0 and s.citadel.gold == 100000 - int(r["gold"]) and Market.price(s, "rations") > first, "buying costs gold, and the next one costs more")
	check(not s.market_buy("rations", 500)["ok"] and not s.market_buy("rations", -5)["ok"] and not s.market_buy("nonsense", 1)["ok"] and not s.market_sell("rations", -5)["ok"], "nobody buys what is not there")
	s.citadel.gold = 0
	check(not s.market_buy("rations", 1)["ok"], "or without gold")
	s.citadel.rations = 12.0
	check(not s.market_sell("rations", 5)["ok"], "the last of the larder is not for sale")
	s.citadel.rations = 100.0
	check(s.market_sell("rations", 5)["ok"] and s.citadel.gold > 0 and s.citadel.rations == 95.0, "the rest is")
	s.citadel.gold = 20000
	var rng: DeterministicStream = DeterministicStream.derive(5, "MESH", 1)
	for i: int in 3000:
		var good: String = rng.pick(["rations", "scrap"])
		if rng.chance(0.5):
			s.market_buy(good, rng.range_i(1, 6))
		else:
			s.market_sell(good, rng.range_i(1, 6))
		if i % 10 == 0:
			var worth: int = s.citadel.gold
			_day(s)
			if s.citadel.gold != worth:
				s.citadel.gold = worth
	check(s.citadel.gold < 20000 and s.citadel.gold >= 0 and s.citadel.scrap >= 0 and s.citadel.rations >= 0.0, "300 days of trading back and forth lose money", str(s.citadel.gold))


func _shops() -> void:
	var s: GameSession = _account()
	var h: HeroData = s.heroes[0]
	h.artisan_aptitudes = {"cooking": 80, "blacksmithing": 10}
	Village.found(s, h, false)
	s.village[h.hero_id]["folk"] = 6
	for i: int in 6:
		_day(s)
	var shop: Dictionary = s.market["shops"].get(h.hero_id, {})
	check(shop.get("kind", "") == "cooking" and not Market.shops(s).is_empty(), "whoever founds a house opens what their hands are good at", str(Market.shops(s)))
	var gold: int = s.citadel.gold
	_day(s)
	check(s.citadel.gold > gold, "and it pays a little every day")
	s.heroes.erase(h)
	_day(s)
	check(s.market["shops"].has(h.hero_id) and s.market["shops"][h.hero_id]["passed"], "it stays with the house when they are gone")
	s.market["crisis"] = s.clock.day()
	for i: int in 30:
		s.market["price"]["rations"] = 2.0
		_day(s)
	check(not s.market["shops"].has(h.hero_id), "and closes when times are bad for long")


func _saved() -> void:
	var s: GameSession = _account()
	for i: int in 5:
		_day(s)
	var t: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	same(t.market, s.market, "it goes into a save")
	var d: Dictionary = s.to_dict()
	d.erase("market")
	var old: GameSession = GameSession.from_dict(d)
	check(old.market.is_empty() and Market.why(old) != "" and old.market_buy("rations", 1)["ok"], "and an account from before finds one there")


## A server and a device only stay the same if a trade that is refused leaves no trace, also on the very first day.
func _refused() -> void:
	var s: GameSession = _account()
	s.market = {}
	var was: PackedByteArray = bytes(s)
	check(not s.market_buy("nothing", 3)["ok"] and not s.market_sell("nothing", 3)["ok"] and not s.market_buy("rations", 100000)["ok"], "a trade that cannot be is refused")
	check(bytes(s) == was, "and changes nothing")
