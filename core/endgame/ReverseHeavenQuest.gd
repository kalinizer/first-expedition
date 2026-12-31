class_name ReverseHeavenQuest extends RefCounted
## The Book of Reverse Heaven. Its seven leaves are not lying about anywhere: each is there once something has really happened to this
## account, and any five of them can be read. Then one person with six stars may read it aloud and pass them, and what that costs is said
## beforehand: everything they have left of home, and everybody they were close to. Words and numbers: data/reverse_heaven.json.
##   GameSession.book    {leaves: {id: day}, last: day it was asked, who: hero id, name, day}


static func table() -> Dictionary:
	return Tables.table("reverse_heaven")


static func leaves(s: GameSession) -> Dictionary:
	return s.book.get("leaves", {})


## Something that leaves no other trace has happened. The other leaves are read off the account, so an older save has them too.
static func advance(s: GameSession, proof: String) -> Dictionary:
	if not (table()["leaves"] as Dictionary).has(proof):
		return GameSession.no("There is no such leaf")
	if not s.book.has("leaves"):
		s.book["leaves"] = {}
	if leaves(s).has(proof):
		return GameSession.no("That leaf is already there")
	leaves(s)[proof] = s.clock.day()
	s.say(str(table()["text"]["leaf"]).format({"name": table()["leaves"][proof]["name"], "n": leaves(s).size()}), "good")
	return {"ok": true, "reason": ""}


static func _happened(s: GameSession, leaf: String) -> bool:
	match leaf:
		"wall":
			return not s.memorial.fallen.is_empty()
		"truth":
			return Saga.known(s)
		"school":
			return s.heroes.any(func(h: HeroData) -> bool: return h.handed.values().any(func(d: Variant) -> bool: return d is Dictionary and bool(d.get("found", false))))
		"watcher":
			return not Watchers.gifts(s).is_empty()
		"star":
			return s.heroes.any(func(h: HeroData) -> bool: return h.star_rank >= 5)
	return false                                   # "boss" and "rift" are told by those who were there


static func dawn(s: GameSession) -> void:
	if not s.lived or s.floors_cleared < int(table()["rules"]["after_floor"]):
		return
	for leaf: String in table()["leaves"]:
		if not leaves(s).has(leaf) and _happened(s, leaf):
			advance(s, leaf)


## {ok, reason, have, need, who}: ok when it can be read tomorrow.
static func stage(s: GameSession) -> Dictionary:
	var need: int = int(table()["rules"]["need"])
	var have: int = leaves(s).size()
	var who: HeroData = reader(s)
	var why: String = ""
	if s.book.has("who"):
		why = str(table()["text"]["read"]).format({"name": s.book["name"], "day": s.book["day"]})
	elif have < need:
		why = str(table()["text"]["few"]).format({"have": have, "need": need})
	elif who == null:
		why = table()["text"]["nobody"]
	return {"ok": why == "", "reason": why, "have": have, "need": need, "who": who.hero_id if who != null else ""}


## Whoever would do it: six stars, and enough trust to be asked.
static func reader(s: GameSession) -> HeroData:
	var best: HeroData = null
	for h: HeroData in s.heroes:
		if h.star_rank == 6 and h.loyalty >= float(table()["rules"]["loyalty"]) and h.persistent_injuries.is_empty() and (best == null or h.level > best.level):
			best = h
	return best


static func asks(s: GameSession) -> Dictionary:
	if s.book.has("who") or s.clock.day() - int(s.book.get("last", -99)) < int(table()["rules"]["again"]) or not stage(s)["ok"]:
		return {}
	s.book["last"] = s.clock.day()
	var out: Dictionary = CourtyardEvents._event(reader(s))
	out["id"] = "book"
	return out


static func answered(s: GameSession, e: Dictionary, h: HeroData) -> void:
	if str(e.get("book", "")) != "read" or h == null or h.star_rank != 6:
		return
	PromotionEngine.ascend(h)
	h.origin_memory = 0.0
	for id: String in s.bonds.bonded_partners(h.hero_id):
		if s.hero(id) != null:
			s.hero(id).add_stress(float(table()["rules"]["friends_stress"]))
	s.bonds.forget(h.hero_id)
	s.book["who"] = h.hero_id
	s.book["name"] = h.hero_name
	s.book["day"] = s.clock.day()
	h.remember({"kind": "promoted", "day": s.clock.day(), "star": h.star_rank})
	s.renown += int(table()["rules"]["renown"])
	s.say(str(table()["text"]["done"]).format({"name": h.given_name()}), "good")


## For the Archive: [[name, text or "", day]].
static func pages(s: GameSession) -> Array:
	var out: Array = []
	for leaf: String in table()["leaves"]:
		var row: Dictionary = table()["leaves"][leaf]
		out.append([row["name"], row["text"], int(leaves(s)[leaf])] if leaves(s).has(leaf) else [row["name"], "", 0])
	return out
