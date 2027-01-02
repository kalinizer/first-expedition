extends TestCase
## The server that owns the account, and everything that can go wrong between it and a device. The server and the devices of
## these checks live in one process and talk over a real line on this computer.

const WAIT: int = 20000
const NONE: String = "0000000000000000"       # no part of an hour, see CommandGate.exact()
const FAST: float = 100000.0              # these devices play a fight in a second, which no real one does

var folder: String
var server: GameServer
var port: int = 0
var _heard: Array[Dictionary] = []


func title() -> String:
	return "Server: one account, checked fights, and a line that can be cut"


## A device: what the client does, without the client.
class Device extends RefCounted:
	var link: ServerLink = ServerLink.new()
	var said: String = ""

	func _init() -> void:
		link.refused.connect(func(why: String) -> void: said = why)

	func s() -> GameSession:
		return link.session

	func act(what: String, args: Array = []) -> Dictionary:
		var r: Dictionary = GameSession.OK
		match what:
			"clear_report":
				s().report = {}
			"live":
				for i: int in int(args[0]):
					s().advance_hour()
			_:
				r = s().callv(what, args)
		if r["ok"]:
			link.command(what, args)
		return r

	## So many ticks of the fight, told to the server the way GameState does it.
	func fight(ticks: int, orders: bool = true) -> void:
		var sim: CombatSimulator = s().raid
		var until: int = sim.ticks + ticks
		while sim.outcome == "" and sim.ticks < until:
			if orders:
				_order(sim)
			var dead: int = sim.drops.size()
			sim.tick()
			if sim.outcome != "" or sim.drops.size() != dead or sim.ticks % 20 == 0:
				link.fight()

	func _order(sim: CombatSimulator) -> void:
		var at: Vector2 = sim.bp.size * Vector2(0.313, 0.517)
		var given: int = s().orders.size()
		match sim.ticks % 300:
			40:
				s().begin_aim()
			52:
				s().stop_slow()
				s().issue_tactical_arrow(at, sim.bp.size * Vector2(0.55, 0.37))
			130:
				s().rally_flare(at)
			170:
				s().start_slow()
			185:
				s().buy_in_raid("nerve_draught", at)
				s().stop_slow()
		if s().orders.size() != given:
			link.fight()


func run() -> void:
	folder = "user://x_server_%d" % OS.get_process_id()
	_wipe(folder)
	server = _new_server()
	_replay()
	_other_stair()
	_called_in()
	_trip()
	_no_connection()
	_a_day()
	_two_devices()
	_remembering()
	_codes()
	_nonsense()
	_stale()
	_every_command()
	_tampered()
	_cut_line()
	_all_of_it_lost()
	_slow_to_the_end()
	_abandoned()
	_killed()
	_damaged()
	_news()
	_the_client()
	server.stop()
	_wipe(folder)
	finished = true


# ------------------------------------------------------------------ helpers

func _new_server(at: int = 0) -> GameServer:
	var g: GameServer = GameServer.new(folder)
	g.say = func(_text: String) -> void: pass
	g.talk = FAST
	same(g.start(at), OK, "the server listens")
	port = g.port()
	return g


func _address() -> String:
	return "127.0.0.1:%d" % port


func _wipe(at: String) -> void:
	for d: String in DirAccess.get_directories_at(at) if DirAccess.dir_exists_absolute(at) else PackedStringArray():
		_wipe(at.path_join(d))
	for f: String in DirAccess.get_files_at(at) if DirAccess.dir_exists_absolute(at) else PackedStringArray():
		DirAccess.remove_absolute(at.path_join(f))
	if DirAccess.dir_exists_absolute(at):
		DirAccess.remove_absolute(at)


## Lets everybody talk until something is true.
func _until(done: Callable, devices: Array, longest: int = WAIT) -> bool:
	var end: int = Time.get_ticks_msec() + longest
	while Time.get_ticks_msec() < end:
		if server != null:
			server.poll()
		for d: Device in devices:
			d.link.poll()
		if done.call():
			return true
		OS.delay_msec(1)
	return false


func _pause(ms: int) -> void:
	_until(func() -> bool: return false, [], ms)


func _put_down() -> void:
	_until(func() -> bool: return server.accounts.is_empty(), [])


func _settle(d: Device) -> bool:
	return _until(func() -> bool: return d.link.state == ServerLink.OVER or d.link.waiting() == 0 and not d.link.held(), [d]) and d.link.state == ServerLink.PLAYING


func _join(code: String = "", difficulty: String = "Standard") -> Device:
	var d: Device = Device.new()
	if code == "":
		d.link.open_new(_address(), difficulty)
	else:
		d.link.open_with(_address(), code)
	_until(func() -> bool: return d.link.state == ServerLink.PLAYING or d.said != "", [d])
	return d


func _seat(d: Device) -> GameServer.Seat:
	return server.accounts.get(AccountStore.clean(d.link.code).left(AccountStore.ID))


## The server's own copy and the device's are the same account.
func _agree(d: Device, what: String) -> void:
	var fine: bool = _settle(d)
	var a: GameServer.Seat = _seat(d)
	check(fine and a != null and Wire.digest(a.session) == Wire.digest(d.s()) and int(a.record["n"]) == d.link.number, what, d.link.why)


## Changes both sides by hand, and what the server has on the disk: these checks are about the line, not about earning.
func _both(d: Device, change: Callable) -> void:
	_settle(d)
	change.call(d.s())
	change.call(_seat(d).session)
	_seat(d).record["state"] = _seat(d).session.to_dict()
	server._save(_seat(d))


func _gift(d: Device) -> void:
	_both(d, func(s: GameSession) -> void:
		s.citadel.gold = 60000
		s.citadel.gems = 5000
		s.citadel.scrap = 500)


func _ready_to_fight(floor_num: int = 1) -> Device:
	var d: Device = _join()
	_gift(d)
	for i: int in 5:
		d.act("summon", ["normal"])
	_both(d, func(s: GameSession) -> void:
		calm(s)
		s.floors_cleared = floor_num - 1)
	var r: Dictionary = d.act("start_expedition", [floor_num, ids(d.s()), d.s().heroes[0].hero_id, {}, [] as Array[String], "", false, false])
	check(r["ok"], "a squad leaves", r["reason"])
	return d


# ------------------------------------------------------------------ the fight again

func _replay() -> void:
	for at: Array in [[4711, 1], [202, 2], [303, 3]]:
		var s: GameSession = raid(at[0], at[1])
		s.citadel.gems = 1000
		var before: Dictionary = s.to_dict()
		var d: Device = Device.new()
		d.link.session = s                   # not connected: only the orders matter here
		d.fight(FightRecord.LONGEST)
		check(s.raid.outcome != "" and s.orders.size() > 4, "seed %d, Floor %d: fought to the end with %d orders" % [at[0], at[1], s.orders.size()])
		var there: Array = JSON.parse_string(JSON.stringify(s.orders, "", true, true))       # the way they travel
		same(CommandGate.orders_problem(there, 0, s.raid.ticks), "", "its record is one a server takes")
		var again: GameSession = GameSession.from_dict(before)
		FightRecord.play(again, there, 0, s.raid.ticks)
		same(again.raid.ticks, s.raid.ticks, "fought again from its orders it ends on the same tick")
		check(var_to_bytes(again.raid.to_dict()) == var_to_bytes(s.raid.to_dict()), "with the same last number")
		s.finish_expedition()
		again.finish_expedition()
		same(Wire.digest(again), Wire.digest(s), "and the account is the same afterwards")
		var other: GameSession = GameSession.from_dict(before)
		var bent: Array = there.duplicate(true)
		bent.remove_at(0)
		FightRecord.play(other, bent, 0, FightRecord.LONGEST)
		other.finish_expedition()
		check(Wire.digest(other) != Wire.digest(s), "one order fewer is another fight")


## Two squads at once: the second one has a fight of its own inside the first, and the server has to fight both.
func _other_stair() -> void:
	var d: Device = _join()
	_gift(d)
	_both(d, func(s: GameSession) -> void:
		s.floors_cleared = 6
		s.citadel.levels["barracks"] = 4
		for i: int in 10:
			s.summon("normal")
		for h: HeroData in s.heroes:
			raise_to(h, 20)
		s.bonds.ties.clear()
		calm(s))
	var s: GameSession = d.s()
	var all: Array[String] = ids(s, 10)
	var r: Dictionary = d.act("start_expedition", [s.floors_cleared + 1, all.slice(0, 5), all[0], {}, all.slice(5), "", true, false])
	check(r["ok"] and s.raid != null and s.raid.front != null, "two squads leave over the line", r["reason"])
	if r["ok"]:
		d.fight(FightRecord.LONGEST)
		d.act("finish_expedition")
		_agree(d, "both fights end the same on both sides")
	d.link.close()


## Up one floor more over the line: the second fight is the same on both sides too.
func _trip() -> void:
	var d: Device = _join()
	_gift(d)
	_both(d, func(s: GameSession) -> void:
		for i: int in 5:
			s.summon("normal")
		for h: HeroData in s.heroes:
			raise_to(h, 20)
		s.bonds.ties.clear()
		calm(s))
	var s: GameSession = d.s()
	check(d.act("start_expedition", [1, ids(s), s.heroes[0].hero_id, {}, [] as Array[String], "", false, false])["ok"], "a squad leaves for Floor 1")
	d.fight(FightRecord.LONGEST, false)
	d.act("finish_expedition")
	var r: Dictionary = d.act("go_on")
	check(r["ok"] and s.raid != null and s.raid.bp.floor_number == 2, "and goes up to Floor 2", r["reason"])
	if r["ok"]:
		d.fight(FightRecord.LONGEST, false)
		d.act("finish_expedition")
		_agree(d, "both sides saw the second floor the same")
	d.link.close()


func _called_in() -> void:
	var d: Device = _join()
	_gift(d)
	_both(d, func(s: GameSession) -> void:
		s.floors_cleared = 2
		s.citadel.levels["barracks"] = 4
		for i: int in 8:
			s.summon("normal")
		for h: HeroData in s.heroes:
			raise_to(h, 20)
		s.bonds.ties.clear()
		calm(s))
	var s: GameSession = d.s()
	var all: Array[String] = ids(s, 8)
	check(d.act("start_expedition", [s.floors_cleared + 1, all.slice(0, 5), all[0], {}, all.slice(5), "", false, false])["ok"], "eight leave, three of them for the portal")
	_both(d, func(x: GameSession) -> void:
		x.raid._kill_hero(x.raid.living(0)[1], "a test"))
	while s.raid.outcome == "" and s.raid.ticks < FightRecord.LONGEST:
		d.fight(20, false)
		if s.raid.outcome == "" and (s.send_reserve()["ok"] or s.raid.ticks > 200 and not Mercy.on(s.raid) and s.hold_back(true)["ok"]):
			d.link.fight()
	var what: Array = s.orders.map(func(o: Array) -> String: return o[1])
	check(what.has("reserve") and what.has("hold"), "somebody was sent in, and the squad was told to hold back")
	d.act("finish_expedition")
	_agree(d, "and the server saw the same fight")
	check(d.act("set_guarded", [s.heroes[0].hero_id, true])["ok"], "somebody is kept from the Pad")
	_agree(d, "on both sides")
	d.link.close()


# ------------------------------------------------------------------ the line

func _no_connection() -> void:
	var d: Device = Device.new()
	d.link.open_new("127.0.0.1:1", "Standard")
	_until(func() -> bool: return d.said != "", [d])
	same(d.said, "The server cannot be reached.", "nobody there: it says so")
	check(d.s() == null and d.link.state == ServerLink.IDLE, "and there is no account to play")
	for bad: String in ["", "nonsense:x", "1:2:3", "127.0.0.1:99999", "example.com:47800", "192.168.0.10"]:
		var e: Device = Device.new()
		e.link.open_new(bad, "Standard")
		check(e.said != "" and e.link.state == ServerLink.IDLE, "\"%s\" is not dialled" % bad)


func _a_day() -> void:
	var d: Device = _join("", "")
	check(d.link.state == ServerLink.PLAYING and d.link.fresh, "a new account", d.said)
	same(AccountStore.clean(d.link.code).length(), 24, "with a transfer code")
	check(d.s().rank_hidden, "whose difficulty the world decided")
	_agree(d, "both sides have it")
	_gift(d)
	for i: int in 6:
		check(d.act("summon", ["normal"])["ok"], "somebody is summoned")
	d.act("order_everyone", ["train", ""])
	d.act("fill_posts")
	d.act("wait_until_dawn")
	d.act("live", [1])
	_agree(d, "a day later they still agree")
	var people: int = d.s().heroes.size()
	var hours: int = d.s().clock.hours
	d.link.close()
	_put_down()
	check(server.accounts.is_empty(), "an account nobody plays is put down")
	server.clock = func() -> float: return Time.get_unix_time_from_system() + 7200.0
	var again: Device = _join(d.link.code)
	server.clock = Time.get_unix_time_from_system
	same(again.s().heroes.size(), people, "with the code everybody is there again")
	check(again.link.away_hours in [6, 7] and again.s().clock.hours == hours + again.link.away_hours, "two hours away are six down there", str(again.link.away_hours))
	_agree(again, "and both sides agree")
	again.act("live", [29])
	_until(func() -> bool: return again.link.state == ServerLink.OVER, [again])
	same(again.link.state, ServerLink.OVER, "nobody lives a day in a second")


## What is done for the dead goes over the line like any other command.
func _remembering() -> void:
	var d: Device = _join()
	_gift(d)
	for i: int in 3:
		d.act("summon", ["normal"])
	_both(d, func(g: GameSession) -> void:
		var dead: HeroData = g.heroes[2]
		g.memorial.record_death(dead, "Ashfall", g.clock.day(), "a goblin", 2, {"struck": false})
		g.heroes.erase(dead)
		Witness.death(g, dead.hero_id, dead.given_name(), "goblin", 2, "", [g.heroes[0].hero_id], [g.heroes[1].hero_id]))
	var id: String = d.s().memorial.fallen.back()["id"]
	check(d.act("speak_for", [id, d.s().heroes[0].hero_id])["ok"], "somebody speaks for the dead")
	check(d.act("strike_name", [id])["ok"], "and the name is struck")
	check(d.act("name_place", [id, "yard"])["ok"], "and a place is named after them")
	_both(d, func(g: GameSession) -> void:
		g.heroes[0].selves = {"ask": "sleep", "unread": true, "diary": [{"day": 1, "lines": ["a", "b", "c"]}]})
	_both(d, func(g: GameSession) -> void: g.heroes[0].selves["ill"] = {"kind": "fever", "until": 999})
	check(d.act("say_goodbye", [d.s().heroes[0].hero_id])["ok"], "somebody sits with the sick")
	check(d.act("read_diary", [d.s().heroes[0].hero_id])["ok"], "a diary is read")
	check(d.act("answer_question", [d.s().heroes[0].hero_id, 1])["ok"], "and a question answered")
	_agree(d, "both sides have it the same")
	d.link.close()


func _two_devices() -> void:
	var a: Device = _join()
	_gift(a)
	a.act("summon", ["normal"])
	_settle(a)
	var b: Device = _join(a.link.code)
	_until(func() -> bool: return a.link.state == ServerLink.OVER, [a, b])
	same(a.link.why, ServerLink.WORDS["elsewhere"], "the first device hears that a second one has the account")
	same(b.s().heroes.size(), 1, "the second has what the first did")
	b.act("summon", ["normal"])
	_agree(b, "and plays on")
	# The first one is out of reach when it happens, and comes back with a command of its own
	b.link._wire.peer.disconnect_from_host()
	b.link.poll()
	same(b.link.state, ServerLink.LOST, "a cut line is noticed")
	check(b.link.held(), "and the game waits")
	b.act("summon", ["normal"])
	var e: Device = _join(b.link.code)
	e.act("summon", ["normal"])
	_settle(e)
	var people: int = _seat(e).session.heroes.size()
	_until(func() -> bool: return b.link.state == ServerLink.OVER, [b, e])
	same(b.link.why, ServerLink.WORDS["moved"], "whoever was away meanwhile is told so")
	same(_seat(e).session.heroes.size(), people, "and overwrites nothing")
	_agree(e, "the one that has the account still has it")
	e.link.close()


func _codes() -> void:
	var a: Device = _join()
	var real: String = a.link.code
	a.link.close()
	_put_down()
	var last: String = "Z" if real[-1] != "Z" else "Y"
	for bad: String in [real.left(-1) + last, "0000-0000-0000-0000-0000-0000", "../../etc/passwd", "'; drop", "x".repeat(500)]:
		same(_join(bad).said, ServerLink.WORDS["code"], "a wrong code opens nothing")
	var soft: Device = _join(real.to_lower().replace("-", " "))
	same(soft.link.state, ServerLink.PLAYING, "small letters and spaces are the same code")
	soft.link.close()
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(server.store.path(real.replace("-", "").left(8)))
	check(not raw.is_empty() and not raw.hex_encode().contains(real.replace("-", "").substr(8).to_utf8_buffer().hex_encode()), "the secret half of the code is not on the disk")
	var w: Wire = _plain()
	w.send(_hello())
	for i: int in 5:
		w.send({"t": "enter", "code": "0000-0000-0000-0000-0000-000%d" % i})
	check(_last(w).get("t") == "bye" and w.broken != "", "after five wrong ones the line is closed")
	for change: Array in [["app", Wire.app() - 1, "app", "an old app is asked to update"], ["rules", "0", "rules", "and one with other numbers"], ["v", 99, "app", "and one that talks differently"]]:
		var other: Wire = _plain()
		var old: Dictionary = _hello()
		old[change[0]] = change[1]
		other.send(old)
		same(_last(other).get("why"), change[2], change[3])


# ------------------------------------------------------------------ a line by hand

func _plain() -> Wire:
	var p: StreamPeerTCP = StreamPeerTCP.new()
	p.connect_to_host("127.0.0.1", port)
	var w: Wire = Wire.new(p, Wire.DOWN)
	_until(func() -> bool:
		p.poll()
		return p.get_status() != StreamPeerTCP.STATUS_CONNECTING, [])
	return w


func _hello() -> Dictionary:
	return {"t": "hello", "v": Wire.PROTOCOL, "app": Wire.app(), "rules": Wire.rules(), "news": 0}


## Everything it answers until nothing more comes. The last of it.
func _last(w: Wire) -> Dictionary:
	_heard.clear()
	var quiet: Array[int] = [Time.get_ticks_msec()]
	_until(func() -> bool:
		for m: Dictionary in w.poll():
			_heard.append(m)
			quiet[0] = Time.get_ticks_msec()
		return Time.get_ticks_msec() - quiet[0] > 100, [])
	return _heard[-1] if not _heard.is_empty() else {}


func _last_of(d: Device) -> Dictionary:
	return _last(d.link._wire)


func _framed(b: PackedByteArray) -> PackedByteArray:
	var out: PackedByteArray = []
	out.resize(4)
	out.encode_u32(0, b.size())
	out.append_array(b)
	return out


func _nonsense() -> void:
	var good: Device = _join()
	_gift(good)
	var huge: PackedByteArray = []
	huge.resize(4)
	huge.encode_u32(0, 4000000000)
	for bad: Array in [["a web page asking", "GET / HTTP/1.1\r\nHost: x\r\n\r\n".to_utf8_buffer()], ["four thousand million bytes announced", huge],
		["bytes that are no text", _framed(PackedByteArray([0, 255, 254, 1, 2, 3]))], ["half a sentence", _framed("{\"t\":".to_utf8_buffer())],
		["a list", _framed("[1,2,3]".to_utf8_buffer())], ["sixty thousand brackets", _framed("[".repeat(60000).to_utf8_buffer())],
		["an empty message", _framed(PackedByteArray())]]:
		var w: Wire = _plain()
		w.peer.put_data(bad[1])
		_last(w)
		check(w.broken != "", "%s: the line is closed" % bad[0])
	var before: Wire = _plain()
	before.send({"t": "do", "id": "a", "n": 1, "c": "summon", "a": ["normal"], "carry": NONE})
	same(_last(before).get("why"), "hello", "nothing goes before the greeting")
	var nobody: Wire = _plain()
	nobody.send(_hello())
	nobody.send({"t": "do", "id": "a", "n": 1, "c": "summon", "a": ["normal"], "carry": NONE})
	same(_last(nobody).get("why"), "unknown", "and nothing without an account")
	# A device with an account that says strange things
	var n: int = good.link.number
	var was: String = Wire.digest(_seat(good).session)
	var number: int = 0
	for bad: Array in [["to_dict", []], ["_remove", [""]], ["queue_free", []], ["set", ["root", 1]], ["summon", []], ["summon", ["normal", "normal"]], ["summon", [7]], ["summon", [null]],
		["summon", ["x".repeat(4000)]], ["summon", ["nor\nmal"]], ["equip", ["a", -1]], ["equip", ["a", 1.5]], ["equip", ["a", 1e300]], ["forge_weapon", ["sword", "hot"]], ["forge_weapon", ["sword", 0.5]], ["forge_weapon", ["sword", CommandGate.exact(2.0)]], ["forge_weapon", ["sword", CommandGate.exact(NAN)]], ["forge_weapon", ["spoon", NONE]],
		["start_expedition", [1, "everybody", "", {}, [], "", false, false]], ["start_expedition", [1, ["a", "b", "c", "d", "e", "f"], "", {}, [], "", false, false]], ["start_expedition", [1, ["a"], "", {"formation": "snake", "groups": [], "aggro": {}}, [], "", false, false]],
		["start_expedition", [1, ["a"], "", {"formation": "loose", "groups": [{"heroes": ["a"], "ambush": 1, "path": []}], "aggro": {}}, [], "", false, false]],
		["start_expedition", [1, ["a"], "", {"formation": "loose", "groups": [{"heroes": ["a"], "ambush": true, "path": [[1]]}], "aggro": {}}, [], "", false, false]],
		["restyle", ["a", "b"]], [7, []], [null, null], ["live", [0]], ["finish_expedition", []]]:
		number += 1
		good.link._wire.send({"t": "do", "id": "odd-%d" % number, "n": n, "c": bad[0], "a": bad[1], "carry": NONE})
	_last_of(good)
	var refused: int = _heard.filter(func(m: Dictionary) -> bool: return m.get("t") == "did" and m.get("ok") == false and str(m.get("why")) != "").size()
	same(refused, number, "every command that does not exist or does not fit is refused, with a reason")
	same(Wire.digest(_seat(good).session), was, "and nothing has changed")
	good.link._wire.send({"t": "do", "id": "../x", "n": n, "c": "summon", "a": ["normal"], "carry": NONE})
	same(_last_of(good).get("why"), "unknown", "a command with an impossible id ends the line")
	server.talk = 30.0
	var loud: Device = _join()
	for i: int in 200:
		loud.link._wire.send({"t": "here"})
	same(_last_of(loud).get("why"), "busy", "so does talking without end")
	server.talk = FAST
	var many: Array[Wire] = []
	for i: int in GameServer.LINES + 6:
		many.append(_plain())
	_pause(60)
	check(server._lines.size() <= GameServer.LINES, "at most %d lines are open at once" % GameServer.LINES)
	for w: Wire in many:
		w.close()
	_until(func() -> bool: return server._lines.is_empty(), [])
	check(server._lines.is_empty(), "and closed ones are forgotten")


func _stale() -> void:
	var d: Device = _join()
	_gift(d)
	d.act("summon", ["normal"])
	_settle(d)
	var n: int = d.link.number
	var i: int = 0
	for odd: Variant in [n - 1, n + 1, 0, -5, "x", null]:
		i += 1
		d.link._wire.send({"t": "do", "id": "old-%d" % i, "n": odd, "c": "summon", "a": ["normal"], "carry": NONE})
		same(_last_of(d).get("why"), "stale", "a command given on state %s is refused" % str(odd))
	same(_seat(d).session.heroes.size(), 1, "and summons nobody")
	d.link._wire.send({"t": "do", "id": "once", "n": n, "c": "summon", "a": ["normal"], "carry": NONE})
	var first: Dictionary = _last_of(d)
	d.link._wire.send({"t": "do", "id": "once", "n": n, "c": "summon", "a": ["normal"], "carry": NONE})
	same(_last_of(d), first, "the same command sent twice gets the same answer")
	same(_seat(d).session.heroes.size(), 2, "and is done once")
	d.link.close()


## What a word in a command can sensibly be, besides somebody's id.
const WORDS: Dictionary = {
	"undo": [],
	"greet": [],
	"salin_switch": ["all", "theft", "word"], "move_inside": ["mess", "barracks", "smithy", "table0", "bed3", "barrel", "all"], "use_land": ["field", "graves", "jetty", "lookout", "open"], "swear_oath": ["account:0"],
	"send_food": ["s0", "s1", "s2"], "fit_camp": ["fence", "beds", "kettle", "bell"],
	"summon": ["normal", "advanced"], "assign_hero_to_station": ["yard", "mess", "smithy", "infirmary", "workshop", "altar", "tactics", "arena", "barracks", "dig"], "order_everyone": ["train", "rest", "", "tired"],
	"dress_building": ["all", "barracks", "mess", "walls", "roof", "colour", "", "slate", "lime", "ochre", "woad"], "upgrade_facility": ["workshop", "altar", "quarters", "arena", "tactics", "gifts", "mess", "smithy", "yard", "barracks"], "treat": ["tonic", "brace"],
	"choose_road": ["wall", "edge", "line", "point", "hunt", "near", "pyre", "lantern"], "give_gift": ["honey_cakes", "whetstone", "ink_and_paper", "good_boots"],
	"craft_item": ["hunting_bow", "shield_set", "barricade", "calming_potion", "healing_potion"], "use_item": ["calming_potion", "healing_potion"],
	"start_dig": ["bloodline_altar", "lost_forge", "stasis_crypt"], "use_ruin": ["bloodline_altar", "lost_forge", "stasis_crypt"], "seek_engraving": ["shallow", "deep", "first"],
	"turn_decree": ["strict_rationing", "no_synthesis", "night_watch", "hard_hand", "fines"], "appoint": ["second", "stores", "yard"],
}


## One building a few metres from where it was. Often enough it cannot stand there.
func _some_layout(s: GameSession, rng: DeterministicStream) -> Dictionary:
	var keys: Array[String] = Layout.movable(s.citadel)
	if keys.is_empty():
		return {}
	var key: String = rng.pick(keys)
	return Layout.put(s.citadel, s.citadel.laid, key, (Layout.spot(s.citadel.plan(), key)["at"] as Vector2) + Vector2(rng.range_f(-4.0, 4.0), rng.range_f(-4.0, 4.0)), 0.1)["laid"]


## Every command in the list, with things it may be given and things it should not be. No rule may stumble over any, a no must
## change nothing, and whenever the answer is yes both sides have to come to the same.
func _every_command() -> void:
	var rng: DeterministicStream = DeterministicStream.new(20261230)
	var d: Device = _join()
	_gift(d)
	for i: int in 8:
		d.act("summon", ["normal"])
	var yes: Dictionary = {}
	var kept: Array[String] = []
	var tried: int = 0
	var seldom: Array[String] = ["start_expedition", "start_mock", "commit_synthesis", "synthesize", "dismiss", "dispatch_trainee", "start_promotion", "wait_until_dawn", "start_weekly"]
	var round_num: int = -1
	while round_num < 23 or yes.size() < 24 and round_num < 71:       # the accounts are new every time, and some take longer to get to everything
		round_num += 1
		if round_num % 6 == 0:
			_both(d, func(s: GameSession) -> void:
				calm(s)
				s.decision = {}
				s.floors_cleared = 3
				s.citadel.gold = 90000
				s.citadel.gems = 9000
				s.citadel.scrap = 500
				s.citadel.stones = 40
				s.citadel.rations = 200.0
				for id: String in s.citadel.levels:
					s.citadel.levels[id] = maxi(1, int(s.citadel.levels[id])))
			while d.s().heroes.size() < 6 and d.act("summon", ["normal"])["ok"]:
				pass                           # some have died or were sent away
		for c: String in CommandGate.COMMANDS:
			var s: GameSession = d.s()
			if c in ["live", "come_back"] or c in seldom and round_num % 6 != 5 or s.heroes.is_empty() or d.link.state == ServerLink.OVER:
				continue
			var people: Array = [s.heroes[rng.range_i(0, s.heroes.size() - 1)].hero_id, s.heroes[0].hero_id, s.heroes[-1].hero_id]
			if not s.decision.is_empty() and c == "resolve_decision":
				people = s.decision_choices().map(func(x: Dictionary) -> String: return x["id"])
			var args: Array = []
			for kind: String in CommandGate.COMMANDS[c]:
				match kind:
					"word":
						args.append(rng.pick(["nobody", "", "no such thing", "yard"]) if rng.chance(0.15) else rng.pick(people + (WORDS.get(c, []) as Array)))
					"gear":
						args.append(rng.pick(["sword", "axe", "bow", "staff"] + (Tables.table("heroes")["armours"] as Dictionary).keys()))
					"text":
						args.append("Harrow End")
					"laid":
						args.append(_some_layout(s, rng))
					"garden":
						var at: Vector2 = Vector2(rng.range_f(-15, 15), rng.range_f(0, 30))
						args.append(s.citadel.garden + [Garden.thing(rng.pick(["lamp", "bench"]), 0, [at]), Garden.thing("fence", 0, [at, at + Vector2(2, 1)])].slice(0, rng.range_i(1, 2)))
					"week":
						args.append(Weekly.number(Time.get_unix_time_from_system()))
					"count":
						args.append(rng.range_i(0, 5))
					"share":
						args.append(rng.randf01())
					"flag":
						args.append(rng.chance(0.5))
					"line":
						args.append(rng.pick(["Good morning.", "I promise {a}.", ""]))
					"look":
						args.append(StarLook.text(StarLook.dressed(StarLook.plain(), StarLook.SETS.values()[rng.range_i(0, 4)])) if rng.chance(0.8) else "")
					"people":
						args.append(ids(s, rng.range_i(1, 3) if args.size() < 4 else 0))
					"words":
						args.append(SupperTable.tonight(s) if c == "seat_table" else Array(["%s:0:9" % people[0]], TYPE_STRING, "", null))
					"plan":
						args.append({"formation": "wedge", "aggro": {}, "groups": [{"heroes": ids(s, 1), "ambush": false, "path": [Vector2(3.3, 4.4), Vector2(6.1, 5.7)] as Array[Vector2]}] as Array[Dictionary]} if rng.chance(0.5) else {})
			if c in ["start_expedition", "start_mock"]:
				args[0] = 1
				args[5 if c == "start_expedition" else 4] = "" if c == "start_expedition" else "heroes"
			tried += 1
			var before: String = Wire.digest(s)
			var r: Dictionary = d.act(c, args)
			if r["ok"]:
				yes[c] = int(yes.get(c, 0)) + 1
			elif Wire.digest(s) != before:
				kept.append(c)
			if d.s().raid != null:
				d.fight(FightRecord.LONGEST, false)
				d.act("finish_expedition")
				_settle(d)
			if tried % 60 == 0:
				_agree(d, "after %d commands both sides agree" % tried)
	_agree(d, "after all %d they agree" % tried)
	check(kept.is_empty(), "a no changes nothing", ", ".join(kept))
	check(yes.size() >= 24, "%d kinds of command were taken: %s" % [yes.size(), ", ".join(yes.keys())])
	d.link.close()


# ------------------------------------------------------------------ fights over the line

func _tampered() -> void:
	var d: Device = _ready_to_fight()
	d.fight(FightRecord.LONGEST)
	check(d.s().raid.outcome != "", "the fight is over on the device")
	check(d.act("finish_expedition")["ok"], "and put away")
	_agree(d, "an honest fight ends the same on both sides, with %d orders" % d.s().orders.size())
	d.act("clear_report")
	_agree(d, "and the report is read once")
	d.link.close()
	# Nobody can be hurt on this device
	var cheat: Device = _ready_to_fight(3)
	while cheat.s().raid.outcome == "" and cheat.s().raid.ticks < FightRecord.LONGEST:
		for u: CombatUnit in cheat.s().raid.units:
			if not u.dead:
				u.hp = u.max_hp if u.hero != null else minf(u.hp, 1.0)
		cheat.fight(1, false)
	same(cheat.s().raid.outcome, "clear", "a device that cheats wins its fight")
	cheat.act("finish_expedition")
	_until(func() -> bool: return cheat.link.state == ServerLink.OVER, [cheat])
	same(cheat.link.why, ServerLink.WORDS["other"], "the server had another one")
	var after: Device = _join(cheat.link.code)
	check(after.s().raid == null and after.s().floors_cleared == 2 and after.s().report.get("outcome") != "clear", "and the floor is not cleared", str(after.s().report.get("outcome")))
	after.link.close()
	# Orders nobody could have given
	var odd: Device = _ready_to_fight()
	odd.fight(60, false)
	_settle(odd)
	_last_of(odd)
	var n: int = odd.link.number
	var at: int = odd.s().raid.ticks
	for bad: Array in [[at, 0, [[at - 30, "evac"]], "an order in the past"], [at + 5, 0, [[at + 40, "evac"]], "an order in the future"], [at - 20, 0, [], "time that runs backwards"],
		[at + 100000, 0, [], "an hour at once"], [at, 3, [], "orders that are missing"], [at, 0, [[at, "win"]], "an order that does not exist"], [at, 0, [[at, "flare", "x", 1]], "a place that is none"],
		[at, 0, [[at, "flare", 1e30, 1]], "a place outside the world"], [at, 0, [[at, "arrow", 1, 1]], "half an arrow"], [at, 0, ["evac"], "a word instead of an order"], [at, 0, {"a": 1}, "no list"], ["x", 0, [], "no tick"]]:
		odd.link._wire.send({"t": "fight", "n": n, "from": bad[1], "orders": bad[2], "tick": bad[0]})
		same(_last_of(odd).get("ok"), false, "%s: refused" % bad[3])
	same(_seat(odd).session.raid.ticks, at, "and the fight stands where it stood")
	odd.link._wire.send({"t": "fight", "n": n, "from": 0, "orders": [[at, "evac"], [at, "evac"], [at, "evac"]], "tick": at})
	same(_last_of(odd).get("ok"), true, "somebody may ask for more than can be paid for")
	same(_seat(odd).session.orders.size(), 1, "and gets what can")
	odd.link.close()
	server.grace = 0
	_put_down()
	server.grace = 60000


## The line goes in the middle of everything, and the device comes back to the same seat.
func _cut_line() -> void:
	var d: Device = _ready_to_fight(2)
	d.fight(330)
	d.link._wire.peer.disconnect_from_host()      # without a word
	d.fight(50)
	_until(func() -> bool: return d.link.state == ServerLink.LOST, [d])
	same(d.link.state, ServerLink.LOST, "the line is cut in the middle of a fight")
	_until(func() -> bool: return d.link.state != ServerLink.LOST, [d])
	same(d.link.state, ServerLink.PLAYING, "it comes back by itself")
	d.fight(FightRecord.LONGEST)
	d.act("finish_expedition")
	d.link._wire.peer.disconnect_from_host()      # and once more before the answer is there
	d.link.poll()
	same(d.link.state, ServerLink.LOST, "cut again before the answer is there")
	_agree(d, "the fight counts once, and as it was fought")
	d.act("clear_report")
	_both(d, func(s: GameSession) -> void: s.decision = {})
	_gift(d)
	var people: int = d.s().heroes.size()
	d.act("summon", ["normal"])
	_pause(30)                               # done and answered, but the device has not read it
	d.link._wire.peer.disconnect_from_host()
	d.link._wire._in.clear()
	_agree(d, "a summons whose answer was lost")
	same(_seat(d).session.heroes.size(), people + 1, "brings one person and not two")
	d.link.close()


## Nothing of a long fight arrived before the line went: all of it goes up again, in steps the server takes.
func _all_of_it_lost() -> void:
	for started: bool in [true, false]:       # the server knows the squad left, or not even that
		var d: Device = null
		for i: int in 20:                      # until there is a fight that lasts long enough when nobody says a word
			d = _to_a_long_fight(started)
			var ahead: GameSession = GameSession.from_dict(d.s().to_dict())
			FightRecord.play(ahead, [], 0, FightRecord.LONGEST)
			if ahead.raid.ticks > GameServer.AHEAD + 100:
				break
			d.link.close()
		d.fight(GameServer.AHEAD + 50, false)
		d.s().rally_flare(d.s().raid.bp.size * 0.5)
		d.fight(FightRecord.LONGEST)
		check(not d.s().orders.is_empty() and int(d.s().orders[-1][0]) > GameServer.AHEAD, "with an order later than one message may reach", str(d.s().orders))
		d.act("finish_expedition")
		_agree(d, "all of it was lost on the way, %s: it still counts as it was fought" % ("but for the start" if started else "and the start too"))
		d.link.close()


## The line is cut right after the squad has left, or right before.
func _to_a_long_fight(started: bool) -> Device:
	var d: Device = _join()
	_gift(d)
	for i: int in 5:
		d.act("summon", ["normal"])
	_both(d, func(s: GameSession) -> void:
		calm(s)
		s.floors_cleared = 1)
	if not started:
		d.link._wire.peer.disconnect_from_host()
	check(d.act("start_expedition", [2, ids(d.s()), d.s().heroes[0].hero_id, {}, [] as Array[String], "", false, false])["ok"], "a squad leaves for a long fight")
	if started:
		_settle(d)
		d.link._wire.peer.disconnect_from_host()
	return d


## The last seconds were slow, and the line went before the server heard how it ended.
func _slow_to_the_end() -> void:
	var d: Device = _ready_to_fight()
	d.fight(60)
	_settle(d)
	var ahead: GameSession = GameSession.from_dict(d.s().to_dict())       # when it will be over if nobody says a word
	FightRecord.play(ahead, [], 0, FightRecord.LONGEST)
	d.link._wire.peer.disconnect_from_host()
	d.fight(ahead.raid.ticks - 12 - d.s().raid.ticks, false)
	check(d.s().start_slow(), "time is slowed just before the end")
	d.fight(FightRecord.LONGEST, false)
	check(d.s().raid.outcome != "" and d.s().raid.ctl.slowmo, "and is slow when it is over")
	d.act("finish_expedition")
	_agree(d, "the server takes the end as it was, and not at full speed")
	d.link.close()


func _abandoned() -> void:
	var d: Device = _ready_to_fight(3)
	d.fight(200)
	_settle(d)
	_pause(50)
	# What must happen: the same fight, from where it was, with nobody giving orders
	var r: Dictionary = _seat(d).record
	var want: GameSession = GameSession.from_dict(r["state"])
	FightRecord.play(want, r["orders"], 0, int(r["upto"]))
	while not FightRecord.alone(want, 500):
		pass
	want.finish_expedition()
	d.link._wire.peer.disconnect_from_host()
	server.grace = 300
	_put_down()
	server.grace = 60000
	check(server.accounts.is_empty(), "nobody comes back: the server finishes the fight")
	var back: Dictionary = server.store.read(AccountStore.clean(d.link.code).left(8))
	same(Wire.digest(GameSession.from_dict(back["state"])), Wire.digest(want), "with the orders it had, to the end it would have had")
	_until(func() -> bool: return d.link.state == ServerLink.OVER, [d])
	same(d.link.why, ServerLink.WORDS["moved"], "whoever pulled the plug hears about it")
	var again: Device = _join(d.link.code)
	check(again.s().raid == null and not again.s().report.is_empty(), "and finds the report")
	same(again.s().heroes.size(), want.heroes.size(), "nobody was saved by it")
	again.link.close()


# ------------------------------------------------------------------ the server itself

## As if the process had been killed: nothing is closed or saved, and another one starts from the disk.
func _kill() -> void:
	var at: int = port
	var dead: GameServer = server
	server = null
	dead._listen.stop()
	for l: GameServer.Line in dead._lines:
		l.wire.peer.disconnect_from_host()
	server = _new_server(at)


func _killed() -> void:
	var d: Device = _join()
	_gift(d)
	for i: int in 5:
		d.act("summon", ["normal"])
		if i == 2:
			_pause(30)                       # done, written and answered, but the device has not read the answer
			_kill()
	_agree(d, "killed between two commands: the rest goes up again")
	same(_seat(d).session.heroes.size(), 5, "nobody lost, nobody twice")
	_both(d, calm)
	d.act("start_expedition", [1, ids(d.s()), d.s().heroes[0].hero_id, {}, [] as Array[String], "", false, false])
	d.fight(260)
	_settle(d)
	_kill()
	same(server.accounts.size(), 1, "started again, it knows that somebody is in the Tower")
	d.fight(40)
	_until(func() -> bool: return d.link.state == ServerLink.LOST, [d])
	_until(func() -> bool: return d.link.state != ServerLink.LOST, [d])
	d.fight(FightRecord.LONGEST)
	d.act("finish_expedition")
	_agree(d, "killed in the middle of a fight: it goes on to the same end")
	d.link.close()
	# A device that is started anew in the middle of a fight, and a server too
	var e: Device = _ready_to_fight(2)
	e.fight(215)
	_settle(e)
	_pause(50)
	var at: int = _seat(e).session.raid.ticks
	e.link.close()
	_kill()
	var f: Device = _join(e.link.code)
	same(f.s().raid.ticks, at, "closed and opened again, the fight stands where the server knows it")
	f.fight(FightRecord.LONGEST)
	f.act("finish_expedition")
	_agree(f, "and ends the same on both sides")
	f.link.close()
	_put_down()


func _damaged() -> void:
	var d: Device = _join()
	_gift(d)
	d.act("summon", ["normal"])
	_settle(d)
	d.link.close()
	_put_down()
	var id: String = AccountStore.clean(d.link.code).left(8)
	check(not server.store._olds(id).is_empty(), "there is an older copy")
	var f: FileAccess = FileAccess.open(server.store.path(id), FileAccess.READ_WRITE)
	f.seek(60)
	f.store_string("damage")
	f.close()
	var again: Device = _join(d.link.code)
	same(again.link.state, ServerLink.PLAYING, "a damaged account opens from the older copy")
	check(FileAccess.file_exists(server.store.path(id) + ".damaged"), "and the damaged file is kept to look at")
	again.link.close()
	_put_down()
	check(DirAccess.dir_exists_absolute(folder.path_join("daily/" + Time.get_date_string_from_system())), "there is a copy of the day")
	same(server.store.keep_day("2020-01-01"), server.store.all().size(), "with every account in it")
	same(server.store.keep_day("2020-01-01"), -1, "made once a day")
	for i: int in 16:
		server.store.keep_day("2020-02-%02d" % (i + 1))
	check(not DirAccess.dir_exists_absolute(folder.path_join("daily/2020-01-01")), "old days are cleared away")


# ------------------------------------------------------------------ news

func _news() -> void:
	var key: CryptoKey = Crypto.new().generate_rsa(2048)
	var public: CryptoKey = CryptoKey.new()
	public.load_from_string(key.save_to_string(true), true)
	var was: Dictionary = Tables.table("news")
	var had: int = LiveContent.version
	LiveContent.version = 0
	var raw: PackedByteArray = JSON.stringify({"version": 4, "min_app": 1, "items": [{"id": "a", "kind": "Event", "title": "Rain", "text": "It rains."}]}).to_utf8_buffer()
	for part: Array in [["news.json", raw], ["news.sig", LiveContent.sign(raw, key)]]:
		var f: FileAccess = FileAccess.open(folder.path_join("news").path_join(part[0]), FileAccess.WRITE)
		f.store_buffer(part[1])
		f.close()
	var w: Wire = _plain()
	w.send(_hello())
	var m: Dictionary = _last(w)
	check(m.get("t") == "welcome" and m.has("news"), "the server sends the news with its greeting")
	check(not LiveContent.take(m, LiveContent.app_key(), ""), "news signed with another key are not believed")
	var bent: PackedByteArray = raw.duplicate()
	bent[bent.size() - 8] ^= 1
	check(LiveContent.read(bent, LiveContent.sign(raw, key), public).is_empty(), "nor news with one letter changed")
	check(LiveContent.take(m, public, ""), "signed ones are")
	same(Tables.table("news")["items"][0]["title"], "Rain", "and the News page has them")
	check(not LiveContent.take(m, public, ""), "the same number is not taken twice, and an older one never")
	w.close()
	for bad: Dictionary in [{}, {"version": 5, "min_app": 9999, "items": [{"id": "a", "kind": "b", "title": "c", "text": "d"}]}, {"version": 5, "min_app": 1, "items": []},
		{"version": 5, "min_app": 1, "items": [{"id": "a", "kind": "b", "title": "c", "text": 4}]}, {"version": 5, "min_app": 1, "items": [{"id": "a", "kind": "b", "title": "c".repeat(300), "text": "d"}]}]:
		var b: PackedByteArray = JSON.stringify(bad).to_utf8_buffer()
		check(LiveContent.read(b, LiveContent.sign(b, key), public).is_empty(), "signed but not well made: refused")
	Tables.lay_over("news", was)
	LiveContent.version = had
	for f: String in ["news.json", "news.sig"]:
		DirAccess.remove_absolute(folder.path_join("news").path_join(f))


# ------------------------------------------------------------------ the client's own way

func _the_client() -> void:
	var g: Node = suite.root.get_node("GameState")
	var slot: String = g.slot
	g.slot = folder.path_join("mine.sav")
	g.new_account(77, "Standard")
	var mine: PackedByteArray = FileAccess.get_file_as_bytes(g.slot)
	var d: Device = _join()
	_gift(d)
	g.go_online(d.link)
	check(g.session == d.s(), "the client plays the server's account")
	for i: int in 3:
		check(g.summon("normal")["ok"], "summoned through the client")
	g.live(0.25)
	g.wait_until_dawn()
	_agree(d, "and the server has the same")
	g.leave()
	g.come_back()
	check(d.link.held(), "after a while away the game waits for the server to say how long it was")
	_agree(d, "and then goes on")
	same(FileAccess.get_file_as_bytes(g.slot), mine, "the account on this device was not touched")
	g.go_offline()
	check(g.link == null and g.session == null, "the client can let go of the server")
	check(g.load_account() and g.session.root == 77 and g.session.heroes.is_empty(), "and play its own account as before")
	g.session = null
	g.slot = slot
