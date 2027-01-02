extends TestCase
## Something on the way nobody was told about, and what comes of every way to deal with it.


func title() -> String:
	return "Up for one thing, and finding another"


func _in(f: int, seed_value: int) -> GameSession:
	var s: GameSession = account(seed_value, 5)
	calm(s)
	s.maps = true
	s.floors_cleared = f - 1
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, f + f / 2 + 5, 2 + f / 11)
	s.start_expedition(f, ids(s), s.heroes[0].hero_id)
	s.raid.turn = {}
	(s.raid.tour as Dictionary).erase("surprise")
	return s


## A squad that has just come in sight of one.
func _before(kind: String) -> GameSession:
	for n: int in 20:
		var s: GameSession = _in([6, 7, 12, 17][n % 4], 500 + n)
		var sim: CombatSimulator = s.raid
		Surprise.put(sim, kind, DeterministicStream.new(n))
		if Surprise.of(sim).is_empty():
			continue
		for m: CombatUnit in sim.in_it(1):
			m.dead = true
		sim.quiet = 5.0
		for u: CombatUnit in sim.in_it(0):
			u.pos = sim.bp.land.beside((Surprise.of(sim)["at"] as Vector2) + Vector2(-3, 0), Surprise.of(sim)["at"])
		Surprise.tick(sim, 0.05)
		return s
	return null


func run() -> void:
	_every_way()
	_by_themselves()
	_whole()
	_told()
	finished = true


func _every_way() -> void:
	for kind: String in Surprise.kinds():
		for i: int in (Surprise.kind_row(kind)["options"] as Array).size():
			var s: GameSession = _before(kind)
			if s == null:
				check(false, "%s fits nowhere" % kind)
				return
			var sim: CombatSimulator = s.raid
			var q: Dictionary = Surprise.of(sim)
			var o: Dictionary = Surprise.options(sim)[i]
			var bands: int = sim.bp.enemy_squad_definitions.size()
			for u: CombatUnit in sim.in_it(0):
				u.pos = q["at"]             # all of them at the door, and still only one goes in
			var hp: Array = sim.in_it(0).map(func(u: CombatUnit) -> float: return u.hp)
			var ok: bool = q["state"] == "open" and s.answer_surprise(i)["ok"] and not s.answer_surprise(i)["ok"]
			o = Surprise.chosen(sim)
			for n: int in 400:
				if q["state"] == "done":
					break
				Surprise.tick(sim, 0.05)
			ok = ok and q["state"] == "done"
			var hurt: int = range(5).filter(func(n: int) -> bool: return sim.in_it(0)[n].hp < hp[n]).size()
			ok = ok and hurt == int(o.has("hurt"))
			var gone: int = (o.get("bands", []) as Array).filter(func(x: float) -> bool: return x <= 0.0).size()
			ok = ok and sim.bp.enemy_squad_definitions.size() == bands - gone and sim.in_it(0).size() == 5
			if o.has("goal"):
				ok = ok and sim.bp.enemy_squad_definitions.any(func(w: Dictionary) -> bool: return w["goal"] and is_equal_approx(Surprise.worn(sim, w), float(o["goal"])))
			s.citadel.gold = 500
			var gold: int = s.citadel.gold
			var renown: int = s.renown
			sim.outcome = "evacuated"
			var r: Dictionary = {"survivors": ids(s)}
			Surprise.bring_home(s, r)
			ok = ok and signi(s.citadel.gold - gold) == signi(roundi(float(o.get("gold", 0)) * 100)) and s.renown == renown + int(o.get("renown", 0)) and str(r["surprise"]["text"]) != ""
			check(ok, "%s: %s does what the button says" % [kind, str(o["label"]).to_lower()])


func _by_themselves() -> void:
	var s: GameSession = _before("house")
	var sim: CombatSimulator = s.raid
	var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	same(Surprise.of(back.raid)["state"], "open", "a save finds them in front of it")
	for i: int in 300:
		Surprise.tick(sim, 0.05)
		if Surprise.of(sim)["state"] != "open":
			break
	check(int(Surprise.of(sim)["pick"]) >= 0 and not bool(Surprise.of(sim)["told"]), "told nothing, the one who leads decides")
	for u: CombatUnit in back.raid.in_it(0):
		u.hp = u.max_hp * 0.2
	same(Surprise._own_mind(back.raid), 1, "and with everybody half dead they go on")


## Whole fights: they end, a save in the middle ends the same way, and it is met about as often as it is laid.
func _whole() -> void:
	var met: int = 0
	var bad: Array[String] = []
	for n: int in 9:
		var f: int = [4, 7, 12, 16, 18, 22][n % 6]
		var s: GameSession = _in(f, 640 + n)
		Surprise.put(s.raid, ["house", "deserter", "quarrel"][n % 3], DeterministicStream.new(n))
		if Surprise.of(s.raid).is_empty():
			continue
		var back: GameSession = null
		for i: int in FightRecord.LONGEST:
			s.raid.tick()
			if back != null:
				back.raid.tick()
			elif Surprise.waits(s.raid):
				back = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
			if s.raid.outcome != "":
				break
		met += int(back != null)
		if s.raid.outcome == "clear" and Surprise.waits(s.raid):
			bad.append("floor %d seed %d is over before anybody has answered" % [f, 640 + n])
		if s.raid.outcome == "":
			bad.append("floor %d seed %d has no end" % [f, 640 + n])
		if back != null and Rewatch.mark(back.raid) != Rewatch.mark(s.raid):
			bad.append("floor %d seed %d ends otherwise after a save" % [f, 640 + n])
	check(met >= 5 and bad.is_empty(), "met in %d of 9 fights, every one ends, and as it would have without the save" % met, str(bad))


## Going into a burning house is something people talk about.
func _told() -> void:
	var s: GameSession = _before("house")
	s.answer_surprise(0)
	for i: int in 400:
		Surprise.tick(s.raid, 0.05)
	var who: String = s.raid.unit(int(Surprise.of(s.raid)["doer"])).hero.hero_id
	s.raid.outcome = "evacuated"
	s.finish_expedition()
	var all: Array = Deeds.all(s).filter(func(d: Dictionary) -> bool: return d["kind"] == "burned")
	check(all.size() == 1 and all[0]["who"] == [who] and int(all[0]["of"]) > 0, "whoever went into the burning house is remembered for it", str(all))
