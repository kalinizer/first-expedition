class_name GameServer extends RefCounted
## Owns accounts. Devices send commands and the orders of their fights; what this side works out from them is what happened.
## No scene and no thread: call poll() as often as you like. It listens on this computer only, and there is no setting for that.
##
## An answer goes out only after the account is on the disk. So whatever a device was told has happened has happened, and
## a command it heard nothing about can be sent again under the same id: it is done once at most.

const HOME: String = "127.0.0.1"
const LINES: int = 64                     # devices at once
const NEW_A_MINUTE: int = 20
const ACCOUNTS: int = 5000
const TRIES: int = 5                      # wrong codes on one line
const SILENCE: int = 30000                # ms without a word, and the line is closed
const DONE_KEPT: int = 40                 # answers kept, for a device that did not hear them. More than ServerLink ever has waiting
const AHEAD: int = 1200                   # ticks a fight may go on between two messages
const MOST_ORDERS: int = 5000             # in one fight
const SLICE: int = 50                     # ticks of an abandoned fight in one poll, so that nobody else waits for it
const HOURS_KEPT: float = 30.0            # lived hours a device may have saved up
const LOOK_REST: int = 400                # ms between two looks at other bases on one line. Each may read a file

var store: AccountStore
var talk: float = 30.0                    # messages a second one device may send, with a reserve of twice that
var grace: int = 60000                    # ms after a cut line until a fight goes on without its Master
var say: Callable = func(text: String) -> void: print("%s %s" % [Time.get_datetime_string_from_system(), text])
var clock: Callable = Time.get_unix_time_from_system
var board: PublicBoard = PublicBoard.new()
var accounts: Dictionary = {}             # id -> Seat, the ones somebody plays or that have a fight to finish
var _listen: TCPServer = TCPServer.new()
var _lines: Array[Line] = []
var _new: Array[int] = []                 # when the last accounts were made
var _day: String = ""


class Line extends RefCounted:
	var wire: Wire
	var known: bool = false               # said hello, with the right version
	var id: String = ""                   # whose account it plays
	var wrong: int = 0
	var heard: int = 0
	var may: float = 0.0
	var told: Dictionary = {}             # place -> id, of the last board it was given. The ids stay here
	var looked: int = -LOOK_REST
	var filled: int = 0


class Seat extends RefCounted:
	var record: Dictionary
	var session: GameSession
	var next: int = 0                     # the first order of the fight that was not given yet
	var line: Line = null
	var left_at: int = 0
	var alone: bool = false
	var hours: float = 2.0                # lived hours it may ask for
	var hours_at: int = 0
	var copied: int = 0                   # when an older copy was last thought of


func _init(folder: String) -> void:
	store = AccountStore.new(folder)
	for id: String in store.all():
		var r: Dictionary = store.read(id)
		if not r.is_empty():
			board.put(id, r["state"])
		if not r.is_empty() and not (r["state"].get("raid", {}) as Dictionary).is_empty():
			_open(r)                       # somebody was in the Tower when the server stopped


func start(port: int) -> Error:
	return _listen.listen(port, HOME)


func port() -> int:
	return _listen.get_local_port()


func stop() -> void:
	for l: Line in _lines:
		_leave(l)
		l.wire.close()
	_lines.clear()
	_listen.stop()


func poll() -> void:
	var now: int = Time.get_ticks_msec()
	while _listen.is_connection_available():
		var peer: StreamPeerTCP = _listen.take_connection()
		if _lines.size() >= LINES:
			peer.disconnect_from_host()
			continue
		peer.set_no_delay(true)
		var fresh: Line = Line.new()
		fresh.wire = Wire.new(peer, Wire.UP)
		fresh.heard = now
		fresh.filled = now
		fresh.may = talk * 2.0
		_lines.append(fresh)
	for l: Line in _lines.duplicate():
		l.may = minf(talk * 2.0, l.may + (now - l.filled) / 1000.0 * talk)
		l.filled = now
		for m: Dictionary in l.wire.poll():
			if l.wire.broken != "":
				break
			l.heard = now
			l.may -= 1.0
			if l.may < 0.0:
				_bye(l, "busy")
			else:
				_hear(l, m)
		if l.wire.broken == "" and now - l.heard > SILENCE:
			_bye(l, "silent")
		if l.wire.broken != "":
			_leave(l)
			l.wire.close()
			_lines.erase(l)
	for id: String in accounts.keys():
		var a: Seat = accounts[id]
		if a.line == null:
			_go_on_alone(a, now)
	var today: String = Time.get_date_string_from_system()
	if today != _day:
		_day = today
		var n: int = store.keep_day(today)
		if n >= 0:
			say.call("copied %d accounts for %s" % [n, today])


# ------------------------------------------------------------------ lines

func _bye(l: Line, why: String) -> void:
	l.wire.send({"t": "bye", "why": why})
	_leave(l)
	l.wire.close()


## The device is gone. An account with nothing to finish is forgotten until somebody asks for it again.
func _leave(l: Line) -> void:
	var a: Seat = accounts.get(l.id)
	l.id = ""
	if a == null or a.line != l:
		return
	a.line = null
	a.left_at = Time.get_ticks_msec()
	_save(a)
	if a.session.raid == null:
		accounts.erase(a.record["id"])


func _hear(l: Line, m: Dictionary) -> void:
	var what: Variant = m.get("t")
	if not l.known:
		if not what is String or what != "hello":
			_bye(l, "hello")
			return
		var why: String = "app" if not CommandGate.whole(m.get("v"), Wire.PROTOCOL, Wire.PROTOCOL) or not CommandGate.whole(m.get("app"), Wire.app(), Wire.app()) else "rules" if not m.get("rules") is String or m["rules"] != Wire.rules() else ""
		if why != "":
			_bye(l, why)
			return
		l.known = true
		var welcome: Dictionary = {"t": "welcome"}
		welcome.merge(LiveContent.to_send(store.folder.path_join("news"), int(m["news"]) if CommandGate.whole(m.get("news"), 0, CommandGate.MOST) else 0))
		l.wire.send(welcome)
		return
	match what:
		"here":
			if l.id != "" and not (m.get("away") is bool and m["away"]):
				(accounts[l.id] as Seat).record["seen"] = clock.call()
			l.wire.send({"t": "here"})
		"new":
			_make(l, m)
		"enter":
			_enter(l, m)
		"resume":
			_resume(l, m)
		"do" when l.id != "":
			_do(l, accounts[l.id], m)
		"fight" when l.id != "":
			_fight(l, accounts[l.id], m)
		"board" when l.id != "" and CommandGate.asks(m):
			_board(l)
		"visit" when l.id != "" and CommandGate.asks(m):
			_visit(l, int(m["place"]))
		_:
			_bye(l, "unknown")


# ------------------------------------------------------------------ what one account may know of the others

func _board(l: Line) -> void:
	var a: Dictionary = board.answer(l.id)
	l.told = a["ids"]
	l.wire.send({"t": "board", "rows": a["rows"], "of": a["of"]})


## A look at the base at a place this line was told of. It is read and never written, and whoever lives there does not hear of it.
func _visit(l: Line, place: int) -> void:
	var why: String = "" if l.told.has(place) else "gone"
	var now: int = Time.get_ticks_msec()
	if why == "" and now - l.looked < LOOK_REST:
		why = "later"
	var state: Dictionary = {}
	if why == "":
		l.looked = now
		var id: String = l.told[place]
		state = (accounts[id] as Seat).record["state"] if accounts.has(id) else store.read(id).get("state", {})
		if state.is_empty():
			why = "gone"
	if why != "":
		l.wire.send({"t": "visit", "ok": false, "why": why, "place": place})
		return
	l.wire.send({"t": "visit", "ok": true, "place": place, "base": PublicBoard.picture(state)})


# ------------------------------------------------------------------ who is it

func _make(l: Line, m: Dictionary) -> void:
	var now: int = Time.get_ticks_msec()
	_new.assign(_new.filter(func(at: int) -> bool: return now - at < 60000))
	var rank: Variant = m.get("difficulty")
	if not rank is String or rank != "" and not MoebiusSummoner.DIFFICULTIES.has(rank):
		_bye(l, "unknown")
		return
	if _new.size() >= NEW_A_MINUTE or store.all().size() >= ACCOUNTS:
		l.wire.send({"t": "refused", "why": "full"})
		return
	_new.append(now)
	_leave(l)
	var made: Dictionary = store.make()
	var a: Seat = Seat.new()
	a.record = made["record"]
	a.session = GameSession.begin(SeedManager.fresh_seed(), rank)
	a.record["seen"] = clock.call()
	accounts[a.record["id"]] = a
	say.call("%s is new" % a.record["id"])
	_seat(l, a, {"code": made["code"], "away": 0})


func _enter(l: Line, m: Dictionary) -> void:
	var id: String = _who(l, m)
	if id == "":
		return
	_leave(l)
	var a: Seat = accounts.get(id)
	if a == null:
		var r: Dictionary = store.read(id)
		a = _open(r)
	elif a.line != null:
		var other: Line = a.line
		_bye(other, "elsewhere")
		accounts[id] = a                     # leaving may have put it down
	_copy(a)
	a.alone = false
	a.session.clock.last_seen_unix = float(a.record["seen"])
	var away: int = a.session.catch_up(clock.call())
	_seat(l, a, {"away": away})


## The id behind a code, or "" after saying no.
func _who(l: Line, m: Dictionary) -> String:
	var id: String = store.whose(m.get("code"))
	if id == "":
		l.wrong += 1
		if l.wrong >= TRIES:
			_bye(l, "code")
		else:
			l.wire.send({"t": "refused", "why": "code"})
	return id


## Gives the account to a line. It gets a new seat and a new number, so whoever played it before is on an old state, and
## both sides go on from exactly the same bytes: a running fight starts a new record here.
func _seat(l: Line, a: Seat, more: Dictionary) -> void:
	var r: Dictionary = a.record
	r["n"] = int(r["n"]) + 1
	r["seat"] = store.seat()
	r["seen"] = clock.call()
	r["state"] = a.session.to_dict()
	r["orders"] = []
	r["upto"] = a.session.raid.ticks if a.session.raid != null else 0
	r["done"] = []
	a.next = 0
	a.session = GameSession.from_dict(r["state"])
	a.hours_at = Time.get_ticks_msec()
	if not _save(a):
		accounts.erase(r["id"])
		_bye(l, "disk")
		return
	accounts[r["id"]] = a
	a.line = l
	l.id = r["id"]
	l.wrong = 0
	var out: Dictionary = {"t": "account", "n": r["n"], "seat": r["seat"], "digest": Wire.digest(a.session)}
	out.merge(more)
	out.merge(Wire.pack_state(r["state"]))
	l.wire.send(out)


## A line that was cut for a moment. The device still has everything, and is told what this side has heard.
func _resume(l: Line, m: Dictionary) -> void:
	var id: String = _who(l, m)
	if id == "":
		return
	_leave(l)
	var a: Seat = accounts.get(id)
	if a == null:
		a = _open(store.read(id))
	var r: Dictionary = a.record
	if a.alone or r["seat"] == "" or not m.get("seat") is String or r["seat"] != m["seat"]:
		if a.line == null and a.session.raid == null:
			accounts.erase(id)
		l.wire.send({"t": "refused", "why": "moved"})
		return
	if a.line != null:                       # its own old line, which this side has not missed yet
		var old: Line = a.line
		a.line = null
		old.id = ""
		_bye(old, "elsewhere")
	accounts[id] = a
	a.line = l
	l.id = id
	l.wire.send({"t": "resumed", "n": r["n"], "done": r["done"], "got": (r["orders"] as Array).size(), "tick": r["upto"]})


# ------------------------------------------------------------------ commands

func _do(l: Line, a: Seat, m: Dictionary) -> void:
	var r: Dictionary = a.record
	var id: Variant = m.get("id")
	if not CommandGate.word(id) or id == "" or CommandGate.inexact(m.get("carry"), 3600.0 / DilationClock.RATE) < 0.0:
		_bye(l, "unknown")
		return
	for old: Dictionary in r["done"]:
		if old["id"] == id:
			l.wire.send(old)                  # asked again, done once
			return
	var no: Dictionary = {"t": "did", "id": id, "ok": false, "n": r["n"]}
	if not CommandGate.whole(m.get("n"), int(r["n"]), int(r["n"])):
		no["why"] = "stale"
		l.wire.send(no)
		return
	var asked: Dictionary = CommandGate.open(m.get("c"), m.get("a"))
	if asked["why"] == "" and a.session.raid != null and m["c"] != "finish_expedition":
		asked["why"] = "The squad is still in the Tower"
	if asked["why"] != "":
		no["why"] = asked["why"]
		l.wire.send(no)
		return
	_copy(a)
	a.session.clock.carry_real_seconds = CommandGate.inexact(m["carry"], 3600.0 / DilationClock.RATE)       # only how far the hour has gone. Whole hours are commands
	var out: Dictionary = {"t": "did", "id": id, "ok": true}
	var result: Variant = _run(a, m["c"], asked["args"], out)
	if not result is Dictionary or not result.get("ok", false):
		_back(a)                              # a rule that said no may have touched something on the way
		no["why"] = str(result["reason"]) if result is Dictionary else "The server could not do that"
		l.wire.send(no)
		return
	r["n"] = int(r["n"]) + 1
	r["seen"] = clock.call()
	r["state"] = a.session.to_dict()
	r["orders"] = []
	r["upto"] = 0
	a.next = 0
	out["n"] = r["n"]
	out["digest"] = Wire.digest(a.session)
	(r["done"] as Array).append(out)
	if (r["done"] as Array).size() > DONE_KEPT:
		(r["done"] as Array).pop_front()
	if not _save(a):
		_lost(l, a)
		return
	l.wire.send(out)


func _run(a: Seat, command: String, args: Array, out: Dictionary) -> Variant:
	var s: GameSession = a.session
	match command:
		"clear_report":
			s.report = {}
			return GameSession.OK
		"live":
			return _live(a, args[0])
		"come_back":
			s.clock.last_seen_unix = float(a.record["seen"])
			out["hours"] = s.catch_up(clock.call())
			out["carry"] = CommandGate.exact(s.clock.carry_real_seconds)
			out["minutes"] = s.away_minutes
			return GameSession.OK
		"finish_expedition":
			if s.raid != null:                # whatever the device says: it is over when it is over here
				_finish_alone(a)
	return s.callv(command, args)


## Hours lived with somebody watching. No more than the clock on this side allows.
func _live(a: Seat, hours: int) -> Dictionary:
	var now: int = Time.get_ticks_msec()
	a.hours = minf(HOURS_KEPT, a.hours + (now - a.hours_at) / 1000.0 * GameState.FASTEST / DilationClock.LIVE_SECONDS_PER_HOUR)
	a.hours_at = now
	if hours < 1 or hours > a.hours:
		return GameSession.no("It is not that late yet")
	a.hours -= hours
	for i: int in hours:
		if a.session.stands_still():
			return GameSession.no("Something is waiting")
		a.session.advance_hour()
	return GameSession.OK


# ------------------------------------------------------------------ fights

## Orders come up as they are given, and this side fights along. A tick that was reported cannot be taken back.
func _fight(l: Line, a: Seat, m: Dictionary) -> void:
	var r: Dictionary = a.record
	var orders: Array = r["orders"]
	if a.session.raid == null or not CommandGate.whole(m.get("n"), int(r["n"]), int(r["n"])):
		l.wire.send({"t": "fought", "ok": false, "why": "stale"})
		return
	var upto: int = int(r["upto"])
	var why: String = ""
	if not CommandGate.whole(m.get("tick"), upto, upto + AHEAD) or not CommandGate.whole(m.get("from"), 0, orders.size()) or not m.get("orders") is Array:
		why = "That fight cannot be"
	else:
		var fresh: Array = (m["orders"] as Array).slice(orders.size() - int(m["from"]))      # some may have come up before
		why = CommandGate.orders_problem(fresh, upto, int(m["tick"]))
		if why == "" and orders.size() + fresh.size() > MOST_ORDERS:
			why = "That fight cannot be"
		if why == "":
			orders.append_array(fresh)
	if why != "":
		l.wire.send({"t": "fought", "ok": false, "why": why})
		return
	a.next = FightRecord.play(a.session, orders, a.next, int(m["tick"]))
	r["upto"] = int(m["tick"])
	r["seen"] = clock.call()
	if not _save(a):
		_lost(l, a)
		return
	l.wire.send({"t": "fought", "ok": true, "got": orders.size(), "tick": r["upto"]})


func _finish_alone(a: Seat) -> void:
	while not FightRecord.alone(a.session, SLICE):
		pass


## Nobody has come back. The fight goes on with the orders it had, a little in every poll, and ends as it ends.
func _go_on_alone(a: Seat, now: int) -> void:
	if a.session.raid == null:
		accounts.erase(a.record["id"])
		return
	if not a.alone and now - a.left_at < grace:
		return
	a.alone = true
	if not FightRecord.alone(a.session, SLICE):
		return
	var how: String = a.session.raid.outcome
	a.session.finish_expedition()
	var r: Dictionary = a.record
	r["n"] = int(r["n"]) + 1
	r["seat"] = ""
	r["state"] = a.session.to_dict()
	r["orders"] = []
	r["upto"] = 0
	r["done"] = []
	if _save(a):
		say.call("%s left a fight, and it was fought to its end: %s" % [r["id"], how])
		accounts.erase(r["id"])
	else:
		_back(a)
		a.left_at = now                      # and again later


# ------------------------------------------------------------------ keeping it

func _open(r: Dictionary) -> Seat:
	var a: Seat = Seat.new()
	a.record = r
	a.left_at = Time.get_ticks_msec()
	a.hours_at = a.left_at
	_back(a)
	accounts[r["id"]] = a
	return a


## The session as the record has it, with a running fight fought again up to where it was.
func _back(a: Seat) -> void:
	a.session = GameSession.from_dict(a.record["state"])
	a.next = 0
	a.alone = false
	if a.session.raid != null:
		a.next = FightRecord.play(a.session, a.record["orders"], 0, int(a.record["upto"]))


## A copy of how it is on the disk before something changes, every ten minutes of play.
func _copy(a: Seat) -> void:
	if a.copied == 0 or Time.get_ticks_msec() - a.copied > AccountStore.OLDER_EVERY * 1000:
		a.copied = Time.get_ticks_msec()
		store.keep_older(a.record["id"])


func _save(a: Seat) -> bool:
	var err: Error = store.write(a.record)
	if err != OK:
		say.call("%s could not be written: %s" % [a.record["id"], error_string(err)])
	else:
		board.put(a.record["id"], a.record["state"])        # what is on the disk is what the others are told
	return err == OK


## The disk said no. What it still holds is what counts, and nobody is told anything else.
func _lost(l: Line, a: Seat) -> void:
	accounts.erase(a.record["id"])
	l.id = ""
	_bye(l, "disk")
	var r: Dictionary = store.read(a.record["id"])
	if not r.is_empty() and not (r["state"].get("raid", {}) as Dictionary).is_empty():
		_open(r)
