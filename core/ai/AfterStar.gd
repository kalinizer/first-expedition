class_name AfterStar extends RefCounted
## A new star is not good news for everybody. A morning or two after somebody was promoted, whoever has the most reason to mind says so:
## somebody who wanted it themselves, or a friend who is afraid of being left behind. Nobody minds without a reason, so often nobody does.
##   GameSession.star_news  {} or {id, day}


static func promoted(s: GameSession, h: HeroData) -> void:
	s.star_news = {"id": h.hero_id, "day": s.clock.day()}


## Why somebody minds, 0 when they do not: [how much, "envy" or "friend"].
static func minds(s: GameSession, o: HeroData, h: HeroData) -> Array:
	if o == h or Enough.stopped(o) or o.star_rank > h.star_rank:
		return [0.0, ""]
	if s.bonds.bonded_partners(h.hero_id).has(o.hero_id):
		return [1.0 + float(o.has_trait("Needs Company")) + float(o.has_trait("Loyal")) if o.star_rank < h.star_rank else 0.0, "friend"]
	var n: float = 0.0
	for t: String in ["Ambitious", "Competitive", "Proud", "Grudge-Bearer"]:
		n += float(o.has_trait(t))
	if Ambition.of(s, o) in ["strong", "known"]:
		n += 1.0
	if s.bonds.rival_of(o.hero_id) == h.hero_id:
		n += 1.0
	return [n if o.star_rank < h.star_rank and o.level + 3 >= h.level else 0.0, "envy"]


static func asks(s: GameSession) -> Dictionary:
	if s.star_news.is_empty():
		return {}
	var h: HeroData = s.hero(s.star_news["id"])
	var days: int = s.clock.day() - int(s.star_news["day"])
	if h == null or days > 3:
		s.star_news = {}
		return {}
	var most: Array = [0.0, ""]
	var who: HeroData = null
	for o: HeroData in s.heroes:
		var one: Array = minds(s, o, h)
		if float(one[0]) > float(most[0]):
			most = one
			who = o
	if who == null:
		return {}
	s.star_news = {}
	var out: Dictionary = CourtyardEvents._event(who, h, {"star": h.star_rank})
	out["id"] = "star_" + str(most[1])
	return out


static func answered(s: GameSession, e: Dictionary, subject: HeroData, friend: HeroData) -> void:
	if not e.has("star") or subject == null or friend == null:
		return
	match str(e["star"]):
		"apart":
			s.bonds.cool(subject.hero_id, friend.hero_id, 6.0)
		"together":
			s.bonds.spend_time(subject, friend, 6.0)
