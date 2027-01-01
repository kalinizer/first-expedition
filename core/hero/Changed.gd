class_name Changed extends RefCounted
## Somebody who nearly died is changed in one way that can be seen at home: a leg that drags, or a wrap round the head.
## Once in a life. HeroData.changed = {kind, day}. Words and numbers under "changed" in data/loss.json.


static func table() -> Dictionary:
	return Tables.table("loss")["changed"]


static func after(s: GameSession, r: Dictionary) -> void:
	for u: CombatUnit in s.raid.units:
		if u.hero == null or u.dead or u.lowest > float(table()["below"]) or not (r["survivors"] as Array).has(u.hero.hero_id):
			continue
		var h: HeroData = s.hero(u.hero.hero_id)
		if h == null or not h.changed.is_empty():
			continue
		var kinds: Array = (table()["kinds"] as Dictionary).keys()
		var kind: String = str(DeterministicStream.derive(s.root, "LOSS", DeterministicStream.hash_text("changed " + h.hero_id)).pick(kinds))
		h.changed = {"kind": kind, "day": s.clock.day()}
		s.say(str(table()["kinds"][kind]["line"]).format({"who": h.given_name()}), "plain", true)


static func kind(h: HeroData) -> String:
	return str(h.changed.get("kind", ""))


static func page(h: HeroData) -> String:
	return "" if h.changed.is_empty() else str(table()["kinds"][h.changed["kind"]]["page"])
