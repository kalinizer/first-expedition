extends TestCase


func title() -> String:
	return "Node 3: housing, synthesis, promotion, forge and treatment"


func run() -> void:
	_housing()
	_synthesis()
	_promotion()
	_forge()
	_treatment()
	_levy()
	_decisions()
	finished = true


func _housing() -> void:
	same(CitadelState.new().housing_cap(), 8, "the Barracks have 8 beds")
	var s: GameSession = account(11, 8)
	check(s.heroes.size() == 8 and not s.overcrowded(), "eight people fit")
	s.citadel.gold = 5000
	check(s.summon("normal")["ok"] and s.heroes.size() == 9 and s.overcrowded(), "a ninth can be pulled, and sleeps on the floor")
	var r: Dictionary = s.summon("normal")
	check(not r["ok"] and s.heroes.size() == 9 and s.citadel.gold == 4000, "a tenth cannot, and costs nothing")
	check(s.dismiss(s.heroes[0].hero_id)["ok"] and s.heroes.size() == 8 and s.can_summon("normal") == "", "making room opens the plaza again")
	s.citadel.gold = 999
	check(not s.summon("normal")["ok"] and s.citadel.gold == 999, "999 Gold is not enough for a 1,000 Gold pull")
	s.citadel.gems = 500
	check(s.summon("advanced")["ok"] and s.citadel.gems == 0, "an Advanced pull costs 500 Gems")
	s.dismiss(s.heroes[0].hero_id)
	for h: HeroData in s.heroes:
		h.station = "barracks"
	var sent: int = 0
	for h: HeroData in s.heroes:
		sent += int(s.assign_hero_to_station(h.hero_id, "smithy")["ok"])
	same(sent, s.citadel.slots("smithy"), "a workshop takes only as many people as it has posts")
	check(not s.assign_hero_to_station(s.heroes[0].hero_id, "nowhere")["ok"], "nobody can be sent to a place that does not exist")


func _synthesis() -> void:
	var a: GameSession = account(21)
	var b: GameSession = account(21)
	var host: HeroData = a.heroes[0]
	var fodder: HeroData = a.heroes[1]
	var f: Dictionary = SynthesisEngine.forecast(host, fodder, a.bonds)
	var sanity: float = host.sanity
	var before: Dictionary = {}
	for k: String in SynthesisEngine.STATS:
		before[k] = float(host.get(k))
	var level: int = host.level
	var witness: float = a.heroes[3].stress
	var trust: float = a.heroes[3].loyalty
	var r: Dictionary = a.commit_synthesis(host.hero_id, fodder.hero_id)
	b.commit_synthesis(b.heroes[0].hero_id, b.heroes[1].hero_id)
	check(r["ok"] and a.hero(fodder.hero_id) == null and a.heroes.size() == 4 and not a.squad_objections([host.hero_id] as Array[String], "").has(fodder.hero_id), "the one used up is gone from the roster for good")
	check(a.memorial.fallen.size() == 1 and a.memorial.fallen[0]["id"] == fodder.hero_id, "and their name is in the Archive")
	near(sanity - host.sanity, f["sanity"], "sanity falls by exactly what the forecast said")
	near(a.citadel.lobby_panic, f["panic"], "panic rises by exactly what the forecast said")
	check(a.heroes[2].stress > witness and a.heroes[2].loyalty < trust, "everyone who watched is more afraid and trusts less")
	var in_range: bool = true
	for k: String in SynthesisEngine.STATS:
		var g: float = float(r["stats"][k])
		in_range = in_range and g >= float(f["stats"][k][0]) - 0.001 and g <= float(f["stats"][k][1]) + 0.001 and float(host.get(k)) >= float(before[k]) + g - 0.001
	check(in_range and float(r["share"]) >= 0.35 and float(r["share"]) <= 0.60, "attributes gained are inside the forecast, from a 35% to 60% share")
	check(host.level > level or host.experience > 0, "and there is experience in it")
	check(r["fragment"] != "" and int(host.skill_proficiencies.get(r["fragment"], 0)) > 0, "one skill fragment comes across")
	check(bytes(a) == bytes(b), "the same seed and the same choice give the same result, to the byte")
	check(not a.commit_synthesis(host.hero_id, host.hero_id)["ok"] and not a.commit_synthesis(host.hero_id, fodder.hero_id)["ok"], "nobody can be fed to themselves, or used twice")
	check(a.synthesis_problem(host, host) != "" and a.synthesis_problem(host, null) != "" and a.synthesis_problem(host, a.heroes[2]) == "", "the Pad gives its reason before anybody is chosen for good")
	var hard: GameSession = account(21, 5, "Hardcore")
	var expect: float = float(SynthesisEngine.forecast(hard.heroes[0], hard.heroes[1], hard.bonds)["panic"]) * 1.25
	hard.commit_synthesis(hard.heroes[0].hero_id, hard.heroes[1].hero_id)
	near(hard.citadel.lobby_panic, minf(expect, 100.0), "on Hardcore panic spreads 25% further")
	var c: GameSession = account(21)
	check(SynthesisEngine.sanity_cost(c.heroes[0], c.heroes[2], c.bonds) >= SynthesisEngine.sanity_cost(c.heroes[0], c.heroes[2], SocialBondManager.new()) + 10.0, "using up a friend costs far more sanity")


static func ready_for_trial(s: GameSession) -> HeroData:
	var h: HeroData = s.heroes[0]
	h.level = h.level_cap()
	h.skill_proficiencies[h.main_skill()] = maxi(180, int(h.skill_proficiencies[h.main_skill()]))
	s.citadel.stones = 50             # enough for any star, see StarRoad.price()
	return h


func _promotion() -> void:
	var s: GameSession = account(22)
	var h: HeroData = s.heroes[0]
	h.level = 1
	s.citadel.stones = 9
	check(not s.start_promotion(h.hero_id)["ok"] and s.citadel.stones == 9, "level 1 is turned away and no stone is spent")
	ready_for_trial(s)
	h.skill_proficiencies[h.main_skill()] = 0
	check(not s.start_promotion(h.hero_id)["ok"], "so is someone who never learned their weapon")
	ready_for_trial(s)
	s.citadel.stones = 0
	check(not s.start_promotion(h.hero_id)["ok"], "so is an account without stones")

	var won: GameSession = null
	var lost: GameSession = null
	for i: int in 60:
		var t: GameSession = account(500 + i)
		var who: HeroData = ready_for_trial(t)
		var star: int = who.star_rank
		t.start_promotion(who.hero_id)
		if t.trial["success"] and won == null:
			won = t
			check(who.star_rank == star + 1 and t.hero(who.hero_id) != null and who.origin_memory >= 0.29, "a survivor has one more star and remembers more")
		elif not t.trial["success"] and lost == null:
			lost = GameSession.from_dict(t.to_dict())
			t.conclude_promotion()
			check(t.hero(who.hero_id) == null and t.memorial.fallen.size() == 1 and t.memorial.recovered.is_empty(), "a failure is dead, and nothing comes back from the room")
	check(won != null and lost != null, "60 trials contain both outcomes")
	var tel: bool = true
	for t: GameSession in [won, lost]:
		var beats: Array = t.trial["beats"]
		tel = tel and beats.size() >= 3 and beats.size() <= PromotionEngine.BEATS
		for b: Dictionary in beats:
			tel = tel and int(b["bpm"]) >= 70 and int(b["bpm"]) <= 190 and float(b["mana"]) >= 0.0 and float(b["mana"]) <= 1.0 and str(b["text"]).length() > 5
	check(tel, "the chamber reports a pulse, mana and a line of log for every beat")
	var end_will: float = float((lost.trial["beats"] as Array)[-1]["will"])
	check(end_will <= 0.0 or float((lost.trial["beats"] as Array)[-1]["foe"]) >= 40.0, "and the readings are the real trial: a failure ends in failing signs")
	check(won.busy() != "" and not won.summon("normal")["ok"], "while the doors are shut nothing else can be ordered")
	var again: GameSession = GameSession.from_dict(won.to_dict())
	check(var_to_bytes(again.trial) == var_to_bytes(won.trial), "the result is in the save before it is shown, so restarting cannot change it")
	check(won.conclude_promotion()["ok"] and won.busy() == "", "opening the doors frees the settlement")
	var low: HeroData = account(23).heroes[0]
	low.growth_ceiling = 6
	var hope: float = PromotionEngine.grit(low)
	low.growth_ceiling = low.star_rank
	check(PromotionEngine.grit(low) < hope - 0.25, "someone at their hidden ceiling is far likelier to die in there")


func _forge() -> void:
	near(ForgeEngine.strike_bonus(0.2), 0.0, "a miss gives no bonus")
	near(ForgeEngine.strike_bonus(0.35), 0.10, "the edge of the zone gives +10%")
	near(ForgeEngine.strike_bonus(1.0), 0.25, "dead centre gives +25%")
	var s: GameSession = account(24)
	s.citadel.gold = 5000
	s.citadel.scrap = 10
	check(not s.forge_weapon("sword", 1.0)["ok"], "no smith, no weapon")
	s.assign_hero_to_station(s.heroes[0].hero_id, "smithy")
	var t: GameSession = GameSession.from_dict(s.to_dict())
	var gold: int = s.citadel.gold
	var good: Dictionary = s.forge_weapon("sword", 1.0)
	var poor: Dictionary = t.forge_weapon("sword", 0.0)
	check(good["ok"] and s.citadel.armory.size() == 1 and good["weapon"]["maker"] == s.heroes[0].hero_name, "a forged weapon goes on the rack with its maker's name")
	check(s.citadel.gold < gold and s.citadel.scrap < 10, "and it costs gold and scrap")
	near(float(good["weapon"]["quality"]) - float(poor["weapon"]["quality"]), 0.25, "the same smith and iron: the perfect strike is worth 25%")
	var kind: String = s.heroes[1].weapon["kind"]
	var made: Dictionary = s.forge_weapon(kind, 1.0)["weapon"]
	var old: String = s.heroes[1].weapon["name"]
	check(s.equip(s.heroes[1].hero_id, 1)["ok"] and s.heroes[1].weapon["name"] == made["name"] and s.citadel.armory[-1]["name"] == old, "equipping swaps the old weapon back onto the rack")
	s.heroes[1].equipped_weapon_durability = 12.0
	check(s.repair(s.heroes[1].hero_id)["ok"] and s.heroes[1].equipped_weapon_durability == 100.0, "the smith repairs a worn weapon")


func _treatment() -> void:
	var s: GameSession = account(25)
	s.citadel.gold = 5000
	s.citadel.scrap = 5
	var h: HeroData = s.heroes[0]
	h.artisan_lineage_hook = ""
	var whole: float = h.max_hp()
	h.add_injury("fractured_rib")
	h.add_injury("maimed_arm")
	check(h.max_hp() < whole * 0.85, "a broken rib costs health until it heals")
	var rib: float = float(h.injury_hours["fractured_rib"])
	check(s.treat(h.hero_id, "tonic")["ok"] and is_equal_approx(rib - float(h.injury_hours["fractured_rib"]), 24.0), "a tonic takes 24 hours off")
	var arm: float = h.effect("power")
	check(not s.treat(h.hero_id, "brace")["ok"], "a brace needs a smith")
	s.assign_hero_to_station(s.heroes[1].hero_id, "smithy")
	check(s.treat(h.hero_id, "brace")["ok"] and is_equal_approx(h.effect("power"), arm / 2.0), "and halves what a broken limb costs")
	var cots: GameSession = GameSession.from_dict(s.to_dict())
	s.assign_hero_to_station(h.hero_id, "yard")
	cots.assign_hero_to_station(h.hero_id, "infirmary")
	for i: int in 20:
		s.advance_hour()
		cots.advance_hour()
	check(_hours(cots.hero(h.hero_id)) < _hours(s.hero(h.hero_id)), "the cots heal faster than carrying on")
	for i: int in 24 * 8:
		cots.advance_hour()
	check(cots.hero(h.hero_id).persistent_injuries.is_empty() and cots.hero(h.hero_id).injury_hours.is_empty(), "and in the end every injury is gone")


static func _hours(h: HeroData) -> float:
	var t: float = 0.0
	for v: float in h.injury_hours.values():
		t += v
	return t


func _levy() -> void:
	var s: GameSession = account(26, 2)
	s.citadel.gold = 0
	check(s.levy_available(), "fewer than three able people and no gold: the levy opens")
	var r: Dictionary = s.emergency_levy()
	var h: HeroData = r["hero"]
	check(r["ok"] and h.star_rank == 1 and h.loyalty < 30.0 and h.equipped_weapon_durability < 100.0 and str(h.weapon["name"]).begins_with("Ragged"), "it brings a 1-star with a ragged tool and little trust")
	check(not s.levy_available() and not s.emergency_levy()["ok"], "with three people it closes again")
	s.dismiss(h.hero_id)
	s.citadel.gold = 1000
	check(not s.levy_available(), "and it is shut to anyone who can afford a pull")
	s.citadel.gold = 999
	check(s.levy_available(), "but not to someone one coin short, who would otherwise be stuck")
	var empty: GameSession = GameSession.create(3, "Standard")
	empty.citadel.gold = 0
	empty.citadel.gems = 0
	for i: int in 3:
		empty.emergency_levy()
	check(empty.heroes.size() == 3 and empty.start_expedition(1, ids(empty, 3), empty.heroes[0].hero_id)["ok"], "an account with nothing at all can always reach Floor 1 again")


func _decisions() -> void:
	var s: GameSession = raid(27)
	while s.raid.outcome == "":
		s.raid.tick()
	s.clock.hours += 24 * Today.FIRST_DAYS      # before that a good day asks for nothing, see x_today
	s.finish_expedition()
	check(s.decision.is_empty() == s.heroes.is_empty(), "after an expedition there is one decision to make")
	check(s.busy() != "" and not s.wait_until_dawn()["ok"], "and nothing else moves until it is made")
	var ok: bool = true
	for ev: Dictionary in Tables.table("events")["events"]:
		ok = ok and (ev["choices"] as Array).size() >= 2
		var free: bool = false
		for c: Dictionary in ev["choices"]:
			free = free or (int(c.get("gold", 0)) == 0 and int(c.get("rations", 0)) == 0 and not (c["effects"] as Dictionary).has("enshrine"))
			for who: String in ["subject", "friend", "all"]:
				for k: String in (c["effects"] as Dictionary).get(who, {}):
					ok = ok and s.heroes[0].has_method("add_" + k)
		ok = ok and free
	check(ok, "every decision has a choice that is always possible, and every effect in the table exists")
	check(not s.resolve_decision("nonsense")["ok"] and not s.decision.is_empty(), "an unknown choice changes nothing")
	for c: Dictionary in s.decision_choices():
		if s.choice_problem(c) == "" and s.resolve_decision(c["id"])["ok"]:
			break
	check(s.decision.is_empty() and s.busy() == "", "deciding frees the settlement")
