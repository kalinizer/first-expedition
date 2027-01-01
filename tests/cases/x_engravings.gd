extends TestCase
## Engravings: grades, what each takes for what it gives, and going down to the altar for one.

const ROW: String = "one_key"          # a row of its own, so a key is measured without the rest of its Engraving

var _s: GameSession
var _u: CombatUnit                     # has the Engraving
var _f: CombatUnit                     # stands beside them
var _m: CombatUnit                     # an enemy in front of them


func title() -> String:
	return "Engravings: grades, prices, and seeking one"


func run() -> void:
	_table()
	_every_key_is_felt()
	_together()
	_who_carries_what()
	_odds()
	_refusing()
	_friend()
	_roll_is_the_number()
	_coming_back()
	_dying()
	_old_saves()
	await _screens()
	finished = true


func _rows() -> Dictionary:
	return EngravingData.table()["engravings"]


func _table() -> void:
	var wrong: Array[String] = []
	var count: Dictionary = {}
	for id: String in _rows():
		var row: Dictionary = _rows()[id]
		var e: EngravingData = EngravingData.find(id)
		var takes: Dictionary = row.get("price", {})
		var n: int = (takes.get("effects", {}) as Dictionary).size() + (takes.get("life", {}) as Dictionary).size()
		count[e.grade] = int(count.get(e.grade, 0)) + 1
		if (n > 0) != (e.price != ""):
			wrong.append(id + ": the words and the numbers of the price do not agree")
		if n < int({"C": 0, "B": 1, "A": 2, "S": 3}[e.grade]) or e.grade == "C" and n > 0:
			wrong.append("%s: %d prices for grade %s" % [id, n, e.grade])
		if (row.get("effects", {}) as Dictionary).is_empty() and (row.get("life", {}) as Dictionary).is_empty():
			wrong.append(id + " gives nothing")
		for t: String in row["fits"].get("trait", []):
			if Traits.row(t).is_empty():
				wrong.append("%s fits nobody: %s" % [id, t])
		for t: String in row["fits"].get("trauma", []):
			if not (Tables.table("heroes")["traumas"] as Dictionary).has(t):
				wrong.append("%s fits nobody: %s" % [id, t])
		for t: String in row["fits"].get("weapon", []):
			if not (Tables.table("heroes")["weapons"] as Dictionary).has(t):
				wrong.append("%s fits nobody: %s" % [id, t])
		for t: String in row["fits"].get("trade", []):
			if not Appraisal.TRADES.has(t):
				wrong.append("%s fits nobody: %s" % [id, t])
	check(wrong.is_empty(), "every price is written down as it is, and grows with the grade", "; ".join(wrong))
	check(_rows().size() >= 18 and _rows().size() <= 24 and count.size() == 4 and count.values().min() >= 4, "%d of them in four grades" % _rows().size(), str(count))
	for id: String in ["ember_heart", "still_water", "wind_read", "iron_oath", "hunters_mark", "last_harvest"]:
		check(_rows().has(id), "%s is still there" % id)


# ------------------------------------------------------------------ every number is measured

func _stage() -> void:
	_s = raid(1701)
	for m: CombatUnit in _s.raid.living(1):
		m.dead = true
	_s.bonds.ties.clear()
	_s.raid.bonds = SocialBondManager.new()
	for h: HeroData in _s.heroes:
		h.personality_traits.clear()
		h.fused_skills.clear()
		h.roads.clear()
		h.artisan_lineage_hook = ""
		h.engraving_awake = false
	for o: CombatUnit in _s.raid.living(0):
		o.pos = Vector2(4, 10)
		o.sway = {}
	_u = _s.raid.living(0)[0]
	_f = _s.raid.living(0)[1]


## Puts everybody back where they were, whole and in the same mood, and the dice too.
func _reset(kind: String = "sword") -> void:
	var h: HeroData = _u.hero
	h.weapon = {"name": "x", "kind": kind, "look": ForgeEngine.NAMES[kind][0], "quality": 1.0, "maker": "", "history": "", "bosses": 0}
	h.equipped_weapon_durability = 100.0
	h.level = 5
	h.experience = 0
	h.stamina = 10.0
	h.dexterity = 10.0
	h.artisan_aptitudes = {"blacksmithing": 40, "carpentry": 40, "alchemy": 40, "cooking": 40, "tactics": 40}
	h.persistent_injuries.clear()
	h.fused_skills.clear()               # nor may they learn anything from being measured
	h.roads.clear()
	h.feats.clear()
	for o: HeroData in [h, _f.hero]:
		o.stress = 50.0
		o.composure = 40.0
		o.sanity = 80.0
		o.loyalty = 50.0
		o.fatigue = 50.0
		o.hunger = 50.0
		o.skill_proficiencies = {o.main_skill(): 0}
	for x: CombatUnit in [_u, _f]:
		x.dead = false
		x.panic = 0.0
		x.stagger = 0.0
		x.cooldown = 0.0
		x.deaths_seen = 0
		x.awaken_rolled = true
		x.special_cd = {"nerve": 9.0}
	_u.pos = Vector2(5, 4)
	_f.pos = Vector2(5, 5)
	_s.raid._refresh(_u)
	_u.hp = _u.max_hp
	_f.hp = _f.max_hp
	for m: CombatUnit in _s.raid.living(1):
		m.dead = true
	_m = _enemy(Vector2(6, 4))
	_u.target = _m.uid
	_u.facing = Vector2.RIGHT
	_s.raid.rng = DeterministicStream.new(77)


func _enemy(at: Vector2) -> CombatUnit:
	var m: CombatUnit = _s.raid._spawn("goblin", at)
	m.max_hp = 1000000.0
	m.hp = m.max_hp * 0.8
	m.armor = 0.0
	m.guard = 0.0
	m.facing = Vector2.LEFT
	return m


func _dealt(times: int = 1) -> float:
	var before: float = _m.hp
	for i: int in times:
		_s.raid.rng = DeterministicStream.new(1000 + i)      # the same luck with and without, blow for blow
		_s.raid._strike(_u, _m, 1.0)
	return (before - _m.hp) / times


func _lost(heavy: bool) -> float:
	var sum: float = 0.0
	_u.block = 0.0                       # a shield tires the arm, and that would be measured too
	for i: int in 300:
		_s.raid.rng = DeterministicStream.new(1000 + i)
		_u.hp = _u.max_hp
		_s.raid._hurt(_u, 5.0, _m, heavy)
		sum += _u.max_hp - _u.hp
	return sum


func _hour(activity: String) -> HeroData:
	_u.hero.activity = activity
	_s.citadel.rations = 10.0
	_s.citadel.gold = 100000
	_s._do_hour(_u.hero, false, false, DeterministicStream.new(5))
	return _u.hero


## How good things are for them and theirs, as far as this key goes. Higher is better. A key nobody can measure is a key nobody reads.
func _good(key: String) -> float:
	_reset("satchel" if key == "mend_power" else "sword")
	var sim: CombatSimulator = _s.raid
	var h: HeroData = _u.hero
	match key:
		"power", "crit":
			return _dealt(300)
		"low_hp_power":
			_u.hp = _u.max_hp * 0.3
			return _dealt()
		"flank":
			_m.facing = Vector2.RIGHT
			return _dealt()
		"first_blow":
			_m.hp = _m.max_hp
			return _dealt()
		"finish":
			_m.hp = _m.max_hp * 0.2
			return _dealt()
		"crowd":
			_enemy(Vector2(6, 5))
			_enemy(Vector2(6, 3))
			return _dealt()
		"bleed":
			_dealt()
			return _m.bleed
		"chill", "stun":
			var hits: int = 0
			for i: int in 300:
				_m.special_cd = {}
				_m.stagger = 0.0
				sim.rng = DeterministicStream.new(1000 + i)
				sim._strike(_u, _m, 1.0)
				hits += int(_m.special_cd.has("chilled") if key == "chill" else _m.stagger > 0.0)
			return hits
		"double_strike":
			var before: float = _m.hp
			for i: int in 300:
				sim.rng = DeterministicStream.new(1000 + i)
				sim._land(_u)
			return before - _m.hp
		"dodge":
			return -_lost(false)
		"damage_taken":
			return -_lost(true)
		"speed":
			return _u.speed
		"max_hp":
			return h.max_hp()
		"composure":
			return -Psyche.fear(h, 1.0, 0, 20.0)
		"low_hp_calm":
			_u.hp = _u.max_hp * 0.4
			sim._tick_mind(_u, 0.05, 0.0)
			return -_u.fear
		"steady_aura":
			sim._tick_mind(_f, 0.05, 0.0)
			return -_f.fear
		"lead", "cover":
			return sim._from_company(_f, key)
		"mend_power":
			_f.hp = 1.0
			sim._mend(_u)
			return _f.hp
		"kill_heal":
			_u.hp = _u.max_hp * 0.5
			sim._kill_monster(_m, _u)
			return _u.hp
		"kill_stress":
			sim._kill_monster(_m, _u)
			return -h.stress
		"sanity_ward":
			sim._kill_hero(_f, "x")
			return h.sanity
		"heal_rate":
			return _s.healing_rate(h, "barracks")
		"forge_crit":
			var fine: int = 0
			for i: int in 300:
				fine += int(ForgeEngine.forge("sword", h, 0.5, 1.0, DeterministicStream.derive(9, "FORGE", i))["masterwork"])
			return fine
		"tends":
			h.station = "infirmary"
			_f.hero.persistent_injuries.assign(["deep_gash"])
			var rate: float = _s.healing_rate(_f.hero, "infirmary")
			h.station = "barracks"
			_f.hero.persistent_injuries.clear()
			return rate
		"tires":
			return -_hour("Train").fatigue
		"rests":
			return -_hour("Rest").fatigue
		"hungers":
			return -_hour("Rest").hunger
		"sanity_hour":
			return _hour("Rest").sanity
		"works":
			_hour("Cook")
			return _s.citadel.rations + Household.lying(_s, "pots")      # what is cooked stands in the kitchen until it is carried out
		"stress":
			h.add_stress(10.0)
			return -h.stress
		"thanks":
			h.add_loyalty(5.0)
			return h.loyalty
		"resents":
			h.add_loyalty(-5.0)
			return h.loyalty
		"friend_hours":
			return -_s.bonds._hours_for(h, _f.hero, false)
		"obey":
			return float(Bearing.sway(_s, h, ids(_s), 1).get("obey", 0.0))
	return NAN


func _every_key_is_felt() -> void:
	_stage()
	var idle: Array[String] = []
	var seen: Dictionary = {}
	var felt: Dictionary = {}
	for id: String in _rows().keys():
		var row: Dictionary = _rows()[id]
		for side: Array in [["gift", row], ["price", row.get("price", {})]]:
			for part: String in ["effects", "life"]:
				for key: String in (side[1] as Dictionary).get(part, {}):
					var value: float = float(side[1][part][key])
					seen[key] = true
					var what: String = "%s %s %s %s" % [side[0], part, key, value]
					if not felt.has(what):
						felt[what] = _difference(side[0], part, key, value)
					var d: float = felt[what]
					if is_nan(d) or is_zero_approx(d) or (d > 0.0) != (side[0] == "gift"):
						idle.append("%s: %s changes by %s" % [id, what, d])
	check(idle.is_empty(), "%d kinds of number, and every gift helps and every price hurts where the game reads it" % seen.size(), "; ".join(idle))
	check(is_nan(_good("nobody_reads_this")), "a key nobody reads would be found")
	_s = null


## What one number alone changes, put where it stands in its own row.
func _difference(side: String, part: String, key: String, value: float) -> float:
	var alone: Dictionary = {"name": "x", "grade": "C", "text": "x"}
	if side == "gift":
		alone[part] = {key: value}
	else:
		alone["price"] = {"text": "x", part: {key: value}}
	_rows()[ROW] = alone
	_u.hero.dormant_engraving = ROW
	_u.hero.engraving_awake = false
	var without: float = _good(key)
	_u.hero.engraving_awake = true
	var with: float = _good(key)
	_u.hero.engraving_awake = false
	_rows().erase(ROW)
	return with - without


func _together() -> void:
	var s: GameSession = account(1702)
	calm(s)
	var h: HeroData = s.heroes[0]
	h.personality_traits.clear()
	h.dormant_engraving = "glass_crown"
	h.engraving_awake = false
	var power: float = h.effect("power")
	var hp: float = h.max_hp()
	h.engraving_awake = true
	near(h.effect("power") - power, 0.35, "the Glass Crown gives its power", 0.001)
	check(h.max_hp() < hp * 0.8, "and takes the health in the same breath")
	h.dormant_engraving = "last_door"
	h.trait_known = false
	check(s.reasons(h.hero_id, ids(s), 1).any(func(t: String) -> bool: return t == "Last Door: slower to obey"), "what it does to their obedience is said under its name", str(s.reasons(h.hero_id, ids(s), 1)))


# ------------------------------------------------------------------ who carries what

func _who_carries_what() -> void:
	var s: GameSession = account(1703)
	var h: HeroData = s.heroes[0]
	h.trauma = "Mentor"
	h.personality_traits.assign(["Patient"])
	h.weapon["kind"] = "bow"
	var odds: Dictionary = EngravingData.chances(h, {"B": 100})
	same(odds.keys().filter(func(e: String) -> bool: return odds[e] > odds["still_water"]), [], "a patient teacher with a bow is most likely to carry Still Water")
	check(odds["second_shadow"] > 0.0 and odds["still_water"] > odds["second_shadow"] * 5.0, "but nothing is ruled out")
	var by_grade: Dictionary = {"C": 0.0, "B": 0.0, "A": 0.0, "S": 0.0}
	var all: Dictionary = EngravingData.chances(h, EngravingData.dormant_shares())
	for e: String in all:
		by_grade[EngravingData.find(e).grade] += all[e]
	near(by_grade["S"], 0.08, "who they are never moves the share of a grade", 0.0001)
	near(by_grade["C"] + by_grade["B"] + by_grade["A"] + by_grade["S"], 1.0, "and the shares are all there is", 0.0001)
	var found: Dictionary = {}
	for k: int in 30:
		for o: HeroData in account(1710 + k, 10).heroes:
			if o.dormant_engraving != "":
				found[EngravingData.find(o.dormant_engraving).grade] = int(found.get(EngravingData.find(o.dormant_engraving).grade, 0)) + 1
	check(found.size() == 4 and int(found["S"]) < int(found["B"]), "people still arrive with one asleep in them, of every grade", str(found))


# ------------------------------------------------------------------ going down

func _altar(seed_value: int, pulls: int = 5) -> GameSession:
	var s: GameSession = account(seed_value, pulls)
	calm(s)
	s.ruins["bloodline_altar"] = {"state": RuinEngine.OPEN, "labour": 99.0, "uses": 0, "rested_until": 0}
	for h: HeroData in s.heroes:
		h.personality_traits.clear()
		h.dormant_engraving = ""
		h.engraving_awake = false
		h.loyalty = 90.0
		h.origin_memory = 0.0
	return s


func _odds() -> void:
	var s: GameSession = _altar(1720)
	var h: HeroData = s.heroes[0]
	var wrong: Array[String] = []
	for stress: float in [0.0, 40.0, 79.0]:
		for composure: float in [5.0, 50.0, 100.0]:
			for stamina: float in [4.0, 30.0]:
				h.stress = stress
				h.composure = composure
				h.stamina = stamina
				for d: Dictionary in AltarDescent.rules()["depths"]:
					var o: Dictionary = AltarDescent.odds(h, d["id"])
					if o["dead"] + o["gets"] + o["nothing"] != 100 or o["dead"] < int(d["dead_least"]) or o["dead"] > int(d["dead_most"]) or o["gets"] < 10 or o["nothing"] < 5:
						wrong.append(str(o))
				if int(AltarDescent.odds(h, "bottom")["dead"]) <= int(AltarDescent.odds(h, "shelf")["dead"]):
					wrong.append("the bottom is not worse")
	check(wrong.is_empty(), "three whole numbers that make a hundred, never safe, and the bottom is always worse", "; ".join(wrong))
	h.composure = 60.0
	h.stamina = 10.0
	h.stress = 10.0
	h.fatigue = 0.0
	var calm_day: int = AltarDescent.odds(h, "bottom")["dead"]
	same(AltarDescent.weighs(h), [] as Array[String], "on a good day nothing weighs on it")
	h.stress = 60.0
	check(int(AltarDescent.odds(h, "bottom")["dead"]) > calm_day and AltarDescent.weighs(h) == (["stress"] as Array[String]), "stress makes it worse, and it is said")


func _refusing() -> void:
	var s: GameSession = _altar(1721)
	var h: HeroData = s.heroes[0]
	check(s.seek_problem(h.hero_id, "bottom") == "", "somebody who trusts you goes")
	h.loyalty = 50.0
	check(s.seek_problem(h.hero_id, "shelf") == "" and s.seek_problem(h.hero_id, "bottom") != "", "somebody who trusts you a little goes halfway")
	h.personality_traits.assign(["Timid"])
	check(s.seek_problem(h.hero_id, "shelf") != "", "the timid ask for more trust")
	var before: PackedByteArray = bytes(s)
	check(not s.seek_engraving(h.hero_id, "shelf")["ok"] and bytes(s) == before, "no means no, and asking costs nothing")
	h.personality_traits.clear()
	h.loyalty = 95.0
	h.stress = 85.0
	check(s.seek_problem(h.hero_id, "shelf").contains("breaking"), "nobody goes who is close to breaking")
	h.stress = 5.0
	h.add_injury("torn_leg", Wounds.GRAVE)
	check(s.seek_problem(h.hero_id, "shelf").contains("hurt"), "or with a grave wound")
	h.persistent_injuries.clear()
	h.feats["altar_dark"] = 1
	same(s.seek_problem(h.hero_id, "shelf"), "", "somebody the altar stayed dark for can still go down")
	check(not s.seek_engraving(h.hero_id, "cellar")["ok"], "there is no third way down")
	s.ruins["bloodline_altar"]["state"] = RuinEngine.BURIED
	check(not s.seek_engraving(h.hero_id, "shelf")["ok"], "and none at all while it is buried")


func _friend() -> void:
	var s: GameSession = _altar(1722)
	s.bonds.ties.clear()
	var h: HeroData = s.heroes[0]
	var o: HeroData = s.heroes[1]
	same(AltarDescent.objector(s, h), null, "nobody minds for somebody without friends")
	s.bonds.bind(h, o, "bonded", "Shared Work", "x")
	same(AltarDescent.objector(s, h), o, "a friend does")
	check(AltarDescent.plea(h, o).contains(o.given_name()), "and says so")
	var loyal: float = o.loyalty
	s.seek_engraving(h.hero_id, "shelf")
	check(o.loyalty < loyal - 7.0, "going on in spite of it costs you their trust")


## Runs one descent from the same save with the n-th roll of the dice.
func _again(d: Dictionary, n: int, depth: String) -> Array:
	var s: GameSession = GameSession.from_dict(d)
	s.cursors["ENGRAVE"] = n
	return [s, s.seek_engraving(s.heroes[0].hero_id, depth)]


func _roll_is_the_number() -> void:
	var s: GameSession = _altar(1723)
	var d: Dictionary = s.to_dict()
	var o: Dictionary = AltarDescent.odds(s.heroes[0], "bottom")
	var got: Dictionary = {"dead": 0, "awake": 0, "nothing": 0}
	var grades: Dictionary = {}
	var runs: int = 500
	for i: int in runs:
		var r: Dictionary = _again(d, i, "bottom")[1]
		got[r["result"]] += 1
		if r["result"] == "awake":
			var g: String = EngravingData.find(r["engraving"]).grade
			grades[g] = int(grades.get(g, 0)) + 1
	var off: float = maxf(absf(got["dead"] * 100.0 / runs - o["dead"]), absf(got["awake"] * 100.0 / runs - o["gets"]))
	check(off < 8.0, "in %d descents it goes the way the page said" % runs, "%s against %s" % [got, o])
	check(grades.size() == 2 and int(grades.get("A", 0)) > int(grades.get("S", 0)) and int(grades.get("S", 0)) > 0, "the bottom gives A, and less often S", str(grades))
	var one: Array = _again(d, 7, "bottom")
	var two: Array = _again(d, 7, "bottom")
	check(one[1] == two[1] and bytes(one[0]) == bytes(two[0]), "the same save goes the same way")


func _coming_back() -> void:
	var s: GameSession = _altar(1724)
	var d: Dictionary = s.to_dict()
	var cut: GameSession = null
	var empty: GameSession = null
	for i: int in 200:
		var r: Array = _again(d, i, "bottom")
		if r[1]["result"] == "awake" and cut == null:
			cut = r[0]
		if r[1]["result"] == "nothing" and empty == null:
			empty = r[0]
	var h: HeroData = cut.heroes[0]
	check(h.engraving_awake and h.dormant_engraving != "" and h.stress > s.heroes[0].stress and h.sanity < s.heroes[0].sanity, "one comes back with something cut into them, and shaken")
	check(not cut.seek_engraving(h.hero_id, "shelf")["ok"] and cut.codex.any(func(p: Dictionary) -> bool: return p.get("from", "") == h.dormant_engraving), "one is all there is room for, and the Archive gets its page")
	check(not cut.seek_engraving(cut.heroes[1].hero_id, "shelf")["ok"], "the altar rests afterwards")
	cut.clock.hours += int(AltarDescent.rules()["rest_hours"])
	same(cut.seek_problem(cut.heroes[1].hero_id, "shelf"), "", "and then somebody else can be asked")
	var back: HeroData = GameSession.from_dict(cut.to_dict()).heroes[0]
	check(back.engraving_awake and back.dormant_engraving == h.dormant_engraving and int(back.feats["altar_cut_day"]) == int(h.feats["altar_cut_day"]), "it is saved with them")
	h = empty.heroes[0]
	check(not h.engraving_awake and h.stress > s.heroes[0].stress, "one comes back with nothing, and it cost the same")
	# What sleeps in them
	s.heroes[0].dormant_engraving = "last_door"
	var strong: Dictionary = s.to_dict()
	s.heroes[0].dormant_engraving = "salt_skin"
	var weak: Dictionary = s.to_dict()
	var kept: Dictionary = {}
	for i: int in 60:
		for w: Array in [["strong", strong], ["weak", weak]]:
			var r: Dictionary = _again(w[1], i, "shelf")[1]
			if r["result"] == "awake":
				kept.get_or_add(w[0], {})[r["engraving"]] = true
	same((kept["strong"] as Dictionary).keys(), ["last_door"], "something stronger that slept in them answers first")
	check(not (kept["weak"] as Dictionary).has("salt_skin") and (kept["weak"] as Dictionary).size() > 1, "something weaker is cut over")


func _dying() -> void:
	var s: GameSession = _altar(1725)
	s.bonds.ties.clear()
	s.bonds.bind(s.heroes[0], s.heroes[1], "bonded", "Shared Work", "x")
	var h: HeroData = s.heroes[0]
	var d: Dictionary = s.to_dict()
	var after: GameSession = null
	var r: Dictionary = {}
	for i: int in 200:
		var one: Array = _again(d, i, "bottom")
		if one[1]["result"] == "dead":
			after = one[0]
			r = one[1]
			break
	check(after != null and after.hero(h.hero_id) == null, "some do not come back")
	var row: Dictionary = after.memorial.of(h.hero_id)
	check(row.get("cause", "") == AltarDescent.rules()["cause"] and row["how"] == r["line"] and (row["mourners"] as Array).size() == 4, "the Archive has the name, how it was, and who took it how", str(row))
	var o: HeroData = after.heroes[0]
	check(o.hero_id == s.heroes[1].hero_id and int(after.mourning.get(o.hero_id, 0)) > 0 and o.last_lost == h.given_name(), "their friend mourns them by name")
	check(o.loyalty < s.heroes[1].loyalty - 20.0, "and does not forgive you soon", "%.1f, was %.1f" % [o.loyalty, s.heroes[1].loyalty])
	check(after.bonds.bonded_partners(h.hero_id).is_empty(), "no tie hangs in the air")
	check(after.citadel.armory.any(func(w: Dictionary) -> bool: return w.get("owner_id", "") == h.hero_id) and after.memorial.recovered.is_empty(), "their weapon hangs on the rack with their name")
	check(GameSession.from_dict(after.to_dict()).hero(h.hero_id) == null, "and loading the save does not bring them back")


func _old_saves() -> void:
	var s: GameSession = account(1726)
	var h: HeroData = s.heroes[0]
	h.dormant_engraving = "iron_oath"
	h.engraving_awake = true
	h.personality_traits.clear()
	var d: Dictionary = s.to_dict()
	(d["cursors"] as Dictionary).erase("ENGRAVE")
	var back: HeroData = GameSession.from_dict(d).heroes[0]
	check(back.engraving_awake and back.effect("steady_aura") >= 10.0 and Traits.times(back, "resents") > 1.4, "somebody from an older save keeps theirs, and now it has its price too")
	h.dormant_engraving = "something_removed"
	same([EngravingData.adds(h, "power"), EngravingData.life_times(h, "stress"), EngravingData.find(h.dormant_engraving)], [0.0, 1.0, null], "one that is not in the table does nothing, and does no harm")


# ------------------------------------------------------------------ what is said

func _said(c: Node) -> String:
	var out: String = ""
	for n: Node in c.find_children("*", "Label", true, false):
		out += (n as Label).text + "\n"
	for n: Node in c.find_children("*", "Button", true, false):
		out += (n as Button).text + "\n"
	return out


func _screens() -> void:
	var g: Node = suite.root.get_node("GameState")
	var s: GameSession = _altar(1727)
	s.bonds.ties.clear()
	s.bonds.bind(s.heroes[0], s.heroes[1], "bonded", "Shared Work", "x")
	var h: HeroData = s.heroes[0]
	g.session = s
	g.autosave = false
	g.paused = true
	var page: BloodlineOverlay = BloodlineOverlay.new()
	page.picked = h.hero_id
	suite.root.add_child(page)
	await suite.process_frame
	var o: Dictionary = AltarDescent.odds(h, "bottom")
	check(_said(page).contains("%d in 100 die" % o["dead"]), "the odds of dying stand beside the choice")
	page._depth = "bottom"
	page._show()
	await suite.process_frame
	var text: String = _said(page)
	check(text.contains("%d%%" % o["dead"]) and text.contains("Dead is dead") and text.contains("%d%%" % o["nothing"]), "and again, in full, before anybody goes")
	check(text.contains(AltarDescent.plea(h, s.heroes[1])) and text.contains("Not today"), "their friend is heard, and there is a way back")
	check(text.contains("Takes: "), "what may be cut into them is shown with its price")
	same(s.heroes.size(), 5, "nothing has happened yet")
	page.queue_free()
	h.dormant_engraving = "glass_crown"
	h.engraving_awake = true
	var lines: Control = HeroDossierPanel.engraving(h)
	var said: String = _said(lines)
	check(said.contains("Glass Crown") and said.contains("Grade S") and said.contains("Gives: +35% power") and said.contains("Takes: A quarter less health"), "the dossier has the grade, the gift and the price", said)
	lines.free()
	await suite.process_frame
	g.session = null
	g.paused = false
	g.autosave = true
