class_name GameSession extends RefCounted
## One account, start to finish, with no scene attached. Every button in the client ends up in one of
## the methods here, and so do the tests, so what is tested is what is played.
##
## Commands return {ok: bool, reason: String, ...}. reason is ready to show to the player.

const RAID_HOURS: int = 3
const OK: Dictionary = {"ok": true, "reason": ""}
const LOG_LIMIT: int = 80

var root: int = 0
var difficulty: String = "Standard"
var clock: DilationClock = DilationClock.new()
var citadel: CitadelState = CitadelState.new()
var bonds: SocialBondManager = SocialBondManager.new()
var memorial: MemorialArchive = MemorialArchive.new()
var heroes: Array[HeroData] = []
var cursors: Dictionary = {}              # stream name -> how many times it has been used
var taken_names: Dictionary = {}
var floors_cleared: int = 0
var renown: int = 0
var mourning: Dictionary = {}             # hero id -> hours of grief left
var collapsed: Dictionary = {}            # dimension id -> true
var notes: Array[Dictionary] = []         # {at, text, tone}
var raid: CombatSimulator = null
var raid_squad: Array[String] = []
var raid_start: Dictionary = {}           # what the squad looked like on the way in
var report: Dictionary = {}               # the last debrief, until it has been read
var decision: Dictionary = {}             # the choice waiting for the Master
var trial: Dictionary = {}                # a finished Promotion trial not yet watched

# Rebuilt from the seed, never saved
var atlas: Array[DimensionData] = []
var worlds: Dictionary = {}


static func create(seed_value: int, diff: String) -> GameSession:
	var s: GameSession = GameSession.new()
	s.root = seed_value
	s.difficulty = diff
	s.bonds.announce = s.say
	s._build_atlas()
	return s


func _build_atlas() -> void:
	atlas = MultiverseGenerator.generate(root)
	for w: DimensionData in atlas:
		worlds[w.dimension_id] = w


func world_of(h: HeroData) -> DimensionData:
	return worlds[h.home_dimension_id]


func hero(id: String) -> HeroData:
	for h: HeroData in heroes:
		if h.hero_id == id:
			return h
	return null


## The next stream for a kind of event. Each use has its own number, so order across kinds never matters.
func _next_stream(tag: String) -> DeterministicStream:
	var n: int = int(cursors.get(tag, 0)) + 1
	cursors[tag] = n
	return DeterministicStream.derive(root, tag, n)


func say(text: String, tone: String = "plain") -> void:
	notes.append({"at": clock.label(), "text": text, "tone": tone})
	if notes.size() > LOG_LIMIT:
		notes.pop_front()
	EventBus.lobby_note.emit(text, tone)


static func no(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


func busy() -> String:
	if raid != null:
		return "The squad is still in the Tower"
	if not trial.is_empty():
		return "The Promotion Chamber is sealed"
	if not decision.is_empty():
		return "They are waiting for your decision"
	return ""


# ------------------------------------------------------------------ people

func beds_left() -> int:
	return CitadelState.housing_cap() - heroes.size()


func overcrowded() -> bool:
	return heroes.size() > CitadelState.housing_cap()


func can_summon(banner: String) -> String:
	if busy() != "":
		return busy()
	var b: Dictionary = Tables.table("banners")[banner]
	if overcrowded():
		return "Someone is sleeping on the floor. Make room first"
	if int(citadel.get(b["currency"])) < int(b["cost"]):
		return "Needs %d %s" % [int(b["cost"]), str(b["currency"]).capitalize()]
	return ""


func summon(banner: String) -> Dictionary:
	var why: String = can_summon(banner)
	if why != "":
		return no(why)
	var b: Dictionary = Tables.table("banners")[banner]
	citadel.set(b["currency"], int(citadel.get(b["currency"])) - int(b["cost"]))
	var index: int = int(cursors.get("HERO", 0)) + 1
	cursors["HERO"] = index
	var h: HeroData = MoebiusSummoner.summon(root, difficulty, banner, index, atlas, taken_names)
	_welcome(h)
	return {"ok": true, "reason": "", "hero": h}


func levy_available() -> bool:
	var ready: int = 0
	for h: HeroData in heroes:
		ready += int(h.combat_ready() and Psyche.refuses_deployment(h) == "")
	return busy() == "" and ready < 3 and heroes.size() < CitadelState.housing_cap() \
		and citadel.gold < int(Tables.table("banners")["normal"]["cost"])


func emergency_levy() -> Dictionary:
	if not levy_available():
		return no("Only when fewer than three can fight and you cannot afford a summon")
	var index: int = int(cursors.get("HERO", 0)) + 1
	cursors["HERO"] = index
	var h: HeroData = MoebiusSummoner.levy(root, difficulty, index, atlas, taken_names)
	_welcome(h)
	return {"ok": true, "reason": "", "hero": h}


func _welcome(h: HeroData) -> void:
	heroes.append(h)
	EventBus.hero_summoned.emit(h)
	bonds.on_arrival(h, heroes, worlds)
	if overcrowded():
		say("%s has no bed. The floor will do for one night, and everyone knows whose fault it is." % h.given_name(), "bad")


func dismiss(id: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(id)
	if h == null:
		return no("They are already gone")
	_remove(h)
	bonds.forget(id)
	for o: HeroData in heroes:
		o.add_loyalty(-3.0)
	say("%s was sent out of the gate. There is nothing outside the gate." % h.given_name(), "bad")
	return OK


func _remove(h: HeroData) -> void:
	heroes.erase(h)
	mourning.erase(h.hero_id)


func assign_hero_to_station(id: String, station: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(id)
	if h == null:
		return no("They are gone")
	var places: Dictionary = {"barracks": 99, "yard": citadel.slots("yard"), "smithy": citadel.slots("smithy"),
		"mess": citadel.slots("mess"), "infirmary": 3}
	if not places.has(station):
		return no("Nobody works there")
	if h.station == station:
		return OK
	var there: int = 0
	for o: HeroData in heroes:
		there += int(o.station == station)
	if there >= int(places[station]):
		return no("No room left there")
	h.station = station
	h.activity = {"barracks": "Rest", "yard": "Train", "smithy": "Craft", "mess": "Cook", "infirmary": "Heal"}[station]
	return OK


# ------------------------------------------------------------------ building, forging, mending

func upgrade_facility(station: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var cost: int = citadel.upgrade_cost(station)
	if cost < 0:
		return no("Nothing more to build here yet")
	if not citadel.upgrade(station):
		return no("Needs %d Gold" % cost)
	say("%s raised to level %d." % [CitadelState.rows()[station]["name"], citadel.level(station)], "good")
	return OK


func best_smith() -> HeroData:
	var best: HeroData = null
	for h: HeroData in heroes:
		if h.station == "smithy" and (best == null or int(h.artisan_aptitudes["blacksmithing"]) > int(best.artisan_aptitudes["blacksmithing"])):
			best = h
	return best


func can_forge() -> String:
	if busy() != "":
		return busy()
	if best_smith() == null:
		return "Put someone in the Smithy first"
	if citadel.gold < int(Tables.economy("forge_gold")):
		return "Needs %d Gold" % int(Tables.economy("forge_gold"))
	if citadel.scrap < int(Tables.economy("forge_scrap")):
		return "Needs %d Scrap" % int(Tables.economy("forge_scrap"))
	return ""


func forge_weapon(kind: String, heat: float) -> Dictionary:
	var why: String = can_forge()
	if why != "":
		return no(why)
	citadel.gold -= int(Tables.economy("forge_gold"))
	citadel.scrap -= int(Tables.economy("forge_scrap"))
	var smith: HeroData = best_smith()
	var w: Dictionary = ForgeEngine.forge(kind, smith, clampf(heat, 0.0, 1.0), citadel.power("smithy"), _next_stream("FORGE"))
	citadel.armory.append(w)
	smith.fatigue = minf(100.0, smith.fatigue + 12.0)
	return {"ok": true, "reason": "", "weapon": w}


func equip(id: String, armory_index: int) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(id)
	if h == null or armory_index < 0 or armory_index >= citadel.armory.size():
		return no("That is not on the rack")
	var w: Dictionary = citadel.armory[armory_index]
	citadel.armory.remove_at(armory_index)
	_hand_over(h, w)
	return OK


func _hand_over(h: HeroData, w: Dictionary) -> void:
	var old: Dictionary = h.weapon.duplicate()
	old["durability"] = h.equipped_weapon_durability
	citadel.armory.append(old)
	h.equipped_weapon_durability = float(w.get("durability", 100.0))
	h.weapon = w
	h.visual["main"] = "main_" + str(w["look"])
	var shield: bool = bool(h.weapon_row().get("shield", false))
	h.visual["off"] = ("off_kite" if h.star_rank >= 2 else "off_round") if shield else ""


func repair(id: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(id)
	if h == null:
		return no("They are gone")
	if best_smith() == null:
		return no("Put someone in the Smithy first")
	if h.equipped_weapon_durability >= 99.0:
		return no("Nothing to repair")
	if citadel.gold < int(Tables.economy("repair_gold")):
		return no("Needs %d Gold" % int(Tables.economy("repair_gold")))
	citadel.gold -= int(Tables.economy("repair_gold"))
	h.equipped_weapon_durability = 100.0
	return OK


## method: "tonic" takes a day off every injury; "brace" halves what a broken limb costs.
func treat(id: String, method: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(id)
	if h == null or h.persistent_injuries.is_empty():
		return no("Nothing to treat")
	if method == "tonic":
		if citadel.gold < int(Tables.economy("tonic_gold")):
			return no("Needs %d Gold" % int(Tables.economy("tonic_gold")))
		citadel.gold -= int(Tables.economy("tonic_gold"))
		h.heal_injuries(24.0)
		h.add_loyalty(2.0)
		return OK
	for i: String in h.persistent_injuries:
		if bool(Tables.table("injuries")[i]["brace"]) and not h.braced.has(i):
			if best_smith() == null:
				return no("Put someone in the Smithy first")
			if citadel.gold < int(Tables.economy("brace_gold")) or citadel.scrap < int(Tables.economy("brace_scrap")):
				return no("Needs %d Gold and %d Scrap" % [int(Tables.economy("brace_gold")), int(Tables.economy("brace_scrap"))])
			citadel.gold -= int(Tables.economy("brace_gold"))
			citadel.scrap -= int(Tables.economy("brace_scrap"))
			h.braced.append(i)
			return OK
	return no("A brace only helps a broken limb")


# ------------------------------------------------------------------ the irreversible things

func _panic_scale() -> float:
	return 1.25 if difficulty != "Standard" else 1.0


func synthesis_forecast(host: HeroData, fodder: HeroData) -> Dictionary:
	var f: Dictionary = SynthesisEngine.forecast(host, fodder, bonds)
	f["panic"] = float(f["panic"]) * _panic_scale()
	return f


func commit_synthesis(host_id: String, fodder_id: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var host: HeroData = hero(host_id)
	var fodder: HeroData = hero(fodder_id)
	if host == null or fodder == null or host == fodder:
		return no("Choose two different people")
	if fodder.feats.has("levied"):
		return no("The Pad does not take levies")      # they are free, so this would be free power
	var result: Dictionary = SynthesisEngine.commit(host, fodder, bonds, _next_stream("SYNTHESIS"), _panic_scale())
	var kept: Dictionary = fodder.weapon.duplicate()
	kept["durability"] = fodder.equipped_weapon_durability
	citadel.armory.append(kept)
	memorial.record_death(fodder, world_of(fodder).world_name, clock.day(), "Synthesised into " + host.hero_name, 0)
	var friends: Array[String] = bonds.bonded_partners(fodder.hero_id)
	_remove(fodder)
	citadel.lobby_panic = clampf(citadel.lobby_panic + float(result["panic"]), 0.0, 100.0)
	for o: HeroData in heroes:
		if o == host:
			continue
		var close: bool = friends.has(o.hero_id)
		o.add_stress(float(result["panic"]) * (1.0 if close else 0.5))
		o.add_loyalty(-28.0 if close else -8.0)
		o.add_sanity(-10.0 if close else -2.0)
		if close:
			mourning[o.hero_id] = 30
	bonds.forget(fodder.hero_id)
	say("%s went into the Synthesis Pad. %s came out." % [fodder.given_name(), host.given_name()], "bad")
	if result["note"] == "Ego Fracture":
		say("%s answers to two names now." % host.given_name(), "bad")
	result["ok"] = true
	result["reason"] = ""
	return result


func start_promotion(id: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var h: HeroData = hero(id)
	if h == null:
		return no("They are gone")
	var why: String = PromotionEngine.problem(h, citadel.stones)
	if why != "":
		return no(why)
	citadel.stones -= int(Tables.economy("promotion_stones"))
	trial = PromotionEngine.run(h, world_of(h), _next_stream("PROMOTION"))
	trial["name"] = h.hero_name
	trial["visual"] = h.visual.duplicate()
	if trial["success"]:
		PromotionEngine.ascend(h)
		trial["star"] = h.star_rank
		trial["visual_after"] = h.visual.duplicate()
		trial["engraving"] = EngravingData.find(h.dormant_engraving).display_name if h.engraving_awake else ""
	else:
		trial["star"] = h.star_rank
		memorial.record_death(h, world_of(h).world_name, clock.day(), "Did not come out of the Promotion Chamber", 0)
		_grieve(h, "")
		_remove(h)
		bonds.forget(h.hero_id)
	return {"ok": true, "reason": "", "trial": trial}


## Called when the doors open on screen. The result was fixed and saved when they closed.
func conclude_promotion() -> Dictionary:
	if trial.is_empty():
		return no("The chamber is empty")
	var t: Dictionary = trial
	trial = {}
	var h: HeroData = hero(t["hero_id"])
	EventBus.promotion_completed.emit(h, t["success"], t["star"])
	say(("%s walked out with a new star." if t["success"] else "The doors opened on an empty room. %s is gone.") % t["name"],
		"good" if t["success"] else "bad")
	return {"ok": true, "reason": "", "trial": t}


func duel(a_id: String, b_id: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	var a: HeroData = hero(a_id)
	var b: HeroData = hero(b_id)
	if a == null or b == null or not bonds.feuding(a_id, b_id):
		return no("They have nothing to settle")
	return _fight_duel(a, b)


func _fight_duel(a: HeroData, b: HeroData) -> Dictionary:
	var rng: DeterministicStream = _next_stream("DUEL")
	var sa: float = a.strength + a.dexterity + a.stamina + a.level * 1.5 + a.skill_level(a.main_skill()) * 2.0
	var sb: float = b.strength + b.dexterity + b.stamina + b.level * 1.5 + b.skill_level(b.main_skill()) * 2.0
	var won: HeroData = a if rng.chance(sa / (sa + sb)) else b
	var lost: HeroData = b if won == a else a
	won.add_stress(-6.0)
	lost.add_stress(8.0)
	won.gain_xp(25)
	lost.gain_xp(25)
	if rng.chance(0.3):
		lost.add_injury("deep_gash")
	bonds.settle(a.hero_id, b.hero_id)
	say("%s and %s fought it out in the yard. %s won. They will stand in one line now." % [a.given_name(), b.given_name(), won.given_name()], "feud")
	return {"ok": true, "reason": "", "winner": won.hero_id}


# ------------------------------------------------------------------ the Tower

func highest_open_floor() -> int:
	return mini(floors_cleared + 1, TowerGenerator.top_floor())


## Who will not go, and why: {hero_id: tag}. Empty means the squad can leave.
func squad_objections(squad: Array[String], leader_id: String) -> Dictionary:
	var out: Dictionary = {}
	var leader: HeroData = hero(leader_id)
	for id: String in squad:
		var tag: String = Psyche.refuses_deployment(hero(id))
		if tag != "":
			out[id] = tag
	if leader != null and leader.loyalty >= 75.0:
		return out        # a leader they respect can keep two enemies in line
	for i: int in squad.size():
		for j: int in range(i + 1, squad.size()):
			if bonds.feuding(squad[i], squad[j]):
				out[squad[j]] = Psyche.SWORN_ENEMY
	return out


func start_expedition(floor_num: int, squad: Array[String], leader_id: String) -> Dictionary:
	if busy() != "":
		return no(busy())
	if floor_num > highest_open_floor() or floor_num < 1:
		return no("Clear Floor %d first" % highest_open_floor())
	if squad.is_empty() or squad.size() > 5:
		return no("Choose one to five people")
	var members: Array[HeroData] = []
	for id: String in squad:
		var h: HeroData = hero(id)
		if h == null or members.has(h):
			return no("Someone on that list is not here")
		members.append(h)
	var refusals: Dictionary = squad_objections(squad, leader_id)
	if not refusals.is_empty():
		var first: String = refusals.keys()[0]
		return {"ok": false, "reason": "%s will not go. %s" % [hero(first).given_name(), refusals[first]], "refusals": refusals}
	raid = CombatSimulator.new()
	raid_squad.assign(squad)
	raid_start = {}
	for h: HeroData in members:
		h.activity = "Tower"
		h.expeditions += 1
		raid_start[h.hero_id] = {"level": h.level, "stress": h.stress, "kills": h.kills}
	raid.setup(TowerGenerator.blueprint(root, floor_num, difficulty, floor_num <= floors_cleared), members, leader_id, bonds, difficulty,
		_next_stream("RAID"), memorial.grief_factor())
	return OK


func issue_tactical_arrow(from: Vector2, to: Vector2) -> Dictionary:
	return raid.issue_tactical_arrow(from, to) if raid != null else no("Nobody is in the Tower")


func rally_flare(at: Vector2) -> Dictionary:
	return raid.rally_flare(at) if raid != null else no("Nobody is in the Tower")


func emergency_evacuate() -> Dictionary:
	return raid.emergency_evacuate() if raid != null else no("Nobody is in the Tower")


## Turns a finished fight into rewards, wounds, funerals and one decision.
func finish_expedition() -> Dictionary:
	if raid == null or raid.outcome == "":
		return no("It is not over")
	var floor_num: int = raid.bp.floor_number
	var first_clear: bool = raid.outcome == "clear" and floor_num > floors_cleared
	var rng: DeterministicStream = _next_stream("RAID")
	var r: Dictionary = {
		"floor": floor_num, "floor_name": raid.bp.floor_name, "outcome": raid.outcome, "first_clear": first_clear, "seconds": raid.time,
		"timeline": raid.timeline.duplicate(true), "dead": [], "survivors": [], "injured": {}, "relics": [], "gains": {},
	}
	for u: CombatUnit in raid.units:
		if u.hero == null:
			continue
		if u.dead:
			_bury(u, floor_num, r)
		else:
			r["survivors"].append(u.hero.hero_id)
	if raid.outcome == "clear":
		r["gains"] = _reward(raid.bp, first_clear, rng)
		if first_clear:
			floors_cleared = floor_num
	var share: float = 1.0 if raid.outcome == "clear" else 0.35 * _share_slain()
	var xp: int = roundi(float(raid.bp.reward["xp"]) * share * (1.0 if first_clear or raid.outcome != "clear" else float(Tables.table("floors_1_20")["patrol"]["xp"])))
	var rows: Array[Dictionary] = []
	for u: CombatUnit in raid.units:
		if u.hero == null or u.dead:
			continue
		var h: HeroData = u.hero
		var ups: int = h.gain_xp(xp)
		h.fatigue = minf(100.0, h.fatigue + 35.0)
		h.hunger = minf(100.0, h.hunger + 20.0)
		h.activity = "Rest"
		if raid.outcome == "clear":
			h.add_loyalty(3.0)
		var hurt: String = _wound(u, rng)
		if hurt != "":
			r["injured"][h.hero_id] = hurt
		rows.append({"id": h.hero_id, "name": h.given_name(), "xp": xp, "levels": ups, "kills": h.kills - int(raid_start[h.hero_id]["kills"]),
			"stress_from": raid_start[h.hero_id]["stress"], "stress_to": h.stress, "injury": hurt, "damage": roundi(u.damage_dealt)})
	r["rows"] = rows
	renown += {"clear": 100 * floor_num if first_clear else 15, "evacuated": 5, "wipe": 0}[raid.outcome]
	raid = null
	raid_squad.clear()
	report = r
	decision = _next_decision(r)
	for d: Dictionary in r["dead"]:
		bonds.forget(d["id"])           # only now: the relic goes to whoever was closest
	for i: int in RAID_HOURS:
		advance_hour()
	return {"ok": true, "reason": "", "report": r}


## An evacuation in the first second taught nobody anything.
func _share_slain() -> float:
	var met: int = 0
	var slain: int = 0
	for u: CombatUnit in raid.units:
		met += u.team
		slain += int(u.team == 1 and u.dead)
	return float(slain) / maxi(1, met)


func _bury(u: CombatUnit, floor_num: int, r: Dictionary) -> void:
	var h: HeroData = u.hero
	var killer: String = ""
	for e: Dictionary in raid.timeline:
		if e["kind"] == "death" and e["hero"] == h.hero_id:
			killer = e["killer"]
	r["dead"].append({"id": h.hero_id, "name": h.hero_name, "killer": killer, "visual": h.visual.duplicate()})
	memorial.record_death(h, world_of(h).world_name, clock.day(), "Killed by %s, Floor %d" % [killer, floor_num], floor_num)
	for d: Dictionary in raid.drops:
		if d["hero"] == h.hero_id and d["taken"] and raid.outcome != "wipe":
			r["relics"].append(memorial.recover(h, world_of(h).world_name))
	_grieve(h, killer)
	_remove(h)
	EventBus.hero_died.emit(h, floor_num, killer)


func _grieve(h: HeroData, _killer: String) -> void:
	var close: Array[String] = bonds.bonded_partners(h.hero_id)
	for o: HeroData in heroes:
		if o == h:
			continue
		var near: bool = close.has(o.hero_id)
		if not raid_squad.has(o.hero_id):
			o.add_stress((20.0 if near else 7.0) * memorial.grief_factor())
		o.add_loyalty(-9.0 if near else -2.5)
		mourning[o.hero_id] = maxi(int(mourning.get(o.hero_id, 0)), 30 if near else 8)


func _reward(bp: FloorBlueprint, first: bool, rng: DeterministicStream) -> Dictionary:
	var p: Dictionary = Tables.table("floors_1_20")["patrol"]
	var g: Dictionary = {}
	for k: String in ["gold", "gems", "stones", "scrap", "rations"]:
		var n: float = float(bp.reward[k])
		if not first:
			n = float(rng.chance(float(p["stones"]))) if k == "stones" and n > 0.0 else n * float(p.get(k, 0.0)) if k != "stones" else 0.0
		g[k] = roundi(n)
		citadel.set(k, citadel.get(k) + g[k])
	return g


func _wound(u: CombatUnit, rng: DeterministicStream) -> String:
	if u.lowest > 0.34 or not rng.chance(remap(clampf(u.lowest, 0.05, 0.34), 0.34, 0.05, 0.40, 0.95)):
		return ""
	var fits: Array = []
	for id: String in Tables.table("injuries"):
		var only: String = Tables.table("injuries")[id].get("only_weapon", "")
		if (only == "" or only == u.hero.weapon["kind"]) and not u.hero.persistent_injuries.has(id):
			fits.append(id)
	if fits.is_empty():
		return ""
	var id: String = rng.pick(fits)
	u.hero.add_injury(id)
	u.hero.station = "barracks"
	return id


# ------------------------------------------------------------------ the decision afterwards

func _next_decision(r: Dictionary) -> Dictionary:
	if heroes.is_empty():
		return {}
	var survivors: Array = r["survivors"]
	var refused: Dictionary = {}
	for e: Dictionary in r["timeline"]:
		if e["kind"] == "refusal" and survivors.has(e["hero"]):
			refused = e
	for ev: Dictionary in Tables.table("events")["events"]:
		var d: Dictionary = {"id": ev["id"], "subject": "", "friend": "", "values": {"fairy": Tables.word("fairy")}}
		match ev["when"]:
			"relic":
				if r["relics"].is_empty() or survivors.is_empty():
					continue
				var w: Dictionary = r["relics"][0]
				d["friend"] = _closest_to(w["owner_id"], survivors)
				d["values"].merge({"subject": str(w["owner"]).get_slice(" ", 0), "weapon": w["name"], "friend": hero(d["friend"]).given_name()})
			"wipe":
				if r["outcome"] != "wipe":
					continue
			"refusal":
				if refused.is_empty():
					continue
				d["subject"] = refused["hero"]
				d["values"].merge({"subject": hero(refused["hero"]).given_name(), "reason": {
					Psyche.PANICKED: "They say they never heard the order.",
					Psyche.DISTRUSTS: "They say it would have got them killed.",
					Psyche.PROTECTING: "They say someone needed them where they were."}[refused["tag"]]})
			"injury":
				if r["injured"].is_empty():
					continue
				d["subject"] = (r["injured"] as Dictionary).keys()[0]
				d["values"].merge({"subject": hero(d["subject"]).given_name(), "injury": str(Tables.table("injuries")[r["injured"][d["subject"]]]["name"]).to_lower()})
			"clean":
				if r["outcome"] != "clear" or not r["dead"].is_empty():
					continue
		d["title"] = ev["title"]
		d["text"] = (ev["text"] as String).format(d["values"])
		return d
	return {}


func _closest_to(dead_id: String, survivors: Array) -> String:
	for id: String in bonds.bonded_partners(dead_id):
		if survivors.has(id):
			return id
	var best: String = survivors[0]
	for id: String in survivors:
		if hero(id).loyalty > hero(best).loyalty:
			best = id
	return best


func decision_choices() -> Array:
	for ev: Dictionary in Tables.table("events")["events"]:
		if ev["id"] == decision.get("id", ""):
			return ev["choices"]
	return []


## "" when the choice can be made now, otherwise the reason it cannot.
func choice_problem(choice: Dictionary) -> String:
	if citadel.gold < int(choice.get("gold", 0)):
		return "Not enough Gold"
	if citadel.rations < float(choice.get("rations", 0)):
		return "Not enough rations"
	if bool(choice["effects"].get("enshrine", false)) and memorial.relics.size() >= memorial.slots():
		return "The Archive is full"
	return ""


func resolve_decision(choice_id: String) -> Dictionary:
	if decision.is_empty():
		return no("There is nothing to decide")
	var choice: Dictionary = {}
	for c: Dictionary in decision_choices():
		if c["id"] == choice_id:
			choice = c
	if choice.is_empty():
		return no("That is not one of the choices")
	if choice_problem(choice) != "":
		return no(choice_problem(choice))
	var e: Dictionary = choice["effects"]
	var subject: HeroData = hero(decision["subject"])
	var friend: HeroData = hero(decision["friend"])
	citadel.gold += int(e.get("gold", 0)) - int(choice.get("gold", 0))
	citadel.rations = maxf(0.0, citadel.rations + float(e.get("rations", 0.0)))
	citadel.scrap += int(e.get("scrap", 0))
	if not memorial.recovered.is_empty():
		var relic: Dictionary = memorial.recovered[0]
		if e.has("enshrine"):
			memorial.enshrine(relic)
		elif e.has("inherit"):
			memorial.recovered.erase(relic)
			relic["history"] = "Carried by %s until Floor %d" % [relic["owner"], int(report.get("floor", 0))]
			relic["quality"] = float(relic["quality"]) + 0.08
			if friend != null and friend.weapon["kind"] == relic["kind"]:
				_hand_over(friend, relic)
			else:
				citadel.armory.append(relic)
				if friend != null:
					say("%s cannot use a %s. It hangs on the rack with their name under it." % [friend.given_name(), relic["kind"]])
		elif e.has("scrap"):
			memorial.recovered.erase(relic)
	# Anything else that came back goes on the rack, to be enshrined or used later
	for w: Dictionary in memorial.recovered.duplicate():
		memorial.recovered.erase(w)
		citadel.armory.append(w)
	if subject != null and e.has("tonic"):
		subject.heal_injuries(24.0)
	if subject != null and e.has("infirmary"):
		subject.station = "infirmary"
	if subject != null and e.has("worsen"):
		for i: String in subject.injury_hours:
			subject.injury_hours[i] = float(subject.injury_hours[i]) + 24.0
	for h: HeroData in heroes:
		if e.has("xp_all"):
			h.gain_xp(int(e["xp_all"]))
		for who: String in ["subject", "friend", "all"]:
			if e.has(who) and (who == "all" or (who == "subject" and h == subject) or (who == "friend" and h == friend)):
				for k: String in e[who]:
					h.call("add_" + k, float(e[who][k]))
	decision = {}
	return OK


## Any weapon on the rack that once belonged to someone lost can still be enshrined.
func enshrine_from_armory(index: int) -> Dictionary:
	if busy() != "":
		return no(busy())
	if index < 0 or index >= citadel.armory.size() or not citadel.armory[index].has("owner"):
		return no("That never belonged to one of the fallen")
	if not memorial.enshrine(citadel.armory[index]):
		return no("The Archive is full")
	citadel.armory.remove_at(index)
	return OK


# ------------------------------------------------------------------ time

## Real seconds with the app open.
func feed_time(real_seconds: float) -> int:
	if busy() != "":
		return 0
	var due: int = clock.feed(real_seconds)
	for i: int in due:
		advance_hour()
	return due


## Time with the app closed. Stops at an empty larder, so nobody starves while you sleep.
func catch_up(now_unix: float) -> int:
	if raid != null:
		clock.last_seen_unix = now_unix    # the raid waits for you
		return 0
	var due: int = clock.feed_offline(now_unix)
	var done: int = 0
	for i: int in due:
		if citadel.rations <= 0.5:
			break
		advance_hour()
		done += 1
	return done


func wait_until_dawn() -> Dictionary:
	if busy() != "":
		return no(busy())
	var n: int = clock.hours_until_dawn()
	for i: int in n:
		advance_hour()
	return {"ok": true, "reason": "", "hours": n}


func advance_hour() -> void:
	clock.hours += 1
	var rng: DeterministicStream = DeterministicStream.derive(root, "LOBBY", clock.hours)
	citadel.lobby_panic = maxf(0.0, citadel.lobby_panic - 1.1)
	var veteran: bool = false
	for h: HeroData in heroes:
		veteran = veteran or (h.station == "yard" and h.star_rank >= 3)
	for h: HeroData in heroes.duplicate():
		if raid != null and raid_squad.has(h.hero_id):
			continue
		var ctx: Dictionary = {
			"hour": clock.hour_of_day(), "panic": citadel.lobby_panic, "rations": citadel.rations, "overcrowded": overcrowded(),
			"has_friend": not bonds.bonded_partners(h.hero_id).is_empty(), "has_feud": not bonds.feuds_of(h.hero_id).is_empty(),
			"grieving": int(mourning.get(h.hero_id, 0)) > 0,
		}
		h.activity = LobbyUtilityAI.choose(h, ctx, rng)
		_do_hour(h, veteran, rng)
	if clock.hour_of_day() == DilationClock.DAWN_HOUR:
		_dawn(rng)


func _do_hour(h: HeroData, veteran: bool, rng: DeterministicStream) -> void:
	h.hunger = minf(100.0, h.hunger + 4.2)
	if h.hunger >= 95.0:
		h.add_stress(2.5)
		h.add_loyalty(-0.6)
	if overcrowded():
		h.add_stress(1.2)
	if citadel.lobby_panic > 30.0:
		h.add_stress(0.4)
	var mended: float = 1.0
	var able: float = 1.0
	for i: String in h.persistent_injuries:
		able += float(Tables.table("injuries")[i]["labor"])
	able = maxf(able, 0.2)
	match h.activity:
		"Train":
			var gain: float = 9.0 * citadel.power("yard") * able * (1.25 if h.has_trait("Quick Study") else 1.0)
			if veteran and h.star_rank <= 2:
				gain *= 2.0
			SkillFusionGraph.practise(h, h.main_skill(), roundi(gain))
			if h.visual["off"] != "":
				SkillFusionGraph.practise(h, "basic_shield", roundi(gain * 0.7))
				h.add_feat("blocks")
			else:
				SkillFusionGraph.practise(h, "focus", roundi(gain * 0.3))
			h.add_feat("drill_hours")
			h.gain_xp(roundi(5.0 * citadel.power("yard") * able))
			h.fatigue = minf(100.0, h.fatigue + 6.0)
			_notice_potential(h)
		"Craft":
			h.fatigue = minf(100.0, h.fatigue + 5.0)
			var worst: HeroData = null
			for o: HeroData in heroes:
				if o.equipped_weapon_durability < 100.0 and (worst == null or o.equipped_weapon_durability < worst.equipped_weapon_durability):
					worst = o
			if worst != null:
				worst.equipped_weapon_durability = minf(100.0, worst.equipped_weapon_durability
					+ 5.0 * able * (0.6 + float(h.artisan_aptitudes["blacksmithing"]) / 100.0) * citadel.power("smithy"))
			elif rng.chance(0.12 * able):
				citadel.scrap += 1
		"Cook":
			h.fatigue = minf(100.0, h.fatigue + 4.0)
			var made: float = Tables.economy("rations_per_cook_hour") * able * (0.5 + float(h.artisan_aptitudes["cooking"]) / 100.0) * citadel.power("mess")
			var cost: int = int(Tables.economy("ration_batch_gold"))
			if citadel.gold >= cost and citadel.rations < 60.0:
				citadel.gold -= cost
				citadel.rations += made
		"Eat":
			citadel.rations = maxf(0.0, citadel.rations - 0.5)
			h.hunger = maxf(0.0, h.hunger - 60.0)
			h.add_stress(-1.0)
		"Rest":
			h.fatigue = maxf(0.0, h.fatigue - 12.0)
			h.add_stress(-1.6)
		"Heal":
			mended = 2.0 if h.station == "infirmary" else 1.4
			mended *= citadel.power("mess")
			h.fatigue = maxf(0.0, h.fatigue - 8.0)
			h.add_stress(-1.2)
		"Talk":
			h.add_stress(-1.8)
			var other: HeroData = rng.pick(heroes)
			if other != h:
				bonds.spend_time(h, other, 2.0)
		"Mourn":
			mourning[h.hero_id] = int(mourning.get(h.hero_id, 0)) - 2
			h.add_stress(-1.5 - memorial.relics.size() * 0.3)
		"Duel":
			var foe: HeroData = hero(bonds.feuds_of(h.hero_id)[0])
			if foe != null and not (raid != null and raid_squad.has(foe.hero_id)):
				_fight_duel(h, foe)
		"Brood":
			h.add_stress(0.4)
			h.add_loyalty(-0.4)
			h.fatigue = maxf(0.0, h.fatigue - 4.0)
		"Petition":
			h.add_stress(-0.8)
			if rng.chance(0.2):
				say("%s asked %s when they can go home." % [h.given_name(), Tables.word("fairy")], "bad")
	if int(mourning.get(h.hero_id, 0)) > 0:
		mourning[h.hero_id] = int(mourning[h.hero_id]) - 1
	for healed: String in h.heal_injuries(mended * (1.0 + h.effect("heal_rate"))):
		say("%s's %s has healed." % [h.given_name(), str(Tables.table("injuries")[healed]["name"]).to_lower()], "good")
	if h.stress >= 100.0:
		h.stress = 68.0
		h.add_sanity(-10.0)
		h.add_loyalty(-6.0)
		h.add_composure(-3.0)
		say("%s broke down in the courtyard and would not say why." % h.given_name(), "bad")


## Talent shows with time in the yard. The Anomaly sees it at once.
func _notice_potential(h: HeroData) -> void:
	if h.trait_known or h.star_rank > 2:
		return
	h.add_feat("yard_hours")
	var eye: bool = false
	for o: HeroData in heroes:
		eye = eye or (o.is_anomaly and o.station == "yard" and o != h)
	if eye or int(h.feats["yard_hours"]) >= 20:
		h.trait_known = true
		var room: int = h.growth_ceiling - h.star_rank
		if room >= 3 or (h.dormant_engraving != "" and room >= 1):
			say("%s moves like someone who was meant for more than %s." % [h.given_name(), h.profession.to_lower()], "good")


func _dawn(rng: DeterministicStream) -> void:
	var due: int = int(Tables.economy("upkeep_per_hero")) * heroes.size()
	if citadel.gold >= due:
		citadel.gold -= due
	else:
		citadel.gold = 0
		for h: HeroData in heroes:
			h.add_loyalty(-4.0)
		say("There was not enough gold for wages and coal.", "bad")
	if citadel.rations < heroes.size():
		say("The larder is nearly empty. Put someone in the Mess Hall.", "bad")
	for w: DimensionData in atlas:
		if clock.hours >= w.collapse_clock_ticks and not collapsed.has(w.dimension_id):
			collapsed[w.dimension_id] = true
			EventBus.collapse_clock_expired.emit(w.dimension_id)
			for h: HeroData in heroes:
				if h.home_dimension_id == w.dimension_id:
					h.add_stress(35.0)
					say("%s is gone. %s felt it before the message came." % [w.world_name, h.given_name()], "bad")
	if heroes.size() >= 2 and rng.chance(0.25):
		var a: HeroData = rng.pick(heroes)
		var b: HeroData = rng.pick(heroes)
		if a != b:
			bonds.spend_time(a, b, 8.0)
	EventBus.day_started.emit(clock.day())


# ------------------------------------------------------------------ save

func to_dict() -> Dictionary:
	var people: Array[Dictionary] = []
	for h: HeroData in heroes:
		people.append(h.to_dict())
	return {
		"root": root, "difficulty": difficulty, "clock": clock.to_dict(), "citadel": citadel.to_dict(), "bonds": bonds.to_dict(),
		"memorial": memorial.to_dict(), "heroes": people, "cursors": cursors.duplicate(), "taken_names": taken_names.duplicate(),
		"floors_cleared": floors_cleared, "renown": renown, "mourning": mourning.duplicate(), "collapsed": collapsed.duplicate(),
		"notes": notes.duplicate(true), "raid": raid.to_dict() if raid != null else {}, "raid_squad": raid_squad.duplicate(),
		"raid_start": raid_start.duplicate(true), "report": report.duplicate(true), "decision": decision.duplicate(true),
		"trial": trial.duplicate(true),
	}


static func from_dict(d: Dictionary) -> GameSession:
	var s: GameSession = GameSession.create(d["root"], d["difficulty"])
	s.clock.from_dict(d["clock"])
	s.citadel.from_dict(d["citadel"])
	s.bonds.from_dict(d["bonds"])
	s.memorial.from_dict(d["memorial"])
	for row: Dictionary in d["heroes"]:
		s.heroes.append(HeroData.from_dict(row))
	for k: String in ["cursors", "taken_names", "mourning", "collapsed", "raid_start", "report", "decision", "trial"]:
		s.set(k, (d[k] as Dictionary).duplicate(true))
	s.floors_cleared = d["floors_cleared"]
	s.renown = d["renown"]
	s.notes.assign((d["notes"] as Array).duplicate(true))
	s.raid_squad.assign(d["raid_squad"])
	if not (d["raid"] as Dictionary).is_empty():
		var by_id: Dictionary = {}
		for h: HeroData in s.heroes:
			by_id[h.hero_id] = h
		s.raid = CombatSimulator.from_dict(d["raid"], TowerGenerator.blueprint(s.root, d["raid"]["floor"], s.difficulty, d["raid"]["patrol"]), by_id, s.bonds, s.difficulty)
	return s
