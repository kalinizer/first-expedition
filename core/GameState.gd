extends Node
## Autoload. Owns the running account, saves after every command, and feeds it real time.
## Screens call the methods here and nothing deeper.

const SLOT: String = "user://ironman_slot_1.sav"
const RAID_SNAPSHOT_TICKS: int = 20       # once a second
const FASTEST: int = 5
const LONGEST_FRAME: float = 0.25         # after a hitch the base slows down instead of skipping ahead

var session: GameSession = null
var slot: String = SLOT
var autosave: bool = true
var paused: bool = false
var away_hours: int = 0                   # what catch_up() did on load, for the welcome line
var replay: CombatSimulator = null        # an old fight somebody is looking at. The base stands still meanwhile
var replay_speed: int = 1
var speed: int = 1                        # how fast the base lives while it is watched, 0 to FASTEST. Never saved: it opens at 1
var slow_for_news: bool = true            # a setting of the device, see SettingsOverlay
var covered: bool = false                 # a page lies over the base. Main says so. Nobody lives on behind a page
var by_itself: bool = false               # the change being announced is only an hour that went by, not something the Master did
var _bank: float = 0.0
var _living: bool = false                 # an hour is being lived right now, with somebody watching
var _news: String = ""
var _away: bool = false                   # the client cannot be seen


func _ready() -> void:
	EventBus.lobby_note.connect(func(text: String, tone: String) -> void:
		if _living and (Tables.table("lobby")["important"] as Array).has(tone):
			_news = text)


## 0 stands still. Only for the base: the Tower has a clock of its own.
func set_speed(to: int, why: String = "") -> void:
	speed = clampi(to, 0, FASTEST)
	EventBus.speed_changed.emit(speed, why)


## How much of a frame the people at home live through, for whoever draws them: 0 when time was stopped, the plain frame
## while something else holds the clock, so that somebody who has just arrived still walks out of the light.
func lobby_delta(delta: float) -> float:
	if paused or covered or session == null or session.stands_still():
		return delta
	return minf(delta, LONGEST_FRAME) * speed


func _unseen() -> bool:
	return DisplayServer.get_name() != "headless" and not DisplayServer.window_can_draw()


## One frame of life at home. The hours are whole ones and each comes out the same however it was reached.
func live(delta: float) -> int:
	if session == null or covered or speed == 0 or session.heroes.is_empty():
		return 0
	_living = true
	_news = ""
	var done: int = session.feed_live(minf(delta, LONGEST_FRAME) * speed)
	_living = false
	if done > 0:
		by_itself = true
		commit()
		by_itself = false
		if speed > 1 and slow_for_news and (_news != "" or session.stands_still()):
			set_speed(1, _news if _news != "" else "A choice is waiting")
	return done


func has_save() -> bool:
	return IronmanSerializer.newest(slot)["status"] == IronmanSerializer.Status.OK


func save_status() -> int:
	return IronmanSerializer.newest(slot)["status"]


## An empty difficulty leaves it to the world.
func new_account(seed_value: int, difficulty: String) -> void:
	SeedManager.set_root(seed_value)
	session = GameSession.create(seed_value, WorldRank.of(seed_value) if difficulty == "" else difficulty)
	session.rank_hidden = difficulty == ""
	HomeDimension.begin(session)
	OneWorld.begin(session)
	session.clock.last_seen_unix = Time.get_unix_time_from_system()
	speed = 1
	commit()


func load_account() -> bool:
	var r: Dictionary = IronmanSerializer.newest(slot)
	if r["status"] != IronmanSerializer.Status.OK:
		return false
	session = GameSession.from_dict(r["data"])
	SeedManager.set_root(session.root)
	if r["put_back"]:
		session.say("Somebody put an old day back in the drawer. It did not take. What happened here has happened.", "bad")
	away_hours = session.catch_up(Time.get_unix_time_from_system())
	speed = 1
	commit()
	return true


func commit() -> void:
	if session == null:
		return
	if autosave:
		session.clock.last_seen_unix = Time.get_unix_time_from_system()
		var err: Error = IronmanSerializer.keep(slot, session.to_dict(), true)
		if err != OK:
			push_error("Save failed: %s" % error_string(err))
	EventBus.state_changed.emit()


func _done(result: Dictionary) -> Dictionary:
	if result["ok"]:
		commit()
	return result


func _process(delta: float) -> void:
	if session == null or paused:
		return
	if replay != null:
		advance_replay(delta)
	elif session.raid != null:
		advance_raid(delta)
	elif _unseen():
		leave()
	else:
		come_back()
		live(delta)


## Runs the fight in fixed steps, whatever the frame rate, and saves once a second and at every death.
func advance_raid(delta: float) -> void:
	if session == null or session.raid == null:
		return
	var sim: CombatSimulator = session.raid
	_bank = minf(_bank + delta, 0.25)       # after a hitch, slow down instead of skipping ahead
	while _bank >= CombatSimulator.DT and sim.outcome == "":
		_bank -= CombatSimulator.DT
		var deaths: int = sim.drops.size()
		sim.tick()
		raid_ticked.emit(sim)
		var final: bool = sim.drops.size() != deaths or sim.outcome != ""
		if autosave and (final or sim.ticks % RAID_SNAPSHOT_TICKS == 0):
			IronmanSerializer.keep(slot, session.to_dict(), final)


## The last expedition once more. It costs nothing, pays nothing and changes nothing.
func watch_again() -> Dictionary:
	if session == null or session.raid != null:
		return GameSession.no("Not in the middle of a fight")
	if not Rewatch.ready(session):
		return GameSession.no("There is no fight to look at yet")
	replay = Rewatch.open(session)
	replay_speed = 1
	_bank = 0.0
	return GameSession.OK


func stop_watching() -> void:
	replay = null
	paused = false


func advance_replay(delta: float) -> void:
	_bank = minf(_bank + delta * replay_speed, 0.25 * replay_speed)
	while replay != null and _bank >= CombatSimulator.DT and replay.outcome == "":
		_bank -= CombatSimulator.DT
		replay.tick()
		raid_ticked.emit(replay)


## The fight on the screen, whichever it is.
func fight() -> CombatSimulator:
	return replay if replay != null else session.raid if session != null else null


signal raid_ticked(sim: CombatSimulator)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if what == NOTIFICATION_APPLICATION_PAUSED:
			leave()
		commit()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		come_back()


## Out of sight: the live clock stops here, and coming back counts the time between once, at the slow rate.
func leave() -> void:
	if session != null and not _away:
		_away = true
		commit()


func come_back() -> void:
	if session == null or not _away:
		return
	_away = false
	session.catch_up(Time.get_unix_time_from_system())
	speed = mini(speed, 1)
	EventBus.speed_changed.emit(speed, "")
	commit()


# ------------------------------------------------------------------ commands

## Orders cost energy, so a pause cannot be used to plan them for free, and each is saved at once,
## so closing the app cannot take one back.
func _order(call_it: Callable) -> Dictionary:
	if paused:
		return GameSession.no("Resume first")
	return _done(call_it.call())


func name_base(typed: String) -> Dictionary:
	return _done(session.name_base(typed))


func summon(banner: String) -> Dictionary:
	return _done(session.summon(banner))


func emergency_levy() -> Dictionary:
	return _done(session.emergency_levy())


func dismiss(id: String) -> Dictionary:
	return _done(session.dismiss(id))


func assign_hero_to_station(id: String, station: String) -> Dictionary:
	return _done(session.assign_hero_to_station(id, station))


func order_everyone(what: String) -> Dictionary:
	return _done(session.order_everyone(what))


func fill_posts() -> Dictionary:
	return _done(session.fill_posts())


func upgrade_facility(station: String, plot: String = "") -> Dictionary:
	return _done(session.upgrade_facility(station, plot))


func forge_weapon(kind: String, heat: float) -> Dictionary:
	return _done(session.forge_weapon(kind, heat))


func equip(id: String, armory_index: int) -> Dictionary:
	return _done(session.equip(id, armory_index))


func repair(id: String) -> Dictionary:
	return _done(session.repair(id))


func treat(id: String, method: String) -> Dictionary:
	return _done(session.treat(id, method))


func commit_synthesis(host_id: String, fodder_id: String) -> Dictionary:
	return _done(session.commit_synthesis(host_id, fodder_id))


func start_promotion(id: String) -> Dictionary:
	return _done(session.start_promotion(id))


func conclude_promotion() -> Dictionary:
	return _done(session.conclude_promotion())


func choose_road(id: String, road: String) -> Dictionary:
	return _done(session.choose_road(id, road))


func ask_to_teach(id: String) -> Dictionary:
	return _done(session.ask_to_teach(id))


func ask_back(id: String) -> Dictionary:
	return _done(session.ask_back(id))


func duel(a: String, b: String) -> Dictionary:
	return _done(session.duel(a, b))


func start_expedition(floor_num: int, squad: Array[String], leader_id: String, plan: Dictionary = {}, second: Array[String] = [], mission: String = "") -> Dictionary:
	_bank = 0.0
	return _done(session.start_expedition(floor_num, squad, leader_id, plan, second, mission))


func issue_tactical_arrow(from: Vector2, to: Vector2, part: String = "") -> Dictionary:
	return _order(session.issue_tactical_arrow.bind(from, to, part))


func shift_formation(to: String) -> Dictionary:
	return _order(session.shift_formation.bind(to))


func send_reserve() -> Dictionary:
	return _order(session.send_reserve)


func hold_back(on: bool) -> Dictionary:
	return _order(session.hold_back.bind(on))


func rally_flare(at: Vector2) -> Dictionary:
	return _order(session.rally_flare.bind(at))


func emergency_evacuate() -> Dictionary:
	return _order(session.emergency_evacuate)


func finish_expedition() -> Dictionary:
	return _done(session.finish_expedition())


func resolve_decision(choice_id: String) -> Dictionary:
	return _done(session.resolve_decision(choice_id))


func enshrine_from_armory(index: int) -> Dictionary:
	return _done(session.enshrine_from_armory(index))


func give_gift(hero_id: String, gift_id: String) -> Dictionary:
	return _done(session.give_gift(hero_id, gift_id))


func compose_stone() -> Dictionary:
	return _done(session.compose_stone())


func craft_item(id: String) -> Dictionary:
	return _done(session.craft_item(id))


func use_item(hero_id: String, item_id: String) -> Dictionary:
	return _done(session.use_item(hero_id, item_id))


func start_dig(id: String) -> Dictionary:
	return _done(session.start_dig(id))


func restore_ward(ward: int) -> Dictionary:
	return _done(session.restore_ward(ward))


func use_ruin(id: String, hero_id: String = "") -> Dictionary:
	return _done(session.use_ruin(id, hero_id))


func seek_engraving(hero_id: String, depth: String) -> Dictionary:
	return _done(session.seek_engraving(hero_id, depth))


func assign_terrace(hero_id: String, terrace: int) -> Dictionary:
	return _done(session.assign_terrace(hero_id, terrace))


func spar(a: String, b: String) -> Dictionary:
	return _done(session.spar(a, b))


func start_mock(floor_num: int, squad: Array[String], leader_id: String, plan: Dictionary = {}, side: String = "heroes") -> Dictionary:
	_bank = 0.0
	return _done(session.start_mock(floor_num, squad, leader_id, plan, side))


func buy_in_raid(item_id: String, at: Vector2) -> Dictionary:
	return _order(session.buy_in_raid.bind(item_id, at))


func sell_stones(count: int = 1) -> Dictionary:
	return _done(session.sell_stones(count))


func turn_decree(id: String) -> Dictionary:
	return _done(session.turn_decree(id))


## An empty id takes the job away from whoever has it.
func appoint(office: String, id: String) -> Dictionary:
	return _done(session.appoint(office, id))


func wear(id: String, index: int) -> Dictionary:
	return _done(session.wear(id, index))


func restyle(id: String, dna: String) -> Dictionary:
	return _done(session.restyle(id, dna))


func set_overtime(id: String, on: bool) -> Dictionary:
	return _done(session.set_overtime(id, on))


func set_guarded(id: String, on: bool) -> Dictionary:
	return _done(session.set_guarded(id, on))


func answer_proposal(id: String, yes: bool) -> Dictionary:
	return _done(session.answer_proposal(id, yes))


func dispatch_trainee(id: String) -> Dictionary:
	return _done(session.dispatch_trainee(id))


func wait_until_dawn() -> Dictionary:
	return _done(session.wait_until_dawn())


func hold_funeral(kind: String) -> Dictionary:
	return _done(session.hold_funeral(kind))


func clear_report() -> void:
	session.report = {}
	commit()
