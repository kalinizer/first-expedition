class_name Watchers extends RefCounted
## Something in the Tower looks on. There are five of them, each likes one kind of thing, and whoever did it in front of them is made an
## offer: a gift, with its price named beforehand. You can say yes, say no, or leave it to the one it is about, who answers by their nature.
## After a while somebody with a gift may ask to be rid of it, and that costs them days, not their life. Words and numbers: data/watchers.json.
##   GameSession.watched     {seen: {} or {who, by, friend, friend_id, day}, last: day, gifts: {hero id: {by, day, asked, unpaid: bool}}}


static func data() -> Dictionary:
	return Tables.table("watchers")


static func row(by: String) -> Dictionary:
	return data()["watchers"][by]


static func gifts(s: GameSession) -> Dictionary:
	return s.watched.get("gifts", {})


static func _say(s: GameSession, key: String, h: HeroData, by: String, tone: String, more: Dictionary = {}) -> void:
	s.say(str(data()["text"][key]).format({"who": h.given_name(), "watcher": row(by)["name"]}.merged(more)), tone)


# ------------------------------------------------------------------ who is noticed

## After a fight, while the raid still stands. Only who came home, and only if nobody has been noticed just now.
static func after(s: GameSession, r: Dictionary) -> void:
	if not (s.watched.get("seen", {}) as Dictionary).is_empty() or s.clock.day() - int(s.watched.get("last", -1000)) < int(data()["rules"]["step"]) \
			or gifts(s).size() >= int(data()["rules"]["most"]):
		return
	var found: Array[Dictionary] = []
	var most: CombatUnit = null
	var next: int = 0
	for u: CombatUnit in s.raid.units:
		if u.hero == null or u.team != 0:
			continue
		if _kills(s, u) > next:
			most = u
			next = _kills(s, u)
	for u: CombatUnit in s.raid.units:
		if u.hero == null or u.team != 0 or u.dead or s.hero(u.hero.hero_id) == null or gifts(s).has(u.hero.hero_id):
			continue
		var h: HeroData = s.hero(u.hero.hero_id)
		if s.raid.outcome == "clear" and u.lowest < 0.12:
			found.append({"who": h.hero_id, "by": "window"})
		if u == most and next >= 8:
			found.append({"who": h.hero_id, "by": "ledger"})
		if s.raid.units.any(func(o: CombatUnit) -> bool: return o != u and o.hero != null and o.saved_by == h.hero_id and not o.dead):
			found.append({"who": h.hero_id, "by": "lamp"})
		if bool(r.get("first_clear", false)) and u.leader:
			found.append({"who": h.hero_id, "by": "voice"})
		for m: Dictionary in h.memories:
			if m["kind"] == "saw_die" and int(m["day"]) == s.clock.day() and h.stress < 85.0:
				found.append({"who": h.hero_id, "by": "row", "friend": m.get("who", ""), "friend_id": m.get("who_id", "")})
				break
	if found.is_empty():
		return
	s.watched["seen"] = DeterministicStream.derive(s.root, "WATCH", s.clock.day()).pick(found)
	s.watched["seen"]["day"] = s.clock.day()


static func _kills(s: GameSession, u: CombatUnit) -> int:
	return u.hero.kills - int((s.raid_start.get(u.hero.hero_id, {}) as Dictionary).get("kills", u.hero.kills))


# ------------------------------------------------------------------ the offer

static func asks(s: GameSession) -> Dictionary:
	var seen: Dictionary = s.watched.get("seen", {})
	if not seen.is_empty():
		var h: HeroData = s.hero(seen["who"])
		s.watched["seen"] = {}
		if h != null and s.clock.day() - int(seen["day"]) <= int(data()["rules"]["noticed"]):
			var it: Dictionary = row(seen["by"])
			s.watched["last"] = s.clock.day()
			var out: Dictionary = CourtyardEvents._event(h, null, {"by": seen["by"], "watcher": it["name"], "saw": it["saw"], "gift": it["gift"], "price": it["price"],
				"lost": str(seen.get("friend", "")), "lost_id": str(seen.get("friend_id", ""))})
			out["id"] = "watcher"
			return out
	for id: String in gifts(s):
		var g: Dictionary = gifts(s)[id]
		if s.hero(id) != null and s.clock.day() - int(g["asked"]) >= int(data()["rules"]["long"]) and not _likes(s.hero(id), g["by"]):
			g["asked"] = s.clock.day()
			var ask: Dictionary = CourtyardEvents._event(s.hero(id), null, {"by": g["by"], "watcher": row(g["by"])["name"], "price": row(g["by"])["price"]})
			ask["id"] = "watcher_end"
			return ask
	return {}


static func _likes(h: HeroData, by: String) -> bool:
	return (row(by)["takes"] as Array).any(func(t: String) -> bool: return h.has_trait(t))


static func answered(s: GameSession, e: Dictionary, asked: Dictionary, h: HeroData) -> void:
	if not e.has("watcher") or h == null:
		return
	var by: String = asked["values"]["by"]
	match str(e["watcher"]):
		"take":
			_take(s, h, by, asked["values"], "took")
		"own":
			if _likes(h, by):
				_take(s, h, by, asked["values"], "own_yes")
			else:
				_say(s, "own_no", h, by, "plain")
			h.add_loyalty(2.0)                     # they were asked
		"refuse":
			_say(s, "refused", h, by, "plain")
			if _likes(h, by):
				h.add_loyalty(-3.0)
		"rid":
			gifts(s).erase(h.hero_id)
			h.add_stress(float(data()["rules"]["rid_stress"]))
			h.fatigue = minf(100.0, h.fatigue + float(data()["rules"]["rid_fatigue"]))
			h.add_loyalty(4.0)
			_say(s, "rid", h, by, "good")
		"keep":
			h.add_loyalty(-4.0)
			_say(s, "keeps", h, by, "bad")


static func _take(s: GameSession, h: HeroData, by: String, values: Dictionary, how: String) -> void:
	(s.watched.get_or_add("gifts", {}) as Dictionary)[h.hero_id] = {"by": by, "day": s.clock.day(), "asked": s.clock.day(), "unpaid": false}
	_say(s, how, h, by, "plain")
	if by == "row":
		for m: Dictionary in h.memories.duplicate():
			if m["kind"] in ["saw_die", "funeral"] and m.get("who_id", "") == values["lost_id"] and values["lost_id"] != "":
				h.memories.erase(m)
		if values["lost"] != "":
			_say(s, "forgets", h, by, "bad", {"friend": values["lost"]})


# ------------------------------------------------------------------ the price

static func dawn(s: GameSession) -> void:
	for id: String in gifts(s).keys():
		var h: HeroData = s.hero(id)
		var g: Dictionary = gifts(s)[id]
		if h == null:
			gifts(s).erase(id)
			continue
		var cost: Dictionary = row(g["by"])["daily"]
		if cost.has("gold"):
			g["unpaid"] = s.citadel.gold < int(cost["gold"])
			if g["unpaid"]:
				_say(s, "unpaid", h, g["by"], "bad")
			else:
				s.citadel.gold -= int(cost["gold"])
		if cost.has("fatigue"):
			h.fatigue = minf(100.0, h.fatigue + float(cost["fatigue"]))
		if cost.has("loyalty") and h.loyalty > float(cost["least"]):
			h.add_loyalty(maxf(float(cost["loyalty"]), float(cost["least"]) - h.loyalty))


# ------------------------------------------------------------------ what it does, and what is shown

static func parts(s: GameSession, h: HeroData) -> Array[Dictionary]:
	var g: Dictionary = gifts(s).get(h.hero_id, {})
	if g.is_empty() or bool(g["unpaid"]):
		return []
	var part: Dictionary = (row(g["by"])["part"] as Dictionary).duplicate()
	part["text"] = str(data()["text"]["part"]).format({"watcher": row(g["by"])["name"], "effects": Bearing.words(part)})
	return [part]


static func line(s: GameSession, h: HeroData) -> String:
	var g: Dictionary = gifts(s).get(h.hero_id, {})
	return "" if g.is_empty() else str(data()["text"]["line"]).format({"watcher": row(g["by"])["name"], "day": int(g["day"]), "gift": row(g["by"])["gift"], "price": row(g["by"])["price"]})
