class_name Market extends RefCounted
## Where the village buys and sells. What food costs follows what really grows on the floors (Wild), who holds the road (Moves), what is
## left on the stalls and how much the Master has just bought. Whoever stops going up and founds a house can open a shop with what their
## hands are best at: it brings goods or pays a little every day, it stays in the house when they are gone, and it closes when times are bad
## for long. Numbers and words: data/market.json.
##
##   GameSession.market  {day, price: {good: 1.0}, stock: {good: n}, crisis: day it began or 0,
##                        shops: {house: {kind, who, day, bad: days in a row}}, shut: {house: day}}


const SHOWN_FROM: int = 3                # floors cleared before anybody is told of the market. It trades all the same


static func table() -> Dictionary:
	return Tables.table("market")


static func rule(key: String) -> float:
	return float(table()["rules"][key])


static func _say(key: String, words: Dictionary = {}) -> String:
	return str(table()["text"][key]).format(words)


static func _open(s: GameSession) -> void:
	if s.market.has("price"):
		return
	s.market = {"day": s.clock.day(), "price": {}, "stock": {}, "crisis": 0, "shops": {}, "shut": {}}
	for g: String in table()["goods"]:
		s.market["price"][g] = 1.0
		s.market["stock"][g] = int(table()["goods"][g]["usual"])


# ------------------------------------------------------------------ what moves a price

## How much there is to eat up there, 1.0 as usual: this year and this weather on the floors that are known. Before that it is 1.
static func harvest(s: GameSession) -> float:
	var top: int = mini(s.floors_cleared, 30)
	if top < 3:
		return 1.0
	var sum: float = 0.0
	for f: int in range(1, top + 1):
		sum += Wild.year(s, f, s.clock.day()) * float(Wild.table()["weather"][Wild.weather(s, f)]["food"])
	return sum / top


static func road_cut(s: GameSession) -> bool:
	if not s.lived or s.floors_cleared < 2:
		return false
	var side: String = Moves.holder(s, clampi(s.floors_cleared, 1, 30))
	return side != "" and Moves.hostile(s, side)


## Where the price is going.
static func _goal(s: GameSession, good: String) -> float:
	var g: Dictionary = table()["goods"][good]
	var out: float = 1.0
	if good == "rations":
		out = clampf(1.0 + (1.0 - harvest(s)) * 1.4, 0.7, 1.7) * (rule("cut") if road_cut(s) else 1.0)
	out *= 1.0 + 0.25 * (1.0 - float(_stock(s, good)) / float(g["usual"]))
	return clampf(out, float(g["least"]), float(g["most"]))


static func _stock(s: GameSession, good: String) -> int:
	return int((s.market.get("stock", {}) as Dictionary).get(good, table()["goods"][good]["usual"]))


## Gold for one, to buy or to sell.
static func price(s: GameSession, good: String, sell: bool = false) -> int:
	var one: float = float(table()["goods"][good]["gold"]) * float((s.market.get("price", {}) as Dictionary).get(good, 1.0))
	return maxi(1, floori(one * rule("sell")) if sell else ceili(one * Lasting.haggled(s)))


# ------------------------------------------------------------------ every dawn

static func dawn(s: GameSession) -> void:
	if not bool(table()["on"]):
		return
	_open(s)
	s.market["day"] = s.clock.day()
	_shops(s)
	var grows: float = harvest(s)
	for good: String in table()["goods"]:
		var g: Dictionary = table()["goods"][good]
		var comes: float = float(g["brings"]) * (clampf(grows, 0.2, 1.5) if good == "rations" else 1.0) * Week.carts(s)
		if good == "rations" and road_cut(s):
			comes *= 0.5
		for id: String in s.market["shops"]:
			var kind: Dictionary = table()["shops"][s.market["shops"][id]["kind"]]
			comes += float(kind["more"]) if kind["good"] == good else 0.0
		var bought: float = Village.folk(s) * 0.06 if good == "rations" else 0.4       # the village eats from the same stalls
		s.market["stock"][good] = clampi(roundi(_stock(s, good) + comes - bought - _stock(s, good) * 0.2), 0, int(g["usual"]) * 2)
		var now: float = s.market["price"][good]
		s.market["price"][good] = clampf(now + (_goal(s, good) - now) * rule("back"), float(g["least"]), float(g["most"]))
	_crisis(s)


static func _crisis(s: GameSession) -> void:
	var dear: float = float(s.market["price"]["rations"])
	if int(s.market["crisis"]) == 0 and dear >= 1.6:
		s.market["crisis"] = s.clock.day()
		if s.shows_from(SHOWN_FROM):
			s.say(_say("crisis"), "bad")
	elif int(s.market["crisis"]) > 0 and dear < 1.3:
		s.market["crisis"] = 0
		if s.shows_from(SHOWN_FROM):
			s.say(_say("over"), "good")


static func _shops(s: GameSession) -> void:
	var shops: Dictionary = s.market["shops"]
	for id: String in shops.keys():
		if not s.village.has(id) or int(s.village[id]["folk"]) == 0 and s.hero(id) == null:
			shops.erase(id)
			continue
		var shop: Dictionary = shops[id]
		if s.hero(id) == null and not shop.get("passed", false):
			shop["passed"] = true
			s.say(_say("passed", {"house": s.village[id]["name"], "shop": table()["shops"][shop["kind"]]["name"], "who": shop["who"]}), "plain")
		shop["bad"] = int(shop["bad"]) + 1 if int(s.market["crisis"]) > 0 else maxi(0, int(shop["bad"]) - 1)
		if int(shop["bad"]) >= int(rule("fails")):
			s.say(_say("closed", {"house": s.village[id]["name"], "shop": table()["shops"][shop["kind"]]["name"]}), "bad")
			shops.erase(id)
			s.market["shut"][id] = s.clock.day()
			continue
		s.citadel.gold += roundi(float(table()["shops"][shop["kind"]].get("tax", rule("tax"))) * (0.5 if int(s.market["crisis"]) > 0 else 1.0))
	if shops.size() >= int(rule("shops")) or int(s.market["crisis"]) > 0:
		return
	for id: String in s.village:
		var h: HeroData = s.hero(id)
		if h == null or shops.has(id) or int(s.village[id]["folk"]) < int(rule("folk")) or s.clock.day() - int(s.village[id]["day"]) < int(rule("opens")) \
				or s.clock.day() - int((s.market["shut"] as Dictionary).get(id, -1000)) < int(rule("again")) or Village.standing(s) < float(Village.table()["bad"]):
			continue
		var kind: String = trade(h)
		shops[id] = {"kind": kind, "who": h.given_name(), "day": s.clock.day(), "bad": 0}
		s.say(_say("opened", {"who": h.given_name(), "shop": table()["shops"][kind]["name"]}), "good")
		return                               # one a day


## What their hands are best at, if they are any good at it.
static func trade(h: HeroData) -> String:
	var best: String = ""
	for t: String in h.artisan_aptitudes:
		if (table()["shops"] as Dictionary).has(t) and int(h.artisan_aptitudes[t]) >= 30 and (best == "" or int(h.artisan_aptitudes[t]) > int(h.artisan_aptitudes[best])):
			best = t
	return best


# ------------------------------------------------------------------ the Master at the stalls

static func _held(s: GameSession, good: String) -> int:
	return floori(s.citadel.rations) if good == "rations" else s.citadel.scrap


static func buy_problem(s: GameSession, good: String, n: int) -> String:
	if not (table()["goods"] as Dictionary).has(good) or n < 1 or _stock(s, good) < n:
		return _say("sold_out")
	return _say("no_gold") if s.citadel.gold < price(s, good) * n else ""


static func buy(s: GameSession, good: String, n: int) -> Dictionary:
	var why: String = buy_problem(s, good, n)
	if why != "":
		return GameSession.no(why)             # before anything is written: a no changes nothing, or a server and a device drift apart
	_open(s)
	var gold: int = price(s, good) * n
	s.citadel.gold -= gold
	_give(s, good, n)
	s.market["stock"][good] = _stock(s, good) - n
	_push(s, good, n)
	return {"ok": true, "reason": "", "gold": gold, "text": _say("bought", {"n": n, "what": str(table()["goods"][good]["name"]).to_lower(), "gold": gold})}


static func sell_problem(s: GameSession, good: String, n: int) -> String:
	if not (table()["goods"] as Dictionary).has(good) or n < 1 or _held(s, good) - n < int(table()["goods"][good]["keep"]):
		return _say("nothing")
	return ""


static func sell(s: GameSession, good: String, n: int) -> Dictionary:
	var why: String = sell_problem(s, good, n)
	if why != "":
		return GameSession.no(why)             # before anything is written: a no changes nothing, or a server and a device drift apart
	_open(s)
	var gold: int = price(s, good, true) * n
	s.citadel.gold += gold
	_give(s, good, -n)
	s.market["stock"][good] = _stock(s, good) + n
	_push(s, good, -n)
	return {"ok": true, "reason": "", "gold": gold, "text": _say("sold", {"n": n, "what": str(table()["goods"][good]["name"]).to_lower(), "gold": gold})}


static func _give(s: GameSession, good: String, n: int) -> void:
	if good == "rations":
		s.citadel.rations += n
	else:
		s.citadel.scrap += n


static func _push(s: GameSession, good: String, n: int) -> void:
	var g: Dictionary = table()["goods"][good]
	s.market["price"][good] = clampf(float(s.market["price"][good]) * pow(1.0 + rule("moves"), n), float(g["least"]), float(g["most"]))


# ------------------------------------------------------------------ to be read

static func why(s: GameSession) -> String:
	if int(s.market.get("crisis", 0)) > 0:
		return _say("crisis")
	if road_cut(s):
		return _say("cut")
	return _say("lean") if harvest(s) < rule("lean") else _say("rich") if harvest(s) > rule("rich") else _say("plain")


## [[text, tone]]
static func shops(s: GameSession) -> Array[String]:
	var out: Array[String] = []
	for id: String in s.market.get("shops", {}):
		var shop: Dictionary = s.market["shops"][id]
		var kind: Dictionary = table()["shops"][shop["kind"]]
		var brings: String = "%d gold a day" % int(kind.get("tax", rule("tax")))
		if int(kind["more"]) > 0:
			brings += ", and more %s on the stalls" % str(table()["goods"][kind["good"]]["name"]).to_lower()
		out.append("%s's %s, since Day %d. %s." % [shop["who"], kind["name"], int(shop["day"]), brings])
	return out
