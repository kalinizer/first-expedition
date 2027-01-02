extends TestCase
## Several floors in one trip, with a short rest between them. See core/tower/Trip.gd.


func title() -> String:
	return "Up one floor more: what goes with them, what it pays, and who wants to go home"


func _account(floor_num: int = 1, seed_value: int = 41) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	s.floors_cleared = floor_num - 1
	for h: HeroData in s.heroes:
		raise_to(h, 20)
	return s


## The floor is fought out, and won whatever happened: these checks are about what comes after.
func _win(s: GameSession) -> void:
	for u: CombatUnit in s.raid.units:
		if u.team == 1:
			u.dead = true
	s.raid.next_wave = s.raid.bp.enemy_squad_definitions.size()
	for i: int in 30 * 20:
		if s.raid.outcome != "":
			break
		s.raid.tick()


func _out(s: GameSession, floor_num: int) -> void:
	s.start_expedition(floor_num, ids(s), s.heroes[0].hero_id)


func run() -> void:
	_offer()
	_carry()
	_pay()
	_asking()
	_saved()
	_decision()
	finished = true


func _offer() -> void:
	var s: GameSession = _account(1)
	_out(s, 1)
	_win(s)
	same(s.raid.outcome, "clear", "the floor is won")
	s.finish_expedition()
	check(Trip.offered(s) and Trip.problem(s) == "", "a plain floor below a plain one: the way up is offered", Trip.problem(s))
	s.report = {}
	check(not Trip.offered(s) and not s.go_on()["ok"], "not once the page has been left")
	for pair: Array in [[2, "a boss is next"], [3, "it was a boss"], [9, "it was a siege"], [8, "a siege is next"]]:
		var t: GameSession = _account(pair[0])
		_out(t, pair[0])
		_win(t)
		t.finish_expedition()
		check(not Trip.offered(t) and not t.go_on()["ok"], "no way up when %s" % pair[1])
	var lost: GameSession = _account(1)
	_out(lost, 1)
	lost.raid.outcome = "evacuated"
	lost.finish_expedition()
	check(not Trip.offered(lost), "none after pulling out")


func _carry() -> void:
	var s: GameSession = _account(1)
	_out(s, 1)
	var a: CombatUnit = s.raid.units[0]
	var b: CombatUnit = s.raid.units[1]
	var dead: CombatUnit = s.raid.units[4]
	var gone: String = dead.hero.hero_id
	a.hp = a.max_hp * 0.2
	b.hero.weapon["wear"] = 100000.0
	b.hero.add_injury(str(Tables.table("injuries").keys()[0]), Wounds.SERIOUS, "a test")
	s.raid._kill_hero(dead, "a test")
	_win(s)
	s.finish_expedition()
	var who: HeroData = a.hero
	var other: HeroData = b.hero
	var wounds: Array = other.persistent_injuries.duplicate()
	var hours: Dictionary = (s.trip["body"][other.hero_id]["injury_hours"] as Dictionary).duplicate()      # as the fight left them
	var stress: float = who.stress
	var broken: bool = other.weapon_broken()
	var heal: float = float(Camp.table()["heal"])
	var left: float = float(s.trip["body"][who.hero_id]["hp"])
	check(left > 0.2 and left <= 0.2 + heal + 0.0001, "the fire gives a little health back", str(left))
	var won: int = s.floors_cleared
	var r: Dictionary = s.go_on()
	check(r["ok"], "they go up", r["reason"])
	if not r["ok"]:
		return
	same(s.raid.bp.floor_number, 2, "to the next floor")
	same(s.raid_squad.size(), 4, "without the dead")
	check(s.hero(gone) == null and not s.raid_squad.has(gone), "and the dead stay dead")
	for u: CombatUnit in s.raid.units:
		if u.hero == who:
			near(u.ratio(), left, "as hurt as the fire left them", 0.001)
	same(other.persistent_injuries, Array(wounds, TYPE_STRING, "", null), "wounds stay")
	same(other.injury_hours, hours, "and the hours at the fire have mended none of them")
	same(other.weapon_broken(), broken, "a broken weapon stays broken")
	check(who.stress >= stress, "no stress is lost on the way", "%s to %s" % [stress, who.stress])
	near(float(s.raid_start[who.hero_id]["stress"]), who.stress, "and the page after counts from what they went up with", 7.0)      # more only for whoever was made to go
	same(s.floors_cleared, won, "what was won is kept")
	var gold: int = s.citadel.gold
	s.raid.outcome = "wipe"
	for u: CombatUnit in s.raid.units:
		if u.hero != null:
			u.dead = true
	s.finish_expedition()
	check(s.floors_cleared == won and s.citadel.gold >= gold and not Trip.offered(s), "losing the second floor takes nothing back from the first")


## The same second floor, once as a floor of a trip and once after a walk from home.
func _pay() -> void:
	var trip: GameSession = _account(1)
	_out(trip, 1)
	_win(trip)
	trip.finish_expedition()
	var other: GameSession = GameSession.from_dict(trip.to_dict())
	trip.go_on()
	_win(trip)
	var a: Dictionary = trip.finish_expedition()["report"]
	other.report = {}
	other.decision = {}
	_out(other, 2)
	_win(other)
	var b: Dictionary = other.finish_expedition()["report"]
	same(a.get("trip", {}), {"n": 2, "pct": 15}, "the second floor in a row says so")
	check(not b.has("trip"), "one from home does not")
	near(float(a["gains"]["gold"]), float(b["gains"]["gold"]) * 1.15, "and pays 15%% more: %d against %d" % [a["gains"]["gold"], b["gains"]["gold"]], 1.0)


func _hurt_one(s: GameSession) -> HeroData:
	_out(s, 1)
	var a: CombatUnit = s.raid.units[1]
	a.hp = a.max_hp * 0.05
	_win(s)
	s.finish_expedition()
	return a.hero


func _asking() -> void:
	var s: GameSession = _account(1)
	var h: HeroData = _hurt_one(s)
	same(str(s.trip["asks"].get("id", "")), h.hero_id, "whoever is badly hurt asks to turn back")
	check(str(s.trip["asks"]["line"]).begins_with(h.given_name() + ":"), "in one line", str(s.trip["asks"]["line"]))
	var home: GameSession = GameSession.from_dict(s.to_dict())
	var loyal: float = h.loyalty
	check(s.go_on()["ok"], "you may take them on all the same")
	check(h.memories.any(func(m: Dictionary) -> bool: return m["kind"] == "made_go"), "and it is remembered")
	check(h.loyalty < loyal, "and held against you")
	var back: HeroData = home.hero(h.hero_id)
	var gold: int = home.citadel.gold
	var cleared: int = home.floors_cleared
	check(home.turn_back()["ok"] and not Trip.offered(home), "or take them home")
	var broke: GameSession = _account(1)
	var one: HeroData = _hurt_one(broke)
	one.stress = 99.0
	check(Trip.problem(broke).begins_with(one.given_name()) and not broke.go_on()["ok"] and Trip.offered(broke), "somebody at the end of their nerve will not go at all", Trip.problem(broke))
	check(back.memories.any(func(m: Dictionary) -> bool: return m["kind"] == "heeded") and back.loyalty > loyal, "which is remembered too")
	check(home.citadel.gold == gold and home.floors_cleared == cleared, "and what was won stays won")
	check(not Bearing.parts(home, back, [], 0, "").is_empty(), "it can be said why they act as they do")


func _saved() -> void:
	var s: GameSession = _account(1)
	_hurt_one(s)
	var t: GameSession = GameSession.from_dict(s.to_dict())
	check(bytes(t) == bytes(s) and Trip.offered(t), "saved on the page, the way up is still there")
	s.go_on()
	t.go_on()
	check(bytes(t) == bytes(s), "the same seed and the same choice give the same trip")
	for i: int in 300:
		s.raid.tick()
		t.raid.tick()
	var u: GameSession = GameSession.from_dict(s.to_dict())
	for i: int in 300:
		s.raid.tick()
		u.raid.tick()
	check(Rewatch.mark(s.raid) == Rewatch.mark(u.raid), "and one saved on the second floor plays on the same")
	var old: Dictionary = s.to_dict()
	old.erase("trip")
	check(GameSession.from_dict(old).trip.is_empty(), "a save from before loads")


## A choice that was waiting is asked once they are home.
func _decision() -> void:
	var s: GameSession = _account(1)
	_out(s, 1)
	_win(s)
	s.finish_expedition()
	s.decision = {"id": "kept", "subject": "", "friend": "", "values": {}, "title": "t", "text": "x"}
	check(s.go_on()["ok"] and s.decision.is_empty(), "a choice waiting at home does not hold them")
	s.raid.outcome = "evacuated"
	var r: Dictionary = s.finish_expedition()
	check(r["ok"] and not s.decision.is_empty(), "it, or a newer one, is asked when they are home")
