class_name EconomyMeasureRun extends RefCounted
## Body of tests/EconomyMeasure.gd. Measures economy as a whole to day 90.
## Combines TestBot + DaysRun + ClimbRun behaviors so the simulated player uses the real economy:
## summons, builds unlocked facilities, restores wards, expands outland, composes stones (no blind selling),
## forges weapons, crafts consumables, gives small gifts when flush, turns on hired_teachers when flush,
## buys scrap from the market when short, promotes heroes when ready, and climbs or patrols once per day
## (same cadence as ClimbRun / Soak).

const SAMPLE_DAYS: Array[int] = [5, 15, 30, 45, 50, 60, 75, 90]
const READY: Array[int] = [0, 0, 3, 8]
const DARES: int = 2
const WISHES: Array[String] = ["workshop", "altar", "yard", "barracks", "mess", "smithy", "quarters", "arena", "tactics", "gifts", "plaza", "memorial"]


func run(a: PackedStringArray) -> void:
	var diff: String = a[0] if a.size() > 0 else "Standard"
	var seeds_str: String = a[1] if a.size() > 1 else "1,2,3,4,5,6"
	var max_day: int = int(a[2]) if a.size() > 2 else 90
	var label: String = a[3] if a.size() > 3 else diff
	var seeds: Array[int] = []
	for part: String in seeds_str.split(",", false):
		seeds.append(int(part.strip_edges()))
	for seed_val: int in seeds:
		var res: Dictionary = _play(seed_val, diff, max_day, label)
		print("ECON ", JSON.stringify(res))


func _tally(d: Dictionary, k: String, v: float = 1.0) -> void:
	d[k] = float(d.get(k, 0.0)) + v


func _ready_for(f: int) -> int:
	if f < READY.size():
		return READY[f]
	return int(Tables.table("floors_1_20")["floors"][str(f)]["level"]) - 1


func _patrol(s: GameSession, level: float) -> int:
	var best: int = 1
	for f: int in range(2, s.floors_cleared + 1):
		if level >= _ready_for(f) + 1:
			best = f
	return best


func _remaining_build_cost(s: GameSession) -> Dictionary:
	var unlocked_left: int = 0
	var total_left: int = 0
	var maxed: int = 0
	var total_facs: int = 0
	for id: String in CitadelState.rows():
		var row: Dictionary = CitadelState.rows()[id]
		var max_lv: int = int(row["max_level"])
		if max_lv <= 1 and int(row["build_cost"]) == 0:
			continue
		total_facs += 1
		var lv: int = s.citadel.level(id)
		if lv >= max_lv:
			maxed += 1
			continue
		var rem: int = 0
		if lv == 0:
			rem += int(row["build_cost"])
		var ucosts: Array = row["upgrade_cost"]
		for i: int in range(maxi(0, lv - 1), ucosts.size()):
			rem += int(ucosts[i])
		total_left += rem
		if s.build_lock(id) == "":
			unlocked_left += rem
	return {"unlocked_left": unlocked_left, "total_left": total_left, "maxed": maxed, "total_facs": total_facs}


func _play(seed_val: int, diff: String, max_day: int, label: String) -> Dictionary:
	var s: GameSession = GameSession.create(seed_val, diff)
	HomeDimension.begin(s)
	var bot: TestBot = TestBot.new(s)
	var flow: Dictionary = {}
	var stats: Dictionary = {
		"raids": 0, "first_tries": 0, "first_wins": 0, "first_wipes": 0, "first_evacs": 0,
		"patrols": 0, "patrol_wins": 0, "patrol_wipes": 0, "patrol_dead": 0,
		"promo_ok": 0, "promo_fail": 0, "rest_days": 0, "low_roster_days": 0,
		"stones_earned": 0, "stones_composed": 0, "stones_spent": 0,
		"gems_earned": 0, "gems_spent": 0, "summon_normal": 0, "summon_adv": 0,
		"ward_days": 0, "hired_teacher_day": -1, "all_built_day": -1,
		"gold_peak": s.citadel.gold, "gold_min": s.citadel.gold,
		"first_above_10k": -1, "first_above_25k": -1, "first_above_50k": -1,
	}
	var floor_clear_day: Dictionary = {}
	var floor_tries: Dictionary = {}
	var last_clear_day: int = 1
	var snapshots: Array[Dictionary] = []
	var prev_day_gold: int = s.citadel.gold
	var gold_hist: Dictionary = {1: s.citadel.gold}
	var promo_blocks: Dictionary = {"stones": 0, "level": 0, "skill": 0, "limit": 0, "low_grit": 0}
	var top_floor: int = TowerGenerator.top_floor()

	var t0: int = Time.get_ticks_msec()
	var stuck_ticks: int = 0
	var last_day: int = 0
	while s.clock.day() <= max_day:
		var day: int = s.clock.day()
		if day == last_day:
			stuck_ticks += 1
			if stuck_ticks > 3:
				printerr("[ECON %s s%d STUCK d%d] busy=%s" % [diff, seed_val, day, s.busy()])
				break
		else:
			stuck_ticks = 0
			last_day = day
		if day == 1 or day % 5 == 0:
			printerr("[ECON %s s%d d%d +%dms] f=%d g=%d p=%d" % [diff, seed_val, day, Time.get_ticks_msec() - t0, s.floors_cleared, s.citadel.gold, s.heroes.size()])
		var prev_cleared: int = s.floors_cleared

		# Decisions / promos left open
		_do_decisions(s, bot, flow)

		# Morning housekeeping
		_keep_house(s, bot, day, flow, stats)

		# Attempt promotions before fighting
		_do_promos(s, stats, promo_blocks)

		# One expedition per day (matching ClimbRun / Soak cadence)
		var goal: int = 0
		var patrol: bool = false
		var fetch: bool = false
		var level: float = bot.average_level()
		var few: bool = bot.squad().size() < 5
		if s.floors_cleared < top_floor:
			var f: int = s.floors_cleared + 1
			patrol = f > 1 and (few or level < _ready_for(f))
			if few and f == 1 and s.heroes.size() >= 5:
				patrol = false
			goal = _patrol(s, level) if patrol else f
			fetch = Taken.is_one(s) and not few and level >= _ready_for(int(s.taken["floor"])) - DARES
			if fetch:
				goal = int(s.taken["floor"])
				patrol = goal < f
		else:
			# Already cleared top floor: still patrol highest comfortable floor to track post-30 gold
			if not few:
				goal = _patrol(s, level)
				patrol = true

		var hurt: int = s.heroes.filter(func(h: HeroData) -> bool: return not h.persistent_injuries.is_empty() or h.stress > 60.0).size()
		if few:
			stats["low_roster_days"] += 1
		if goal > 0 and hurt * 2 <= s.heroes.size() and not Revolt.gave_word(s, "revolt_dead"):
			var g_before: int = s.citadel.gold
			var gems_before: int = s.citadel.gems
			var st_before: int = s.citadel.stones
			var went: Dictionary = bot.go(goal)
			if not went.is_empty():
				stats["raids"] += 1
				var g_diff: int = s.citadel.gold - g_before
				var gm_diff: int = s.citadel.gems - gems_before
				var st_diff: int = s.citadel.stones - st_before
				if st_diff > 0:
					stats["stones_earned"] += st_diff
				if gm_diff > 0:
					stats["gems_earned"] += gm_diff
				if patrol:
					_tally(flow, "tower_patrol", g_diff)
					stats["patrols"] += 1
					stats["patrol_dead"] += (went["dead"] as Array).size()
					if went["outcome"] == "clear":
						stats["patrol_wins"] += 1
					elif went["outcome"] == "wipe":
						stats["patrol_wipes"] += 1
				else:
					_tally(flow, "tower_first", g_diff)
					stats["first_tries"] += 1
					var ft: Dictionary = floor_tries.get_or_add(str(goal), {"tries": 0, "dead": 0, "wipes": 0, "evacs": 0, "clear_day": -1})
					ft["tries"] += 1
					ft["dead"] += (went["dead"] as Array).size()
					if went["outcome"] == "clear":
						stats["first_wins"] += 1
						ft["clear_day"] = day
					elif went["outcome"] == "wipe":
						stats["first_wipes"] += 1
						ft["wipes"] += 1
					else:
						stats["first_evacs"] += 1
						ft["evacs"] += 1
		else:
			stats["rest_days"] += 1

		if s.floors_cleared > prev_cleared:
			for cf: int in range(prev_cleared + 1, s.floors_cleared + 1):
				floor_clear_day[str(cf)] = day
			last_clear_day = day

		# Post-raid decisions & promos & housekeeping
		_do_decisions(s, bot, flow)
		_do_promos(s, stats, promo_blocks)

		# Record gold landmarks before dawn
		if s.citadel.gold > stats["gold_peak"]:
			stats["gold_peak"] = s.citadel.gold
		if s.citadel.gold < stats["gold_min"]:
			stats["gold_min"] = s.citadel.gold
		if stats["first_above_10k"] < 0 and s.citadel.gold >= 10000:
			stats["first_above_10k"] = day
		if stats["first_above_25k"] < 0 and s.citadel.gold >= 25000:
			stats["first_above_25k"] = day
		if stats["first_above_50k"] < 0 and s.citadel.gold >= 50000:
			stats["first_above_50k"] = day

		# Snapshot at target days (end of day before wait_until_dawn)
		if day in SAMPLE_DAYS:
			var stars: Array[int] = []
			var max_star: int = 0
			var star_sum: float = 0.0
			var capped: int = 0
			for h: HeroData in s.heroes:
				stars.append(h.star_rank)
				star_sum += h.star_rank
				if h.star_rank > max_star:
					max_star = h.star_rank
				if h.growth_ceiling <= h.star_rank and h.star_rank < 6:
					capped += 1
			var binfo: Dictionary = _remaining_build_cost(s)
			var stall_why: String = _diagnose_stall(s, bot, floor_tries, day - last_clear_day, promo_blocks)
			var g_prev5: int = int(gold_hist.get(day - 5, prev_day_gold))
			snapshots.append({
				"day": day,
				"gold": s.citadel.gold,
				"gold_delta_5d": s.citadel.gold - g_prev5,
				"gems": s.citadel.gems,
				"stones": s.citadel.stones,
				"scrap": s.citadel.scrap,
				"rations": roundi(s.citadel.rations),
				"people": s.heroes.size(),
				"beds": s.citadel.housing_cap(),
				"deaths": s.memorial.fallen.size(),
				"floor": s.floors_cleared,
				"days_since_new": day - last_clear_day,
				"avg_lvl": snappedf(bot.average_level(), 0.1),
				"avg_star": snappedf(star_sum / maxi(1, s.heroes.size()), 0.01),
				"max_star": max_star,
				"capped": capped,
				"base_lv": BaseLevel.level(s),
				"upkeep": s.daily_upkeep(),
				"stipend": RivalMasters.stipend(s.my_rank()),
				"rank": s.my_rank(),
				"fac_maxed": binfo["maxed"],
				"fac_total": binfo["total_facs"],
				"build_left_unlocked": binfo["unlocked_left"],
				"build_left_all": binfo["total_left"],
				"stall": stall_why,
			})
		gold_hist[day] = s.citadel.gold

		if day >= max_day:
			break

		# Advance to dawn, track dawn gold delta (stipend - upkeep - hired_teachers + shop tax)
		var g_dawn: int = s.citadel.gold
		var est_stip: int = RivalMasters.stipend(s.my_rank())
		var est_up: int = s.daily_upkeep()
		var est_teach: int = 0
		if House.stands(s.citadel, "hired_teachers"):
			for row: Dictionary in House.school(s):
				est_teach += int(row["cost"])
		var r2: Dictionary = s.wait_until_dawn()
		if not r2["ok"]:
			_do_decisions(s, bot, flow)
			var r3: Dictionary = s.wait_until_dawn()
			if not r3["ok"]:
				printerr("[ECON %s s%d d%d dawn_fail] %s" % [diff, seed_val, day, str(r3["reason"])])
				break
		_tally(flow, "dawn_net", s.citadel.gold - g_dawn)
		_tally(flow, "stipend_est", est_stip)
		_tally(flow, "upkeep_est", -est_up)
		_tally(flow, "teachers_est", -est_teach)
		if s.citadel.gold > stats["gold_peak"]:
			stats["gold_peak"] = s.citadel.gold
		if s.citadel.gold < stats["gold_min"]:
			stats["gold_min"] = s.citadel.gold
		prev_day_gold = s.citadel.gold

	# Check building completion info
	var final_binfo: Dictionary = _remaining_build_cost(s)
	printerr("[ECON %s s%d DONE +%dms] f=%d g=%d gm=%d st=%d dead=%d" % [diff, seed_val, Time.get_ticks_msec() - t0, s.floors_cleared, s.citadel.gold, s.citadel.gems, s.citadel.stones, s.memorial.fallen.size()])
	return {
		"label": label,
		"seed": seed_val,
		"diff": diff,
		"snapshots": snapshots,
		"flow": flow,
		"stats": stats,
		"promo_blocks": promo_blocks,
		"floor_clear_day": floor_clear_day,
		"floor_tries": floor_tries,
		"final_build": final_binfo,
		"ward_open": [Wards.open(s.citadel, 2), Wards.open(s.citadel, 3)],
		"outland_count": s.citadel.land.size(),
	}


func _do_decisions(s: GameSession, _bot: TestBot, flow: Dictionary) -> void:
	var guard: int = 0
	while (not s.decision.is_empty() or not s.trial.is_empty()) and guard < 6:
		guard += 1
		if not s.trial.is_empty():
			s.conclude_promotion()
			continue
		var before: int = s.citadel.gold
		var picked: bool = false
		for c: Dictionary in s.decision_choices():
			if s.choice_problem(c) == "" and s.resolve_decision(c["id"])["ok"]:
				picked = true
				break
		if s.citadel.gold != before:
			_tally(flow, "decision", s.citadel.gold - before)
		if not picked:
			s.decision = {}
			break


func _keep_house(s: GameSession, bot: TestBot, day: int, flow: Dictionary, stats: Dictionary) -> void:
	var g0: int = s.citadel.gold
	var gm0: int = s.citadel.gems
	var h0: int = s.heroes.size()
	bot.purse = 1700
	bot.forges = (day % 3 == 0)
	bot.manage()
	if s.citadel.gold != g0:
		_tally(flow, "bot_manage", s.citadel.gold - g0)
	if s.citadel.gems < gm0:
		stats["gems_spent"] += gm0 - s.citadel.gems
		stats["summon_adv"] += 1
	if s.heroes.size() > h0 and s.citadel.gold < g0:
		stats["summon_normal"] += s.heroes.size() - h0

	# Spare hands to dig (ruin or ward!), workshop, altar, tactics, arena
	var spare: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.persistent_injuries.is_empty() and h.station in ["yard", "barracks"])
	spare.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.level < b.level)
	if s.crew_job() != "":
		var cur_dig: int = s.heroes.filter(func(h: HeroData) -> bool: return h.station == "dig").size()
		while cur_dig < GameSession.DIG_SLOTS and spare.size() > 5:
			if s.assign_hero_to_station((spare.pop_front() as HeroData).hero_id, "dig")["ok"]:
				cur_dig += 1
			else:
				break
	for p: String in ["workshop", "altar", "tactics", "arena"]:
		if spare.size() > 5 and s.citadel.built(p):
			s.assign_hero_to_station((spare.pop_front() as HeroData).hero_id, p)

	# Compose attribute stones whenever elements allow (don't sell them!)
	while s.can_compose() == "":
		var st0: int = s.citadel.stones
		s.compose_stone()
		if s.citadel.stones > st0:
			stats["stones_composed"] += s.citadel.stones - st0

	# Ruins digging (only when no ward is next/affordable, so ruins don't block Terrace 2/3)
	var ward_waiting: bool = Wards.next(s.citadel) > 0 and BaseLevel.level(s) >= int(Wards.row(Wards.next(s.citadel))["base_level"])
	for r: Dictionary in s.ruin_sites():
		if not ward_waiting and s.crew_job() == "" and r["state"] == "buried" and s.citadel.gold > int(r["cost"]) + 1500 and s._dig_site() == "":
			var rb: int = s.citadel.gold
			if s.start_dig(r["id"])["ok"]:
				_tally(flow, "dig", s.citadel.gold - rb)
		elif r["state"] == "open" and r["locked"] == "":
			for h: HeroData in s.heroes:
				if h.stress < 40.0 and s._ruin_problem(r["id"], h) == "":
					s.use_ruin(r["id"], h.hero_id)
					break

	# Build & upgrade facilities
	for b: String in WISHES:
		var cost: int = s.citadel.upgrade_cost(b)
		if cost > 0 and s.build_lock(b) == "" and s.citadel.gold > cost + 1200:
			var bb: int = s.citadel.gold
			if s.upgrade_facility(b)["ok"]:
				_tally(flow, "build", s.citadel.gold - bb)
				break

	# Expand outland when allowed and flush
	if Outland.problem(s) == "" and s.citadel.gold > Outland.price(s.citadel) + 1500:
		var sides: Array[int] = Outland.sides(s.citadel)
		if not sides.is_empty():
			var ob: int = s.citadel.gold
			if Outland.start(s, sides[0])["ok"]:
				_tally(flow, "outland", s.citadel.gold - ob)
	for idx: int in s.citadel.land.size():
		var l: Dictionary = s.citadel.land[idx]
		if l["done"] and l["use"] == "":
			for use: String in Outland.offers(s.citadel):
				if Outland.use_problem(s, idx, use) == "" and s.citadel.gold > int(Outland.uses()[use]["gold"]) + 1500:
					var ub: int = s.citadel.gold
					if Outland.make(s, idx, use)["ok"]:
						_tally(flow, "outland", s.citadel.gold - ub)
						break

	# Decree: hired teachers when flush (matches ClimbRun)
	if s.citadel.gold > 12000 and not House.stands(s.citadel, "hired_teachers"):
		if s.turn_decree("hired_teachers")["ok"]:
			stats["hired_teacher_day"] = day

	# Market: buy scrap when short and flush
	if s.citadel.gold > 2500 and s.citadel.scrap < 3:
		var mb: int = s.citadel.gold
		if s.market_buy("scrap", 2)["ok"]:
			_tally(flow, "market_buy", s.citadel.gold - mb)
	if s.citadel.gold > 2500 and s.citadel.rations < s.heroes.size() * 2:
		var rb2: int = s.citadel.gold
		if s.market_buy("rations", 4)["ok"]:
			_tally(flow, "market_buy", s.citadel.gold - rb2)

	# Workshop crafting
	if s.citadel.built("workshop") and s.citadel.gold > 2500:
		for it: Dictionary in s.workshop_catalog():
			if it["locked"] == "" and int(it["count"]) < 2 and it["makes"] == "stock":
				var cb: int = s.citadel.gold
				if s.craft_item(it["id"])["ok"]:
					_tally(flow, "craft", s.citadel.gold - cb)

	# Small gifts when flush (like DaysRun)
	if s.citadel.gold > 3000:
		var sad: Array = s.heroes.duplicate()
		sad.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.loyalty < b.loyalty)
		for h: HeroData in sad.slice(0, 2):
			if h.loyalty >= 90.0:
				continue
			var open_g: Array = s.gift_catalog().filter(func(g: Dictionary) -> bool:
				return g["locked"] == "" and g["currency"] == "gold" and int(g["cost"]) <= 1400 and (not h.taste_known or g["tag"] == h.taste))
			if not open_g.is_empty():
				var g_pick: Dictionary = open_g[(day + h.summon_index) % open_g.size()]
				var gb: int = s.citadel.gold
				if s.give_gift(h.hero_id, g_pick["id"])["ok"]:
					_tally(flow, "gift", s.citadel.gold - gb)


func _do_promos(s: GameSession, stats: Dictionary, blocks: Dictionary) -> void:
	for h: HeroData in s.heroes.duplicate():
		if h.star_rank >= 6:
			continue
		if h.growth_ceiling <= h.star_rank:
			blocks["limit"] += 1
			continue
		if h.level < h.promotion_level():
			blocks["level"] += 1
			continue
		if h.skill_level(h.main_skill()) < 5:
			blocks["skill"] += 1
			continue
		var need: int = StarRoad.price(h)
		if s.citadel.stones < need:
			blocks["stones"] += 1
			continue
		var g: float = PromotionEngine.grit(h)
		if g < 0.55:
			blocks["low_grit"] += 1
			continue
		var st0: int = s.citadel.stones
		if s.start_promotion(h.hero_id)["ok"]:
			stats["stones_spent"] += st0 - s.citadel.stones
			if bool(s.trial["success"]):
				stats["promo_ok"] += 1
			else:
				stats["promo_fail"] += 1
			s.conclude_promotion()
			break


func _diagnose_stall(s: GameSession, bot: TestBot, floor_tries: Dictionary, days_since: int, _blocks: Dictionary) -> String:
	if s.floors_cleared >= TowerGenerator.top_floor():
		return "done"
	if days_since < 5:
		return "climbing"
	var next_f: int = s.floors_cleared + 1
	var req_lvl: int = _ready_for(next_f)
	var lvl: float = bot.average_level()
	var sq: Array[String] = bot.squad()
	if sq.size() < 5:
		return "few_heroes"
	var capped_sq: int = 0
	var need_stones_sq: int = 0
	for id: String in sq:
		var h: HeroData = s.hero(id)
		if h.level >= h.level_cap() and h.star_rank < 6:
			if h.growth_ceiling <= h.star_rank:
				capped_sq += 1
			elif s.citadel.stones < StarRoad.price(h):
				need_stones_sq += 1
	if capped_sq >= 2:
		return "ceiling_cap"
	if need_stones_sq >= 2:
		return "stone_starved"
	var ft: Dictionary = floor_tries.get(str(next_f), {})
	if int(ft.get("wipes", 0)) >= 2 or int(ft.get("tries", 0)) >= 3:
		return "wiped_f%d" % next_f
	if lvl < req_lvl:
		return "level_grind_f%d" % next_f
	return "other_f%d" % next_f
