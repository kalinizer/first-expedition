class_name LastDoor extends RefCounted
## An ending, and the account goes on after it. Behind the boss of Floor 30 there is a door that is not one of the week's. Whoever wants to
## can go home through it, or it is nailed shut, or somebody who has read the Backward Book stands in it and holds what is left of
## the world where it is. It is asked once and answered once. The page at the end is made of what really happened and is kept.
## The stair goes on: no floor above is needed, and none is promised. Words: data/ending.json.
##   GameSession.ending  {last: day it was asked, chose, day, who, went: [names], page: [lines]}, and what GoingHome adds


static func table() -> Dictionary:
	return Tables.table("ending")


static func chosen(s: GameSession) -> String:
	return str(s.ending.get("chose", ""))


## What is still standing of the world stays standing.
static func held(s: GameSession) -> bool:
	return chosen(s) == "hold"


static func holder(s: GameSession) -> HeroData:
	for h: HeroData in s.heroes:
		if h.star_rank >= 7:
			return h
	return null


## Who would go: those who are done with stairs, those who are homesick, and those who do not trust you. Never so many that nobody is left.
static func goers(s: GameSession) -> Array[HeroData]:
	var rules: Dictionary = table()["rules"]
	var want: Array[HeroData] = []
	for h: HeroData in s.heroes:
		if h.star_rank < 7 and (Enough.stopped(h) or h.has_trait("Homesick") or h.loyalty < float(rules["distrust"]) or Ambition.of(s, h) == "quiet"):
			want.append(h)
	want.sort_custom(func(a: HeroData, b: HeroData) -> bool: return [a.loyalty, a.hero_id] < [b.loyalty, b.hero_id])
	return want.slice(0, clampi(s.heroes.size() - int(rules["stay"]), 0, int(rules["most"])))


static func _names(list: Array) -> String:
	return str(list[0]) if list.size() == 1 else "" if list.is_empty() else "%s and %s" % [", ".join(list.slice(0, -1)), list[-1]]


static func asks(s: GameSession) -> Dictionary:
	if s.floors_cleared < int(table()["rules"]["floor"]) or chosen(s) != "" or not s.lived \
			or s.clock.day() - int(s.ending.get("last", -99)) < int(table()["rules"]["again"]):
		return {}
	s.ending["last"] = s.clock.day()
	var go: Array = goers(s).map(func(h: HeroData) -> String: return h.given_name())
	var seven: HeroData = holder(s)
	var out: Dictionary = CourtyardEvents._event(seven, null, {"who": _names(go), "some": not go.is_empty(), "seven": seven != null, "world": _world(s)})
	out["go"] = goers(s).map(func(h: HeroData) -> String: return h.hero_id)
	out["id"] = "last_door"
	return out


static func _world(s: GameSession) -> String:
	return str(s.world["name"]) if s.one_world else "their worlds"


static func answered(s: GameSession, e: Dictionary, asked: Dictionary) -> void:
	var how: String = str(e.get("ending", ""))
	if how in ["", "later"]:
		return
	var went: Array = []
	var text: Dictionary = table()["text"]
	var keeper: HeroData = holder(s)
	var where: Array = []
	match how:
		"home":
			var leaving: Array[HeroData] = []
			leaving.assign((asked.get("go", []) as Array).map(func(id: String) -> HeroData: return s.hero(id)).filter(func(h: HeroData) -> bool: return h != null))
			where = GoingHome.all_of(s, leaving.slice(0, maxi(0, s.heroes.size() - 1)))
			for id: String in asked.get("go", []):
				var h: HeroData = s.hero(id)
				if h != null and s.heroes.size() > 1:
					went.append(h.given_name())
					s._remove(h)
					s.bonds.forget(id)
			s.say(str(text["home"]).format({"who": _names(went)}), "good")
		"shut":
			for h: HeroData in s.heroes:
				h.add_loyalty(float(table()["rules"]["shut"]) * (-1.0 if (asked.get("go", []) as Array).has(h.hero_id) else 1.0))
			s.say(text["shut"], "plain")
		"hold":
			if keeper == null:
				return
			s.say(str(text["hold"]).format({"name": keeper.given_name()}), "good")
	s.ending = {"chose": how, "day": s.clock.day(), "who": keeper.hero_name if how == "hold" else "", "went": went, "where": where}
	if how == "hold":
		s._remove(keeper)
		s.bonds.forget(keeper.hero_id)
	s.renown += int(table()["rules"]["renown"])
	s.ending["page"] = _page(s)


## What there is to say about these years. Every line is about something that is in the account; what never happened is left out.
static func _page(s: GameSession) -> Array:
	var t: Dictionary = table()["page"]
	var dead: Array = s.memorial.fallen
	var out: Array = [str(t["begin"]).format({"day": s.clock.day(), "base": s.home["name"], "floors": s.floors_cleared})]
	if dead.is_empty():
		out.append(t["none"])
	else:
		out.append(str(t["first"]).format({"name": dead[0]["name"], "floor": SideDoors.name_of(int(dead[0]["floor"])) if int(dead[0]["floor"]) > 0 else "home", "day": dead[0]["day"]}))
		if dead.size() > 1:
			out.append(str(t["dead"]).format({"n": dead.size(), "last": dead[-1]["name"]}))
	var oldest: HeroData = null
	for h: HeroData in s.heroes:
		if h.arrived_day > 0 and (oldest == null or h.arrived_day < oldest.arrived_day):
			oldest = h
	if oldest != null:
		out.append(str(t["oldest"]).format({"name": oldest.hero_name, "n": oldest.expeditions, "day": oldest.arrived_day}))
	if Saga.known(s):
		out.append(str(t["truth"]).format({"world": _world(s)}))
	if s.book.has("who"):
		out.append(str(t["book"]).format({"name": s.book["name"], "day": s.book["day"]}))
	var how: String = chosen(s)
	out.append_array((s.ending.get("where", []) as Array).map(func(w: Dictionary) -> String: return w["line"]))
	out.append(str(t[how]).format({"who": _names(s.ending["went"]), "name": s.ending["who"], "n": s.heroes.size(), "world": _world(s)}))
	out.append(WhyUs.table()["light"]["answer"][how])
	if WhyUs.at_the_door(s, how == "home") != "":
		out.append(WhyUs.at_the_door(s, true))
	out.append(t["end"])
	return out
