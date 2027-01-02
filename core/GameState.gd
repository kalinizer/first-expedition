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
var replay_speed: float = 1.0
## How fast a fight goes by. The steps of it are the same at any speed; only how quickly they follow one another changes.
const FIGHT_SPEEDS: Array[float] = [1.0, 2.0, 0.5]
const FALLING: float = 0.2                 # of their health, with a blade near: somebody is about to fall
const FALL_NEAR: float = 3.5
const LINGERS: float = 1.5                 # seconds it stays slow after, or it would flicker
var fight_speed: float = 1.0               # never saved: every run of the game begins at 1
var slow_when_falling: bool = true         # a setting of the device
var _slow_left: float = 0.0
var standing: float = 0.0                  # seconds the fight has not begun yet: the look over the field, the plan over the leader
var speed: int = 1                        # how fast the base lives while it is watched, 0 to FASTEST. Never saved: it opens at 1
var slow_for_news: bool = true            # a setting of the device, see SettingsOverlay
var covered: bool = false                 # a page lies over the base. Main says so. Nobody lives on behind a page
var by_itself: bool = false               # the change being announced is only an hour that went by, not something the Master did
var _bank: float = 0.0
var _living: bool = false                 # an hour is being lived right now, with somebody watching
var _news: String = ""
var _away: bool = false                   # the client cannot be seen
var parting: String = ""                  # why a server was left, for the title screen to say once
var link: ServerLink = null               # the server that owns the account, or null: the account lies on this device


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
		if link != null:
			link.command("live", [done])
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
	var told: Array = Earlier.keep(slot) if autosave else Earlier.read(slot)
	SeedManager.set_root(seed_value)
	session = GameSession.begin(seed_value, difficulty)
	if not told.is_empty():
		session.hearth["earlier"] = told
	_salin_for_testers.call_deferred()
	session.clock.last_seen_unix = Time.get_unix_time_from_system()
	speed = 1
	commit()


## For testers who have twenty minutes: see DayTwelve.
func start_late(seed_value: int) -> void:
	SeedManager.set_root(seed_value)
	session = DayTwelve.make(seed_value)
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
	_salin_for_testers()
	return true


func commit() -> void:
	if session == null:
		return
	if autosave and link == null:            # a server's account is never written over the one on this device
		session.clock.last_seen_unix = Time.get_unix_time_from_system()
		var err: Error = IronmanSerializer.keep(slot, session.to_dict(), true)
		if err != OK:
			push_error("Save failed: %s" % error_string(err))
	EventBus.state_changed.emit()


## what and with: the same command once more, for the server. The device does it at once, and the server's result is what counts.
func _done(result: Dictionary, what: String, with: Array) -> Dictionary:
	if result["ok"]:
		if link != null:
			link.command(what, with)
		commit()
	return result


## Goes on with an account a server has sent.
func go_online(to: ServerLink) -> void:
	link = to
	session = to.session
	SeedManager.set_root(session.root)
	away_hours = to.away_hours
	speed = 1
	_bank = 0.0
	_away = false
	paused = false
	EventBus.state_changed.emit()


## Lets go of the server. What lies on this device was never touched.
func go_offline() -> void:
	if link != null:
		link.close()
		link = null
		session = null
		paused = false


func _process(delta: float) -> void:
	if link != null:
		link.poll()
		if link.held():                      # nothing goes on that the server does not hear about
			return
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
	if standing > 0.0:
		standing = maxf(0.0, standing - delta)
		return
	_slow_left = LINGERS if slow_when_falling and somebody_falling(sim) else maxf(0.0, _slow_left - delta)
	var rate: float = fight_rate()
	_bank = minf(_bank + delta * rate, 0.25 * maxf(1.0, rate))       # after a hitch, slow down instead of skipping ahead
	while _bank >= CombatSimulator.DT and sim.outcome == "":
		_bank -= CombatSimulator.DT
		var deaths: int = sim.drops.size()
		sim.tick()
		raid_ticked.emit(sim)
		var final: bool = sim.drops.size() != deaths or sim.outcome != ""
		if link != null:
			if final or sim.ticks % RAID_SNAPSHOT_TICKS == 0:
				link.fight()
		elif autosave and (final or sim.ticks % RAID_SNAPSHOT_TICKS == 0):
			IronmanSerializer.keep(slot, session.to_dict(), final)


## How fast the fight on the screen goes by just now. A fight the server takes part in, and one watched again, keep their own time.
func fight_rate() -> float:
	if link != null or replay != null:
		return 1.0
	return minf(fight_speed, 0.5) if _slow_left > 0.0 and slow_when_falling else fight_speed


func next_fight_speed() -> void:
	fight_speed = FIGHT_SPEEDS[(FIGHT_SPEEDS.find(fight_speed) + 1) % FIGHT_SPEEDS.size()]


static func somebody_falling(sim: CombatSimulator) -> bool:
	for u: CombatUnit in sim.living(0):
		if u.active() and u.ratio() < FALLING and sim.living(1).any(func(m: CombatUnit) -> bool: return m.active() and m.pos.distance_to(u.pos) < FALL_NEAR + m.radius):
			return true
	return false


## The last expedition once more. It costs nothing, pays nothing and changes nothing.
func watch_again() -> Dictionary:
	if session == null or session.raid != null:
		return GameSession.no("Not in the middle of a fight")
	if not Rewatch.ready(session):
		return GameSession.no("There is no fight to look at yet")
	replay = Rewatch.open(session)
	replay_speed = 1.0
	_bank = 0.0
	return GameSession.OK


func stop_watching() -> void:
	replay = null
	paused = false


## Goes on to a moment without anybody looking, a few milliseconds at a time. True when it is there.
func skip_replay(to: float, most_ms: int) -> bool:
	var until: int = Time.get_ticks_msec() + most_ms
	while replay != null and replay.time < to and replay.outcome == "":
		if Time.get_ticks_msec() >= until:
			return false
		replay.tick()
	return true


func advance_replay(delta: float) -> void:
	_bank = minf(_bank + delta * replay_speed, 0.25 * replay_speed)
	while replay != null and _bank >= CombatSimulator.DT and replay.outcome == "":
		_bank -= CombatSimulator.DT
		replay.tick()
		raid_ticked.emit(replay)


## The fight on the screen, whichever it is.
func fight() -> CombatSimulator:
	return replay if replay != null else session.raid if session != null else null


signal came_back_to_fight              # the app was away in the middle of one: it waits until somebody says so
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
		if link != null:
			link.away = true
		commit()


func come_back() -> void:
	if session == null or not _away:
		return
	_away = false
	if fight() != null and fight().outcome == "" and not paused:
		came_back_to_fight.emit()
	if link != null:                         # the server knows how long it was
		link.away = false
		if session.raid == null:
			link.command("come_back", [])
		return
	session.catch_up(Time.get_unix_time_from_system())
	speed = mini(speed, 1)
	EventBus.speed_changed.emit(speed, "")
	commit()


# ------------------------------------------------------------------ commands

## Orders cost energy, so a pause cannot be used to plan them for free, and each is saved at once,
## so closing the app cannot take one back.
func _order(call_it: Callable, to_people: bool = true) -> Dictionary:
	if paused:
		return GameSession.no("Resume first")
	if session.raid != null and HandOver.who(session.raid) != null and not ["emergency_evacuate", "give_command"].has(str(call_it.get_method())):
		return GameSession.no("%s has the command" % HandOver.of(session.raid)["name"])
	var r: Dictionary = call_it.call()
	if r["ok"]:
		if link != null:
			link.fight()
		commit()
		if to_people and not (r.has("obeyed") and (r["obeyed"] as Array).is_empty()):      # an arrow nobody follows was not taken
			EventBus.order_taken.emit()
	return r


## Slow time, while an arrow is aimed or the shop is open. See GameSession.begin_aim().
func begin_aim() -> String:
	if session.raid != null and HandOver.who(session.raid) != null:
		return "%s has the command" % HandOver.of(session.raid)["name"]
	return session.begin_aim()


func start_slow() -> bool:
	return session.start_slow()


func stop_slow() -> void:
	session.stop_slow()


func set_crest(shape: int, cloth: int, sign: String) -> Dictionary:
	return _done(session.set_crest(shape, cloth, sign), "set_crest", [shape, cloth, sign])


func name_base(typed: String) -> Dictionary:
	return _done(session.name_base(typed), "name_base", [typed])


func summon(banner: String) -> Dictionary:
	return _done(session.summon(banner), "summon", [banner])


func emergency_levy() -> Dictionary:
	return _done(session.emergency_levy(), "emergency_levy", [])


func dismiss(id: String) -> Dictionary:
	return _done(session.dismiss(id), "dismiss", [id])


func assign_hero_to_station(id: String, station: String) -> Dictionary:
	return _done(session.assign_hero_to_station(id, station), "assign_hero_to_station", [id, station])


func order_everyone(what: String, why: String = "") -> Dictionary:
	return _done(session.order_everyone(what, why), "order_everyone", [what, why])


func write_on_wall(text: String) -> Dictionary:
	return _done(session.write_on_wall(text), "write_on_wall", [text])


func note_floor(f: int, text: String) -> Dictionary:
	return _done(session.note_floor(f, text), "note_floor", [f, text])


func pin_map(f: int, x: int, y: int, text: String) -> Dictionary:
	return _done(session.pin_map(f, x, y, text), "pin_map", [f, x, y, text])


func unpin_map(f: int, i: int) -> Dictionary:
	return _done(session.unpin_map(f, i), "unpin_map", [f, i])


func take_short(f: int, on: bool) -> Dictionary:
	return _done(session.take_short(f, on), "take_short", [f, on])


func fit_camp(f: int, what: String) -> Dictionary:
	return _done(session.fit_camp(f, what), "fit_camp", [f, what])


func say_sorry() -> Dictionary:
	return _done(session.say_sorry(), "say_sorry", [])


func undo() -> Dictionary:
	return _done(session.undo(), "undo", [])


func greet() -> Dictionary:
	return _done(session.greet(), "greet", [])


func fill_posts() -> Dictionary:
	return _done(session.fill_posts(), "fill_posts", [])


func upgrade_facility(station: String, plot: String = "") -> Dictionary:
	return _done(session.upgrade_facility(station, plot), "upgrade_facility", [station, plot])


func lay_out(laid: Dictionary) -> Dictionary:
	return _done(session.lay_out(laid), "lay_out", [laid])


func dress_building(id: String, part: String, choice: String) -> Dictionary:
	return _done(session.dress_building(id, part, choice), "dress_building", [id, part, choice])


func move_inside(id: String, thing: String, x: int, z: int, deg: int) -> Dictionary:
	return _done(session.move_inside(id, thing, x, z, deg), "move_inside", [id, thing, x, z, deg])


func lay_garden(list: Array) -> Dictionary:
	return _done(session.lay_garden(list), "lay_garden", [list])


func keep_layout(called: String) -> Dictionary:
	return _done(session.keep_layout(called), "keep_layout", [called])


func forge_weapon(kind: String, heat: float) -> Dictionary:
	return _done(session.forge_weapon(kind, heat), "forge_weapon", [kind, heat])


func equip(id: String, armory_index: int) -> Dictionary:
	return _done(session.equip(id, armory_index), "equip", [id, armory_index])


func repair(id: String) -> Dictionary:
	return _done(session.repair(id), "repair", [id])


func treat(id: String, method: String) -> Dictionary:
	return _done(session.treat(id, method), "treat", [id, method])


func synthesize(host_id: String, fodder_ids: Array[String]) -> Dictionary:
	return _done(session.synthesize(host_id, fodder_ids), "synthesize", [host_id, fodder_ids])


func commit_synthesis(host_id: String, fodder_id: String) -> Dictionary:
	return _done(session.commit_synthesis(host_id, fodder_id), "commit_synthesis", [host_id, fodder_id])


func start_promotion(id: String, with: String = "") -> Dictionary:
	return _done(session.start_promotion(id, with), "start_promotion", [id, with])


func face_room(room: int, found: bool) -> Dictionary:
	return _done(session.face_room(room, found), "face_room", [room, found])


func speak_in_chamber(word: String) -> Dictionary:
	return _done(session.speak_in_chamber(word), "speak_in_chamber", [word])


func conclude_promotion() -> Dictionary:
	return _done(session.conclude_promotion(), "conclude_promotion", [])


func choose_road(id: String, road: String) -> Dictionary:
	return _done(session.choose_road(id, road), "choose_road", [id, road])


func ask_to_teach(id: String) -> Dictionary:
	return _done(session.ask_to_teach(id), "ask_to_teach", [id])


func ask_back(id: String) -> Dictionary:
	return _done(session.ask_back(id), "ask_back", [id])


func duel(a: String, b: String) -> Dictionary:
	return _done(session.duel(a, b), "duel", [a, b])


func start_expedition(floor_num: int, squad: Array[String], leader_id: String, plan: Dictionary = {}, second: Array[String] = [], mission: String = "", stair: bool = false, hard: bool = false) -> Dictionary:
	_bank = 0.0
	return _done(session.start_expedition(floor_num, squad, leader_id, plan, second, mission, stair, hard), "start_expedition", [floor_num, squad, leader_id, plan, second, mission, stair, hard])


## The week is asked of the clock here and checked by the gate against the clock there.
func close_house() -> Dictionary:
	return _done(session.close_house(), "close_house", [])


func start_weekly(week: int = Weekly.number(Time.get_unix_time_from_system())) -> Dictionary:
	_bank = 0.0
	return _done(session.start_weekly(week), "start_weekly", [week])


func issue_tactical_arrow(from: Vector2, to: Vector2, part: String = "") -> Dictionary:
	return _order(session.issue_tactical_arrow.bind(from, to, part))


func shift_formation(to: String) -> Dictionary:
	return _order(session.shift_formation.bind(to))


func send_reserve() -> Dictionary:
	return _order(session.send_reserve)


func make_camp() -> Dictionary:
	return _order(session.make_camp)


func leave_here(kind: String) -> Dictionary:
	return _order(session.leave_here.bind(kind))


func answer_band(way: String) -> Dictionary:
	return _order(session.answer_band.bind(way))


func answer_duel(word: String) -> Dictionary:
	return _order(session.answer_duel.bind(word))


func use_ground(i: int) -> Dictionary:
	return _order(session.use_ground.bind(i))


func shout_word(id: String, bluff: bool = false) -> Dictionary:
	return _order(session.shout_word.bind(id, bluff))


func salin_switch(what: String, to: bool) -> Dictionary:
	return _done(session.salin_switch(what, to), "salin_switch", [what, to])


func name_moment(i: int, word: String) -> Dictionary:
	return _done(session.name_moment(i, word), "name_moment", [i, word])


func seat_table(seats: Array[String]) -> Dictionary:
	return _done(session.seat_table(seats), "seat_table", [seats])


func watched_fight(spans: Array[String]) -> Dictionary:
	return _done(session.watched_fight(spans), "watched_fight", [spans])


func swear_oath(id: String) -> Dictionary:
	return _done(session.swear_oath(id), "swear_oath", [id])


## The TEST build has Salin, the normal game does not. --salin does the same on a computer.
func _salin_for_testers() -> void:
	if session != null and session.raid == null and session.salin.is_empty() and (OS.has_feature("devicetest") or OS.get_cmdline_user_args().has("--salin")):
		salin_switch("all", true)
		salin_switch("theft", true)


func answer_surprise(i: int) -> Dictionary:
	return _order(session.answer_surprise.bind(i))


func choose_way_back(i: int) -> Dictionary:
	return _order(session.choose_way_back.bind(i))


func give_command(on: bool) -> Dictionary:
	return _order(session.give_command.bind(on))


func hold_back(on: bool) -> Dictionary:
	return _order(session.hold_back.bind(on))


func point_way(at: Vector2) -> Dictionary:
	return _order(session.point_way.bind(at))


func rally_flare(at: Vector2) -> Dictionary:
	return _order(session.rally_flare.bind(at))


func emergency_evacuate() -> Dictionary:
	return _order(session.emergency_evacuate)


func go_on() -> Dictionary:
	_bank = 0.0
	return _done(session.go_on(), "go_on", [])


func turn_back() -> Dictionary:
	return _done(session.turn_back(), "turn_back", [])


func finish_expedition() -> Dictionary:
	return _done(session.finish_expedition(), "finish_expedition", [])


func resolve_decision(choice_id: String) -> Dictionary:
	return _done(session.resolve_decision(choice_id), "resolve_decision", [choice_id])


func enshrine_from_armory(index: int) -> Dictionary:
	return _done(session.enshrine_from_armory(index), "enshrine_from_armory", [index])


func give_gift(hero_id: String, gift_id: String) -> Dictionary:
	return _done(session.give_gift(hero_id, gift_id), "give_gift", [hero_id, gift_id])


func compose_stone() -> Dictionary:
	return _done(session.compose_stone(), "compose_stone", [])


func craft_item(id: String) -> Dictionary:
	return _done(session.craft_item(id), "craft_item", [id])


func use_item(hero_id: String, item_id: String) -> Dictionary:
	return _done(session.use_item(hero_id, item_id), "use_item", [hero_id, item_id])


func start_dig(id: String) -> Dictionary:
	return _done(session.start_dig(id), "start_dig", [id])


func take_land(way: int) -> Dictionary:
	return _done(session.take_land(way), "take_land", [way])


func use_land(which: int, use: String) -> Dictionary:
	return _done(session.use_land(which, use), "use_land", [which, use])


func restore_ward(ward: int) -> Dictionary:
	return _done(session.restore_ward(ward), "restore_ward", [ward])


func use_ruin(id: String, hero_id: String = "") -> Dictionary:
	return _done(session.use_ruin(id, hero_id), "use_ruin", [id, hero_id])


func seek_engraving(hero_id: String, depth: String) -> Dictionary:
	return _done(session.seek_engraving(hero_id, depth), "seek_engraving", [hero_id, depth])


func follow(hero_id: String) -> Dictionary:
	return _done(session.follow(hero_id), "follow", [hero_id])


func assign_terrace(hero_id: String, terrace: int) -> Dictionary:
	return _done(session.assign_terrace(hero_id, terrace), "assign_terrace", [hero_id, terrace])


func spar(a: String, b: String) -> Dictionary:
	return _done(session.spar(a, b), "spar", [a, b])


## Only on a device of its own: a server counts a fight from its first step, and this one begins in the middle.
func fight_from(ticks: int) -> Dictionary:
	if link != null:
		return GameSession.no("Not while you play on a server")
	_bank = 0.0
	return _done(session.fight_from(ticks), "fight_from", [ticks])


func start_mock(floor_num: int, squad: Array[String], leader_id: String, plan: Dictionary = {}, side: String = "heroes") -> Dictionary:
	_bank = 0.0
	return _done(session.start_mock(floor_num, squad, leader_id, plan, side), "start_mock", [floor_num, squad, leader_id, plan, side])


func buy_in_raid(item_id: String, at: Vector2) -> Dictionary:
	return _order(session.buy_in_raid.bind(item_id, at), false)


func sell_stones(count: int = 1) -> Dictionary:
	return _done(session.sell_stones(count), "sell_stones", [count])


func turn_decree(id: String) -> Dictionary:
	return _done(session.turn_decree(id), "turn_decree", [id])


## An empty id takes the job away from whoever has it.
func appoint(office: String, id: String) -> Dictionary:
	return _done(session.appoint(office, id), "appoint", [office, id])


func wear(id: String, index: int) -> Dictionary:
	return _done(session.wear(id, index), "wear", [id, index])


func hear(code: String) -> Dictionary:
	return _done(session.hear(code), "hear", [code])


func restyle(id: String, dna: String) -> Dictionary:
	return _done(session.restyle(id, dna), "restyle", [id, dna])


func dress_up(id: String, code: String) -> Dictionary:
	return _done(session.dress_up(id, code), "dress_up", [id, code])


func keep_outfit(code: String) -> Dictionary:
	return _done(session.keep_outfit(code), "keep_outfit", [code])


func drop_outfit(number: int) -> Dictionary:
	return _done(session.drop_outfit(number), "drop_outfit", [number])


func set_overtime(id: String, on: bool) -> Dictionary:
	return _done(session.set_overtime(id, on), "set_overtime", [id, on])


func set_guarded(id: String, on: bool) -> Dictionary:
	return _done(session.set_guarded(id, on), "set_guarded", [id, on])


func answer_proposal(id: String, yes: bool) -> Dictionary:
	return _done(session.answer_proposal(id, yes), "answer_proposal", [id, yes])


func dispatch_trainee(id: String) -> Dictionary:
	return _done(session.dispatch_trainee(id), "dispatch_trainee", [id])


func wait_until_dawn() -> Dictionary:
	return _done(session.wait_until_dawn(), "wait_until_dawn", [])


func ask_about(deed_id: int, id: String) -> Dictionary:
	return _done(session.ask_about(deed_id, id), "ask_about", [deed_id, id])


func set_right(deed_id: int, id: String, piece: String) -> Dictionary:
	return _done(session.set_right(deed_id, id, piece), "set_right", [deed_id, id, piece])


func ask_school(lost_id: String, id: String) -> Dictionary:
	return _done(session.ask_school(lost_id, id), "ask_school", [lost_id, id])


func try_school(lost_id: String, id: String, when: String, then: String) -> Dictionary:
	return _done(session.try_school(lost_id, id, when, then), "try_school", [lost_id, id, when, then])


func send_food(side: String) -> Dictionary:
	return _done(session.send_food(side), "send_food", [side])


func steer(land: int) -> Dictionary:
	return _done(session.steer(land), "steer", [land])


func market_buy(good: String, n: int) -> Dictionary:
	return _done(session.market_buy(good, n), "market_buy", [good, n])


func market_sell(good: String, n: int) -> Dictionary:
	return _done(session.market_sell(good, n), "market_sell", [good, n])


func enter_test_room(people: Array[String]) -> Dictionary:
	return _done(session.enter_test_room(people), "enter_test_room", [people])


func ask_not_to_swear(id: String) -> Dictionary:
	return _done(session.ask_not_to_swear(id), "ask_not_to_swear", [id])


func speak_for(dead: String, who: String) -> Dictionary:
	return _done(session.speak_for(dead, who), "speak_for", [dead, who])


func say_goodbye(id: String) -> Dictionary:
	return _done(session.say_goodbye(id), "say_goodbye", [id])


func read_diary(id: String) -> Dictionary:
	return _done(session.read_diary(id), "read_diary", [id])


func answer_question(id: String, n: int) -> Dictionary:
	return _done(session.answer_question(id, n), "answer_question", [id, n])


func strike_name(dead: String) -> Dictionary:
	return _done(session.strike_name(dead), "strike_name", [dead])


func name_place(dead: String, place: String) -> Dictionary:
	return _done(session.name_place(dead, place), "name_place", [dead, place])


func hold_funeral(kind: String) -> Dictionary:
	return _done(session.hold_funeral(kind), "hold_funeral", [kind])


func clear_report() -> void:
	session.report = {}
	if link != null:
		link.command("clear_report", [])
	commit()
