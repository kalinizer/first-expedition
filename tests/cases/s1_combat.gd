extends TestCase


func title() -> String:
	return "Stage 1: combat depth"


func run() -> void:
	_old_saves()
	_places()
	_formations()
	_paths()
	_ambush()
	_aggro()
	_broken_blades()
	_boss_parts()
	_shop()
	_anomaly()
	_post()
	_mock()
	_deeds()
	_saved_plans()
	finished = true


func _old_saves() -> void:
	var r: Dictionary = IronmanSerializer.read("res://tests/fixtures/save_0_1_raid.sav")
	same(r["status"], IronmanSerializer.Status.OK, "a save from 0.1, taken in the middle of a fight, opens")
	var s: GameSession = GameSession.from_dict(r["data"])
	var n: int = 0
	while s.raid.outcome == "" and n < 20000:
		s.raid.tick()
		n += 1
	check(s.raid.outcome != "" and s.finish_expedition()["ok"], "and that fight can be played to its end")


static func play(sim: CombatSimulator, seconds: float) -> void:
	for i: int in int(seconds / CombatSimulator.DT):
		if sim.outcome == "":
			sim.tick()


func _places() -> void:
	var total: float = 0.0
	# One fight can come to 20% and the next to none, so six of them say little. The limit is the same as it always was
	for i: int in 24:
		total += OverlapRun.hero_share(raid(100 + i * 37, 1 + i % 3))
	check(total / 24.0 < 0.06, "people keep to places where the camera sees them", "%.1f%% more than half covered" % (total / 24.0 * 100.0))
	# Four fighters on one target end up on four different places
	var s: GameSession = raid(140, 3)
	var boss: CombatUnit = s.raid.the_boss()
	for m: CombatUnit in s.raid.living(1):
		m.dead = m != boss
	boss.max_hp = 1.0e6
	boss.hp = boss.max_hp
	boss.guard = 0.0
	for u: CombatUnit in s.raid.living(0):
		u.max_hp = 1.0e6
		u.hp = u.max_hp
	play(s.raid, 9.0)
	var taken: Dictionary = {}
	var twice: int = 0
	for u: CombatUnit in s.raid.living(0):
		var k: String = "%s %d" % [u.style == "melee", u.slot]
		twice += int(taken.has(k) and u.slot >= 0)
		taken[k] = true
	same(twice, 0, "no two people make for the same place round the boss")


## A fight with a plan. Everyone willing, floors open, the Tactical Post built.
static func planned(seed_value: int, floor_num: int, plan: Callable, anomaly: bool = false) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	s.citadel.levels["tactics"] = 1
	s.floors_cleared = floor_num - 1
	s.heroes[0].is_anomaly = anomaly
	for h: HeroData in s.heroes:
		h.loyalty = 90.0
	var r: Dictionary = s.start_expedition(floor_num, ids(s), s.heroes[0].hero_id, plan.call(ids(s)))
	return s if r["ok"] else null


static func shape(name: String) -> Callable:
	return func(_who: Array[String]) -> Dictionary: return {"formation": name, "groups": [], "aggro": {}}


func _formations() -> void:
	var seen: Dictionary = {}
	for f: String in CombatSimulator.FORMATIONS:
		var sim: CombatSimulator = planned(151, 1, shape(f)).raid
		var where: Array = []
		var closest: float = INF
		for u: CombatUnit in sim.living(0):
			where.append(u.pos.snappedf(0.1))
			for o: CombatUnit in sim.living(0):
				if o != u:
					closest = minf(closest, o.pos.distance_to(u.pos))
		check(closest > 0.8, "%s: nobody starts inside somebody else" % f, "%.2f m" % closest)
		var worst: float = INF               # whatever the squad carries
		for k: int in 12:
			var other: CombatSimulator = planned(160 + k, 1, shape(f)).raid
			for u: CombatUnit in other.living(0):
				for o: CombatUnit in other.living(0):
					if o != u:
						worst = minf(worst, o.pos.distance_to(u.pos))
		check(worst > 0.8, "%s: nor in twelve other worlds" % f, "%.2f m" % worst)
		seen[str(where)] = f
	same(seen.size(), 4, "the four formations are four different shapes")
	# Five fighters in a line stand abreast, with nobody doubled up at the end
	var s: GameSession = account(152)
	calm(s)
	for h: HeroData in s.heroes:
		h.weapon["kind"] = "axe"
	s.citadel.levels["tactics"] = 1
	s.start_expedition(1, ids(s), s.heroes[0].hero_id, shape("line").call([] as Array[String]))
	var rows: Array = s.raid.living(0).map(func(u: CombatUnit) -> float: return snappedf(u.pos.y - 6.5, 0.1))
	rows.sort()
	same(rows, [-3.2, -1.6, 0.0, 1.6, 3.2], "five fighters abreast")
	# What each is worth
	var hurt: Dictionary = {}
	for f: String in ["loose", "line"]:
		var sim: CombatSimulator = planned(153, 1, shape(f)).raid
		var t: CombatUnit = sim.living(0)[0]
		var by: CombatUnit = sim.living(1)[0]
		t.dodge = 0.0
		t.block = 0.0
		var from: float = t.hp
		sim._hurt(t, 50.0, by, true)
		hurt[f] = from - t.hp
	near(hurt["line"] / hurt["loose"], 0.82, "a line takes 18% less", 0.001)
	var dealt: Dictionary = {}
	for f: String in ["loose", "wedge"]:
		var sim: CombatSimulator = planned(154, 1, shape(f)).raid
		var m: CombatUnit = sim.living(1)[0]
		m.armor = 0.0
		var from: float = m.hp
		sim._strike(sim.living(0)[0], m, 1.0)
		dealt[f] = from - m.hp
	near(dealt["wedge"] / dealt["loose"], 1.25, "a wedge opens 25% harder", 0.001)


func _paths() -> void:
	var there: Vector2 = Vector2(4.0, 2.2)
	var s: GameSession = planned(161, 1, func(who: Array[String]) -> Dictionary:
		return {"formation": "loose", "groups": [{"heroes": [who[0], who[1]], "path": [there], "ambush": false}], "aggro": {}})
	var walker: CombatUnit = s.raid.unit(0)
	for m: CombatUnit in s.raid.living(1):
		m.speed = 0.0                    # far away and staying there
	var nearest: float = INF
	for i: int in 160:
		s.raid.tick()
		nearest = minf(nearest, walker.pos.distance_to(there))
	check(nearest < 0.7, "a group walks the way that was drawn for it", "%.2f m" % nearest)
	same(walker.path_i, -1, "and then thinks for itself")
	var t: GameSession = planned(161, 1, func(who: Array[String]) -> Dictionary:
		return {"formation": "loose", "groups": [{"heroes": who, "path": [Vector2(2, 2), Vector2(2, 11), Vector2(2, 2), Vector2(2, 11)], "ambush": false}], "aggro": {}})
	play(t.raid, 14.0)
	check(t.raid.living(0).all(func(u: CombatUnit) -> bool: return u.path_i == -1), "contact ends the path, wherever it was going")
	var o: GameSession = planned(161, 1, func(who: Array[String]) -> Dictionary:
		return {"formation": "loose", "groups": [{"heroes": who, "path": [Vector2(2, 2)], "ambush": true}], "aggro": {}})
	play(o.raid, 2.0)
	o.raid.issue_tactical_arrow(o.raid.unit(0).pos, Vector2(8, 8))
	check(o.raid.unit(0).path_i == -1 and not o.raid.unit(0).hidden, "an order comes before the plan")


func _ambush() -> void:
	var s: GameSession = planned(171, 1, func(who: Array[String]) -> Dictionary:
		return {"formation": "loose", "groups": [{"heroes": [who[0], who[1]], "path": [Vector2(4.5, 3.0)], "ambush": true}], "aggro": {}})
	var sim: CombatSimulator = s.raid
	var hid: bool = false
	var chased: bool = false
	var sprung: Dictionary = {}
	while sim.outcome == "" and sprung.is_empty() and sim.time < 60.0:
		sim.tick()
		var a: CombatUnit = sim.unit(0)
		hid = hid or a.hidden
		for m: CombatUnit in sim.living(1):
			chased = chased or (a.hidden and m.target == a.uid and m.windup >= 0.0)
		for e: Dictionary in sim.events:
			if e["t"] == "ambush_sprung":
				sprung = e
	check(hid and not chased, "people lying in wait are not seen and not attacked")
	check(not sprung.is_empty(), "the ambush is sprung")
	check((sprung.get("uids", []) as Array).size() >= 1 and sim.unit(sprung["uids"][0]).ambush > 0.0, "and its bonus runs")
	check(sim.timeline.any(func(e: Dictionary) -> bool: return e["kind"] == "ambush_sprung"), "the debrief will tell of it")
	var m: CombatUnit = sim.living(1)[0]
	var u: CombatUnit = sim.unit(sprung["uids"][0])
	u.crit = 0.0
	var state: int = sim.rng.state
	var from: float = m.hp
	m.armor = 0.0
	sim._strike(u, m, 1.0)
	var hard: float = from - m.hp
	m.dead = false
	m.hp = from
	u.ambush = 0.0
	sim.rng.state = state
	sim._strike(u, m, 1.0)
	near(hard / (from - m.hp), 1.4, "40% harder from an ambush", 0.001)
	# Nobody waits for ever
	var t: GameSession = planned(172, 1, func(who: Array[String]) -> Dictionary:
		return {"formation": "loose", "groups": [{"heroes": who, "path": [Vector2(2.2, 2.0)], "ambush": true}], "aggro": {}})
	while t.raid.outcome == "" and t.raid.time < 240.0:
		t.raid.tick()
	check(t.raid.outcome != "", "a squad that hides altogether still finishes the fight")


func _aggro() -> void:
	var want: Dictionary = {}
	for how: String in ["nearest", "ranged", "weakest", "boss", "guard"]:
		var s: GameSession = planned(181, 3, func(who: Array[String]) -> Dictionary:
			return {"formation": "loose", "groups": [], "aggro": {who[1]: how}})
		var sim: CombatSimulator = s.raid
		var u: CombatUnit = sim.unit(1)
		for m: CombatUnit in sim.living(1):
			m.pos = u.pos + (Vector2(4.4, 0) if m.boss else Vector2(1.5, 0))
			m.target = -1
		var bow: CombatUnit = sim._spawn("slinger", u.pos + Vector2(3.0, 0.5))
		var weak: CombatUnit = sim._spawn("goblin", u.pos + Vector2(3.0, -0.5))
		weak.hp = 1.0
		var chaser: CombatUnit = sim._spawn("goblin", u.pos + Vector2(3.0, 1.0))
		chaser.target = 0
		sim.unit(0).leader = true
		sim.unit(0).pos = chaser.pos
		u.hero.personality_traits.clear()
		u.style = "melee"
		var t: CombatUnit = sim._choose_for_hero(u, sim.living(1))
		want[how] = "ranged" if t == bow else "weakest" if t == weak else "boss" if t.boss else "guard" if t == chaser else "nearest"
	same(want, {"nearest": "nearest", "ranged": "ranged", "weakest": "weakest", "boss": "boss", "guard": "guard"}, "each priority picks its own target")


func _broken_blades() -> void:
	var s: GameSession = raid(191)
	var sim: CombatSimulator = s.raid
	var u: CombatUnit = sim.unit(0)
	var stress: float = u.hero.stress
	u.hero.equipped_weapon_durability = 0.1
	sim._wear(u, 1.0)
	check(u.hero.weapon_broken() and u.hero.stress > stress, "a weapon breaks, and it frightens")
	sim._refresh(u)
	var bare: float = u.power
	check(u.reach <= 1.3 and u.style == "melee", "bare hands reach no further than arms do")
	sim.ground_weapons.append({"kind": "axe", "look": "main_axe", "pos": u.pos + Vector2(1.5, 0)})
	play(sim, 2.0)
	check(u.scavenged == "main_axe" and u.power > bare, "they pick up what a goblin dropped, and it is better than nothing", u.scavenged)
	check(sim.ground_weapons.is_empty(), "and it is no longer on the ground")
	u.scavenged_hits = 1
	u.target = sim.living(1)[0].uid
	u.pos = sim.living(1)[0].pos + Vector2(-1, 0)
	sim._land(u)
	same(u.scavenged, "", "goblin work does not last")
	sim._kill_monster(sim.living(1)[0], u)
	same(int(u.hero.feats.get("bare_kills", 0)), 1, "a kill with empty hands is remembered")
	var dead: int = 0
	for i: int in 3:
		var t: GameSession = raid(192 + i)
		while t.raid.outcome == "":
			t.raid.tick()
		dead = maxi(dead, t.raid.ground_weapons.size())
	check(dead >= 3, "the dead leave weapons lying about", str(dead))


func _boss_parts() -> void:
	var sim: CombatSimulator = raid(201, 3).raid
	var boss: CombatUnit = sim.the_boss()
	same(sim.boss_parts.map(func(p: Dictionary) -> String: return p["id"]), ["shield", "helm", "arm"], "shield, helm and cleaver arm")
	var archer: CombatUnit = sim.unit(0)
	boss.max_hp = 1.0e6
	boss.hp = boss.max_hp
	boss.guard = 1.0
	boss.facing = Vector2.LEFT
	archer.style = "melee"
	archer.pos = boss.pos + Vector2(-1.5, 0)
	for i: int in 60:
		archer.hero.weapon["kind"] = "axe"
		sim._strike(archer, boss, 1.0)
		if bool(sim.boss_parts[0]["broken"]):
			break
	check(bool(sim.boss_parts[0]["broken"]) and boss.guard == 0.0, "blows from the front break the gate")
	var power: float = boss.power
	archer.pos = boss.pos + Vector2(1.5, 0)
	for i: int in 200:
		sim._strike(archer, boss, 1.0)
	check(bool(sim.boss_parts[2]["broken"]) and not bool(sim.boss_parts[1]["broken"]), "blows from behind cripple the arm and leave the helm")
	near(boss.power / power, 0.88, "a crippled arm hits less hard")
	near(sim.part_factor("slam"), 0.65, "and slams less hard")
	sim._break_part(boss, sim.boss_parts[1], archer)
	near(sim.part_factor("roar"), 0.5, "without the helm the roar is half of what it was")
	near(sim.part_factor("shot_damage"), 1.15, "and arrows find his face")
	check(sim.timeline.filter(func(e: Dictionary) -> bool: return e["kind"] == "part").size() == 2, "both go into the debrief")


func _shop() -> void:
	var s: GameSession = raid(211)
	var sim: CombatSimulator = s.raid
	s.citadel.gems = 1000
	var u: CombatUnit = sim.unit(0)
	check(not s.buy_in_raid("healing_draught", u.pos)["ok"] and s.citadel.gems == 1000, "nobody hurt, nothing sold")
	u.hp = u.max_hp * 0.3
	check(s.buy_in_raid("healing_draught", u.pos)["ok"], "a draught lands")
	near(u.hp, u.max_hp * 0.7, "and gives back 40%", 0.5)
	check(s.citadel.gems == 1000 and s.citadel.stock["healing_potion"] == 0, "off the shelf, not for Gems")
	check(not s.buy_in_raid("antidote_craft", u.pos)["ok"] and s.citadel.gems == 1000, "no cure is sold where nothing is poisoned")
	check(not s.buy_in_raid("spare_weapons", u.pos)["ok"], "no blades for people who have theirs")
	u.hero.equipped_weapon_durability = 0.0
	check(s.buy_in_raid("spare_weapons", u.pos)["ok"] and not u.hero.weapon_broken(), "a broken weapon is replaced")
	u.panic = 4.0
	s.buy_in_raid("nerve_draught", u.pos)
	same(u.panic, 0.0, "the nerve draught ends a panic")
	var speed: float = u.speed
	s.buy_in_raid("basic_riding", u.pos)
	check(u.speed > speed * 1.15, "riding makes everyone quicker")
	sim._tick_mind(u, 0.0, 0.0)
	var fear: float = u.fear
	s.buy_in_raid("torch_mastery", u.pos)
	sim._tick_mind(u, 0.0, 0.0)
	check(u.fear <= maxf(0.0, fear - 8.0), "torchlight keeps fear down", "%.1f then %.1f" % [fear, u.fear])
	s.citadel.stock["barricade"] = 1
	var gems: int = s.citadel.gems
	var wall_at: Vector2 = Vector2(9, 6.5)
	check(s.buy_in_raid("field_barricade", wall_at)["ok"] and s.citadel.gems == gems and s.citadel.stock["barricade"] == 0, "a barricade from the workshop shelf costs no Gems")
	check(not s.buy_in_raid("field_barricade", wall_at + Vector2(0, 2))["ok"], "one of each in a raid")
	var m: CombatUnit = sim.living(1)[0]
	for o: CombatUnit in sim.living(1):
		o.dead = o != m
	for h: CombatUnit in sim.living(0):
		h.pos = Vector2(3, 6.5)
		h.stagger = 99.0
	m.pos = Vector2(11, 6.5)
	play(sim, 6.0)
	check(m.pos.x > 9.5 and float(sim.structures[0]["hp"]) < float(sim.structures[0]["max_hp"]), "a goblin stops to hack at it", "x %.1f" % m.pos.x)
	sim._hit_structure(0, 1.0e5)
	play(sim, 3.0)
	check(m.pos.x < 9.0, "and comes through when it falls")


func _anomaly() -> void:
	var plain: CombatSimulator = planned(221, 1, shape("loose")).raid
	var led: CombatSimulator = planned(221, 1, shape("loose"), true).raid
	near(plain.arrow_cost(), 25.0, "an arrow costs 25")
	near(led.arrow_cost(), 18.0, "18 when the Anomaly passes it on")
	for sim: CombatSimulator in [plain, led]:
		sim.ctl.ce = 0.0
	check(not plain.issue_tactical_arrow(plain.unit(0).pos, Vector2(3, 3))["ok"] and plain.order_problem() != "", "no energy, no order")
	check(led.order_problem() == "", "unless the Anomaly leads")
	var r: Dictionary = led.issue_tactical_arrow(led.unit(0).pos, Vector2(3, 3))
	check(r["ok"] and r["relayed"] and not (r["obeyed"] as Array).is_empty(), "they pass it on, and people go")
	check(not led.issue_tactical_arrow(led.unit(0).pos, Vector2(3, 3))["ok"], "but not twice in a row")
	play(led, InterferenceController.RELAY_COOLDOWN + 0.2)
	led.ctl.ce = 0.0
	check(led.order_problem() == "", "a while later they can again")
	# The danger people overlook when it is the Anomaly who asks
	if led.living(1).is_empty():
		led._spawn("goblin", Vector2(14, 6))       # they may have won by now
	var danger: float = led.danger_at(led.living(1)[0].pos)
	check(danger > 0.0, "there is danger next to a goblin")
	led.unit(0).dead = true
	check(led.order_problem() != "", "when the Anomaly falls, so does the line to you")


func _post() -> void:
	var s: GameSession = account(231)
	calm(s)
	s.citadel.levels["tactics"] = 5
	s.start_expedition(1, ids(s), s.heroes[0].hero_id)
	near(s.raid.arrow_cost(), 19.0, "a level 5 Tactical Post brings an arrow down to 19")
	near(s.raid.ctl.flare_rest(), 11.0, "and a flare back in 11 seconds")
	var again: GameSession = GameSession.from_dict(s.to_dict())
	near(again.raid.arrow_cost(), 19.0, "and a reload remembers it")


func _mock() -> void:
	for side: String in ["heroes", "monsters"]:
		var s: GameSession = account(241)
		calm(s)
		s.citadel.levels["tactics"] = 1
		s.heroes[0].is_anomaly = true
		var twin: GameSession = GameSession.from_dict(bytes_to_var(bytes(s)))
		var stores: Dictionary = s.citadel.to_dict()
		s.last_mock_day = s.clock.day()     # so that not even the first lesson of the day counts
		check(s.start_mock(1, ids(s), s.heroes[0].hero_id, {}, side)["ok"], "a practice fight as the %s" % side)
		var sim: CombatSimulator = s.raid
		var foe: CombatUnit = sim.living(1)[0]
		var r: Dictionary = sim.issue_tactical_arrow(foe.pos, foe.pos + Vector2(0, 3))
		same((r["obeyed"] as Array).has(foe.uid), side == "monsters", "side %s: arrows move that side" % side)
		near(sim.arrow_cost(), 25.0 if side == "monsters" else 18.0, "side %s: the Anomaly helps only their own" % side)
		check(not s.buy_in_raid("nerve_draught", Vector2.ZERO)["ok"] and not s.emergency_evacuate()["ok"], "no shop and no way out on a table")
		while sim.outcome == "":
			sim.tick()
		var hours: int = s.clock.hours
		check(s.finish_expedition()["ok"] and s.memorial.fallen.is_empty(), "nobody is buried after it")
		same(s.clock.hours, hours + 1, "it takes an hour")
		twin.advance_hour()                 # the same hour, without the fight
		check(s.heroes.map(func(h: HeroData) -> Dictionary: return h.to_dict()) == twin.heroes.map(func(h: HeroData) -> Dictionary: return h.to_dict()),
			"and everyone is exactly as an hour of rest would have left them")
		check(s.citadel.gold == stores["gold"] and s.citadel.gems == stores["gems"] and s.floors_cleared == 0, "nothing is won either")


func _deeds() -> void:
	var s: GameSession = raid(251, 3)
	var sim: CombatSimulator = s.raid
	var u: CombatUnit = sim.unit(0)
	var h: HeroData = u.hero
	h.fused_skills.clear()
	h.skill_proficiencies.merge({"pain_tolerance": 12 * 15, "combat_instinct": 12 * 6, "focus": 12 * 6}, true)
	u.hp = u.max_hp * 0.2
	for i: int in 4:
		sim._kill_monster(sim._spawn("goblin", Vector2(20, 3)), u)
	check(h.fused_skills.has("berserk"), "four kills at the edge of death wake Berserk")
	var friend: CombatUnit = sim.unit(1)
	s.bonds.ties.clear()
	s.bonds.bind(h, friend.hero, "bonded", "Test", "")
	var cap: int = h.level_cap()
	var chamber: int = h.promotion_level()
	sim._kill_hero(friend, "a test")
	check(h.fused_skills.has("exceed"), "a friend falling in front of the boss wakes Exceed")
	same([h.level_cap() - cap, h.promotion_level() - chamber], [5, 0], "five levels past the limit, and the Chamber asks for no more than before")
	var mind: float = h.sanity
	s.bonds.bind(h, sim.unit(2).hero, "bonded", "Test", "")
	sim._kill_hero(sim.unit(2), "a test")
	near(h.sanity, mind, "after that a death costs no sanity")
	h.equipped_weapon_durability = 0.0
	sim._refresh(u)
	var bare: float = u.power
	for i: int in 2:
		sim._kill_monster(sim._spawn("goblin", Vector2(20, 3)), u)
	check(h.fused_skills.has("indomitability"), "two kills with bare hands wake Indomitability")
	sim._refresh(u)
	near(u.power / bare, 1.8, "and bare hands hit 80% harder", 0.001)
	# Outliving an ambush
	h.fused_skills.append("sword_shield_technique")
	h.equipped_weapon_durability = 100.0
	u.cornered = false
	var lurker: CombatUnit = sim._spawn("goblin", Vector2(20, 3))
	lurker.lurker = true
	u.hp = u.max_hp * 0.21
	sim._hurt(u, u.max_hp * 0.05 + u.armor, lurker, true)
	check(u.cornered, "an ambush that nearly kills someone is noted")
	sim._kill_monster(lurker, u)
	check(h.fused_skills.has("intermediate_sword"), "outliving it wakes the Intermediate Sword Technique")
	for row: Dictionary in Tables.table("skills")["fusions"]:
		check(str(row["text"]) != "" and (row["effects"] as Dictionary).size() > 0, "%s says what it does" % row["name"])


func _saved_plans() -> void:
	var s: GameSession = planned(261, 2, func(who: Array[String]) -> Dictionary:
		return {"formation": "wedge", "groups": [{"heroes": [who[0], who[1]], "path": [Vector2(6, 3), Vector2(9, 3)], "ambush": true}], "aggro": {who[2]: "ranged"}}, true)
	play(s.raid, 9.0)
	var t: GameSession = GameSession.from_dict(bytes_to_var(bytes(s)))
	for i: int in 1200:
		s.raid.tick()
		t.raid.tick()
	check(bytes(s) == bytes(t), "a planned fight reloaded in the middle goes on exactly the same")
