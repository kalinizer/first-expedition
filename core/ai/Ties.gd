class_name Ties extends RefCounted
## What binds somebody to the Master and to each other: the first thing they were ever told to do, whoever brought them home
## once, and what makes them say no to the chamber. Words and numbers: data/loss.json.


static func table() -> Dictionary:
	return Tables.table("loss")


## The Master has told this one to do something. Only the very first time is kept.
static func ordered(s: GameSession, h: HeroData, what: String, values: Dictionary = {}) -> void:
	if h.first_order.is_empty():
		h.first_order = {"text": SideDoors.words(str(table()["orders"][what]), int(values.get("floor", 0))).format(values), "day": s.clock.day()}


static func order_line(h: HeroData) -> String:
	return "" if h.first_order.is_empty() else str(table()["order_page"]).format({"text": h.first_order["text"], "day": int(h.first_order["day"])})


## After a fight: whoever was pulled out of real trouble stays near the one who did it.
static func after(s: GameSession, r: Dictionary) -> void:
	for u: CombatUnit in s.raid.units:
		if u.hero == null or u.dead or u.saved_by == "" or not (r["survivors"] as Array).has(u.hero.hero_id):
			continue
		var h: HeroData = s.hero(u.hero.hero_id)
		var saver: HeroData = s.hero(u.saved_by)
		if h != null and saver != null and h != saver and (h.carried_by == "" or s.hero(h.carried_by) == null):
			h.carried_by = saver.hero_id
			s.say(str(table()["beside"]["line"]).format({"who": h.given_name(), "other": saver.given_name()}), "bond", true)


static func beside_lines(s: GameSession, h: HeroData) -> Array[String]:
	var out: Array[String] = []
	var saver: HeroData = s.hero(h.carried_by) if h.carried_by != "" else null
	if saver != null:
		out.append(str(table()["beside"]["page"]).format({"other": saver.given_name()}))
	for o: HeroData in s.heroes:
		if o.carried_by == h.hero_id:
			out.append(str(table()["beside"]["theirs"]).format({"other": o.given_name()}))
	return out


## What they say when told to go into the chamber and will not, or "". Nothing is kept: asked again when things are
## otherwise, they answer otherwise.
static func refusal(s: GameSession, h: HeroData) -> String:
	var t: Dictionary = table()["refuse"]
	var g: Dictionary = s.grief_for.get(h.hero_id, {})
	if Mourning.mourning(s, h):
		return str(t["grief"]).format({"dead": g["name"]})
	if not LastWish.of(s, h.hero_id).is_empty():
		return str(t["word"]).format({"dead": LastWish.of(s, h.hero_id)["name"]})
	if h.loyalty < float(t["below_loyalty"]):
		return str(t["loyalty"])
	if h.stress >= float(t["above_stress"]):
		return str(t["stress"])
	return ""
