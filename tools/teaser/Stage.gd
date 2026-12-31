extends RefCounted
## Sets up one fight for the camera: a new account from a seed, five people, a floor, and the bot that gives the orders.
## Everything goes by the ticks of the fight and nothing by the frames of the picture, so it comes out the same however it is filmed.

const ORDERS_EVERY: int = 6              # ticks between two looks of the bot
const LONGEST: int = 24000

var seed_value: int
var floor_no: int
var maps: bool
var hour: int
var xp: int
var level: int                           # with a star and a level the squad is one that belongs on that floor
var star: int
var bot: TestBot
var hold: float                          # the second of the fight at which the Master calls "Hold back", as a player would with the button


func _init(shot: Dictionary) -> void:
	seed_value = int(shot.get("seed", 4812))
	floor_no = int(shot["floor"])
	maps = bool(shot.get("maps", true))
	hour = int(shot.get("hour", -1))
	xp = int(shot.get("xp", 900 if floor_no > 2 else 300))
	star = int(shot.get("star", 0))
	hold = float(shot.get("hold_back", -1.0))
	level = int(shot.get("level", floor_no + floor_no / 2 + 8))


## What makes two shots the same fight.
func key() -> String:
	return "%d/%d/%s/%d/%d/%d/%d/%s" % [floor_no, seed_value, maps, hour, xp, star, level, hold]


## Opens the account and starts the expedition. "" when it worked, else why not. Nothing is written to the disk.
func open() -> String:
	GameState.autosave = false
	GameState.new_account(seed_value, "Standard")
	var s: GameSession = GameState.session
	if hour >= 0:
		s.clock.hours = hour
	s.citadel.gold = 50000
	var squad: Array[String] = []
	for i: int in 5:
		s.summon("normal")
		if s.heroes.size() <= i:
			return "only %d people came" % s.heroes.size()
		s.heroes[i].loyalty = 85.0
		if star > 0:
			WayTrialRun.ready_for(s.heroes[i], level, star)
			_dress(s.heroes[i])
		else:
			s.heroes[i].gain_xp(xp)
		squad.append(s.heroes[i].hero_id)
	s.floors_cleared = floor_no - 1
	s.maps = maps
	var r: Dictionary = s.start_expedition(floor_no, squad, squad[0])
	bot = TestBot.new(s, true)
	bot.evacuates = false
	return "" if r["ok"] else str(r["reason"])


## Wears what the chamber gives somebody with that many stars, see PromotionEngine.ascend().
func _dress(h: HeroData) -> void:
	var steel: String = "body_plate" if star >= 4 else "body_mail" if star == 3 else "body_leather"
	h.visual["body"] = "body_robe" if h.weapon["kind"] in ["staff", "wand"] else steel if str(h.visual["off"]) != "" else str(["body_mail", "body_leather", h.visual["body"]][h.summon_index % 3])
	h.visual["off"] = h.off_hand("off_kite" if star < 5 else "off_tower")


## Called after every tick, with a picture or without.
func orders(sim: CombatSimulator) -> void:
	if hold >= 0.0 and sim.time >= hold and not Mercy.on(sim):
		GameState.session.hold_back(true)
	if sim.outcome == "" and sim.ticks % ORDERS_EVERY == 0:
		bot._command(sim)


## Plays the whole fight without a picture. {moments, marks: {tick: how things stood}, outcome, ticks}
func scout() -> Dictionary:
	var why: String = open()
	if why != "":
		return {"error": why}
	var sim: CombatSimulator = GameState.session.raid
	var moments: Array[Dictionary] = []
	var marks: Dictionary = {}
	while sim.outcome == "" and sim.ticks < LONGEST:
		sim.tick()
		orders(sim)
		moments.append_array(Moments.read(sim))
		marks[sim.ticks] = Rewatch.mark(sim)
	return {"moments": moments, "marks": marks, "outcome": sim.outcome, "ticks": sim.ticks, "log": sim.log.size()}
