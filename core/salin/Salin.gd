class_name Salin extends RefCounted
## Where Salin meets the game: the switches, the book of an account, and who is asked when. The rules live in the files beside this one.
## GameSession.salin: {} in an account that never had it, else {on: {stage: bool}, book: see SalinCore, names: person -> given name, ...one key for each part}
## In a fight everything lies in sim.mind["salin"], which is saved with the fight: {on, ...one key for each part}. Without that key nothing here does anything.


static func table() -> Dictionary:
	return Tables.table("salin")


static func on(s: GameSession, stage: String) -> bool:
	return bool((s.salin.get("on", {}) as Dictionary).get(stage, false))


static func in_fight(sim: CombatSimulator, stage: String) -> bool:
	return sim.mind.has("salin") and bool((sim.mind["salin"]["on"] as Dictionary).get(stage, false))


static func book(s: GameSession) -> Dictionary:
	return s.salin.get("book", {})


## Turns stages on or off. what: "all" (everything but theft), "theft", or one stage.
static func switch(s: GameSession, what: String, to: bool) -> Dictionary:
	var stages: Array = table()["stages"] if what == "all" else [what]
	if what != "all" and not (table()["stages"] as Array).has(what) and not (table()["theft"] as Array).has(what):
		return GameSession.no("There is no such thing")
	if s.salin.is_empty():
		if not to:
			return GameSession.OK
		s.salin = {"on": {}, "book": SalinCore.empty(), "names": {}}
	for stage: String in stages:
		s.salin["on"][stage] = to
	if to and on(s, "word"):
		SalinFight.begin(s)
	return GameSession.OK


## The squad stands at the door and nobody has moved.
static func lay(s: GameSession) -> void:
	if s.salin.is_empty() or not (s.salin["on"] as Dictionary).values().has(true):
		return
	s.raid.mind["salin"] = {"on": (s.salin["on"] as Dictionary).duplicate()}
	Fate.lay(s)
	SalinFight.lay(s)
	EmptyPlace.lay(s)
	Theft.lay(s)
	ToldBoss.lay(s)


static func tick(sim: CombatSimulator, dt: float) -> void:
	if not sim.mind.has("salin"):
		return
	SalinFight.tick(sim, dt)
	EmptyPlace.tick(sim, dt)
	Theft.tick(sim, dt)
	ToldBoss.tick(sim, dt)


## True when somebody of ours is busy with a word.
static func turn(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	return sim.mind.has("salin") and (SalinFight.turn(sim, u, dt) or EmptyPlace.turn(sim, u, dt))


## True when one of the others is busy because of what it knows or fears.
static func foe_turn(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	return sim.mind.has("salin") and (Theft.turn(sim, u, dt) or EmptyPlace.foe_turn(sim, u, dt))


## The fight is over, r is its report, the raid is still there.
static func after(s: GameSession, r: Dictionary) -> void:
	if s.salin.is_empty():
		return
	SalinFight.after(s, r)
	SalinMoments.after(s, r)
	EmptyPlace.after(s, r)
	ToldSize.after(s, r)
	Oath.after(s, r)
	Theft.after(s, r)
	Fate.after(s, r)
	ToldBoss.after(s, r)
	_gone(s)


static func dawn(s: GameSession) -> void:
	if s.salin.is_empty():
		return
	_gone(s)
	if on(s, "word"):
		SalinFight.begin(s)
	SalinMoments.dawn(s)
	SupperTable.dawn(s)
	EmptyPlace.dawn(s)
	ToldSize.dawn(s)
	Oath.dawn(s)
	Theft.dawn(s)
	Fate.dawn(s)
	ToldBoss.dawn(s)


## Whoever is not among us any more takes what they knew with them. Somebody dragged off or sent to another Master may still come back.
static func _gone(s: GameSession) -> void:
	for h: HeroData in s.heroes:
		s.salin["names"][h.hero_id] = h.given_name()
	for id: String in (book(s)["carriers"] as Dictionary).keys():
		if s.hero(id) == null and str(s.taken.get("id", "")) != id and not s.sent_away.any(func(g: Dictionary) -> bool: return g["id"] == id and g.has("hero")):
			for mark: Dictionary in SalinCore.forget(book(s), id, str(s.salin["names"].get(id, "Somebody")), s.clock.day()):
				SalinMoments.lost(s, mark)
