class_name ServerLink extends RefCounted
## A device's side of a server. The device does everything at once, so that no tap waits, and sends the same command up. The
## server does it too and sends back a short name for what came out. If the two differ, or the server says no, the server is
## right: the device lets go and loads what the server has.
##
## A cut line stops the game and is tried again. What was not answered yet is sent once more under the same ids.

signal entered()                          # session is there
signal heard_of()                         # something about the others has come: the board, or a look at a base
signal refused(why: String)               # an attempt to get in that did not work, in words for a player

enum { IDLE, OPENING, ASKING, PLAYING, LOST, OVER }

const HERE: int = 2000                    # ms between two signs of life
const ANSWER: int = 8000                  # ms without a word, and the line counts as cut
const RETRY: int = 1500
const STEP: int = 1000                    # ticks of a fight in one message. The server takes no more than GameServer.AHEAD
const WAITING: int = 24                   # unanswered commands, then the game waits

const WORDS: Dictionary = {
	"app": "The server runs another version of the game. Update the one that is older.",
	"rules": "The server has other rules than this app. Update the one that is older.",
	"code": "No account has that code.",
	"full": "The server takes no new accounts right now. Try again in a minute.",
	"elsewhere": "The account was opened on another device.",
	"moved": "The account went on without this device. If somebody was in the Tower, the fight was fought to its end.",
	"disk": "The server could not save. Nothing after the last answer counts.",
	"other": "The server had a different result, and its result counts.",
	"busy": "The server got too much at once from this device.",
	"gone": "The server cannot be reached.",
	"later": "One look after another. Try again in a moment.",
	"nobody": "There is nothing to see there any more.",
}

var state: int = IDLE
var why: String = ""                      # once state is OVER
var code: String = ""                     # the transfer code. Never printed anywhere
var fresh: bool = false                   # the account was made just now
var session: GameSession = null
var away_hours: int = 0
var away: bool = false                    # nobody is looking at the game
var number: int = 0                       # of the state the next command is given on
var board: Array[Dictionary] = []         # the others on this server, see PublicBoard. Only to look at: no rule reads it
var board_of: int = 0                     # how many are on it, this account included
var board_at: int = 0                     # goes up with every answer
var picture: Dictionary = {}              # the base last looked at, with its place
var picture_why: String = ""              # or why there is none
var wake: Callable = Callable()           # called while something is waited for. Tests let the server in the same process run

var _host: String = ""
var _port: int = 0
var _wire: Wire = null
var _ask: Dictionary = {}
var _seat: String = ""
var _queue: Array[Dictionary] = []        # {message, digest}: sent, not answered
var _sent: int = 0                        # orders of this fight the server has, or will have when the line holds
var _at: int = 0                          # and the tick it has been told of
var _reached: int = 0                     # how far the fight is here, told or not. Its last order is not its end
var _fight_n: int = 0
var _told: Array = []                     # the last fight message, so that the same one does not go up twice
var _heard: int = 0
var _spoke: int = 0
var _tried: int = 0
var _back: bool = false                   # a come_back is out, and the hours are not known yet
var _ids: int = 0
var _name: String = Crypto.new().generate_random_bytes(6).hex_encode()


## "" or what is wrong with an address. Only this computer for now: the line is not encrypted, and the code goes over it.
static func problem(address: String) -> String:
	var at: Array = split(address)
	if at.is_empty():
		return "Type an address like %s." % usual()
	if not at[0] in ["127.0.0.1", "localhost"]:
		return "Only a server on this computer works for now, at %s." % usual()
	return ""


static func usual() -> String:
	return "127.0.0.1:%d" % int(Tables.table("server")["port"])


## [host, port] or [].
static func split(address: String) -> Array:
	var t: String = address.strip_edges().to_lower()
	var p: String = t.get_slice(":", 1) if t.contains(":") else str(int(Tables.table("server")["port"]))
	if t == "" or t.count(":") > 1 or not p.is_valid_int() or p.to_int() < 1 or p.to_int() > 65535:
		return []
	return [t.get_slice(":", 0), p.to_int()]


func open_new(address: String, difficulty: String) -> void:
	_begin(address, {"t": "new", "difficulty": difficulty})


func open_with(address: String, with_code: String) -> void:
	code = with_code
	_begin(address, {"t": "enter", "code": with_code})


func _begin(address: String, ask: Dictionary) -> void:
	var bad: String = problem(address)
	if bad != "":
		_no(bad)
		return
	_host = "127.0.0.1"
	_port = split(address)[1]
	_ask = ask
	_dial()
	state = OPENING


func _dial() -> void:
	_tried = Time.get_ticks_msec()
	_heard = _tried
	var peer: StreamPeerTCP = StreamPeerTCP.new()
	peer.connect_to_host(_host, _port)
	_wire = Wire.new(peer, Wire.DOWN)
	_wire.send({"t": "hello", "v": Wire.PROTOCOL, "app": Wire.app(), "rules": Wire.rules(), "news": LiveContent.version})


## The game stands still: the line is cut, or an answer is needed before anything else can happen.
func held() -> bool:
	return state != PLAYING or _back or _queue.size() >= WAITING


func waiting() -> int:
	return _queue.size()


func close() -> void:
	if _wire != null:
		_wire.close()
		_wire = null
	if state != OVER:
		state = IDLE


func _no(words: String) -> void:
	close()
	state = IDLE
	refused.emit(words)


func _over(key: String) -> void:
	why = WORDS.get(key, "The server closed the line.")
	close()
	state = OVER


# ------------------------------------------------------------------ what goes up

## A command this device has just done with success. Call it before anything else changes the session.
func command(what: String, args: Array) -> void:
	if state != PLAYING and state != LOST:
		return
	if what == "finish_expedition":
		_flush_last_fight()
	_ids += 1
	var m: Dictionary = {"t": "do", "id": "%s-%d" % [_name, _ids], "n": number, "c": what, "a": CommandGate.pack(args), "carry": CommandGate.exact(session.clock.carry_real_seconds)}
	number += 1
	_back = _back or what == "come_back"
	_queue.append({"m": m, "digest": Wire.digest(session) if what != "come_back" else ""})
	if what in ["start_expedition", "start_mock", "start_weekly", "go_on"]:
		_sent = 0
		_at = 0
		_reached = 0
		_told = []
		_fight_n = number
	_up(m)


## Tells the server how far the fight is and what was ordered since the last time.
func fight() -> void:
	if session.raid != null:
		_reached = session.raid.ticks
		if state == PLAYING:
			_up_fight(_reached)


func _up_fight(tick: int) -> void:
	var now: Array = [_fight_n, session.orders.size(), tick]
	if now == _told:
		return
	_told = now
	while tick - _at > STEP:                 # after a cut line there can be much to catch up on
		_up_part(_at + STEP)
	_up_part(tick)


func _up_part(tick: int) -> void:
	var end: int = _sent
	while end < session.orders.size() and int(session.orders[end][0]) <= tick:
		end += 1
	_up({"t": "fight", "n": _fight_n, "from": _sent, "orders": session.orders.slice(_sent, end), "tick": tick})
	_sent = end
	_at = tick


## finish_expedition() has put the fight away already. Its orders are still written down, and each went up when it was given.
func _flush_last_fight() -> void:
	if session.orders.size() > _sent or _reached > _at:
		_up_fight(_reached if session.orders.is_empty() else maxi(_reached, int(session.orders[-1][0])))


func _up(m: Dictionary) -> void:
	if state == PLAYING:
		_spoke = Time.get_ticks_msec()
		_wire.send(m)


## Asks who else is here. The answer changes nothing in this account.
func ask_board() -> void:
	_up({"t": "board"})


func look(place: int) -> void:
	picture = {}
	picture_why = ""
	_up({"t": "visit", "place": place})


# ------------------------------------------------------------------ what comes down

func poll() -> void:
	if state == IDLE or state == OVER:
		return
	var now: int = Time.get_ticks_msec()
	if _wire != null:
		for m: Dictionary in _wire.poll():
			_heard = now
			_hear(m)
			if _wire == null:
				return
	var cut: bool = _wire != null and (_wire.broken != "" or now - _heard > ANSWER)
	match state:
		OPENING, ASKING:
			if cut:
				_no(WORDS["gone"])
		PLAYING:
			if cut:
				_wire.close()
				_wire = null
				state = LOST
				_tried = now
			elif now - _spoke > HERE:
				_up({"t": "here", "away": away})
		LOST:
			if cut:
				_wire.close()
				_wire = null
			if _wire == null and now - _tried > RETRY:
				_dial()


func _hear(m: Dictionary) -> void:
	match m.get("t"):
		"welcome":
			LiveContent.take(m, LiveContent.app_key())
			if state == LOST:
				_wire.send({"t": "resume", "code": code, "seat": _seat})
			elif state == OPENING:
				state = ASKING
				_wire.send(_ask)
				_ask = {}
		"account":
			_account(m)
		"resumed":
			_resumed(m)
		"did":
			_did(m)
		"fought":
			if not m.get("ok", false):
				_over("other")
		"board":
			board = PublicBoard.read(m)
			board_of = int(m["of"]) if CommandGate.whole(m.get("of"), 0, GameServer.ACCOUNTS) else board.size()
			board_at += 1
			heard_of.emit()
		"visit":
			picture = PublicBoard.read_picture(m.get("base")) if m.get("ok") is bool and m["ok"] and CommandGate.whole(m.get("place"), 1, GameServer.ACCOUNTS) else {}
			if picture.is_empty():
				picture_why = WORDS["later"] if m.get("why") is String and m["why"] == "later" else WORDS["nobody"]
			else:
				picture["place"] = int(m["place"])
			heard_of.emit()
		"refused":
			if state == LOST:
				_over(str(m.get("why")))
			else:
				_no(WORDS.get(str(m.get("why")), "The server said no."))
		"bye":
			if state in [OPENING, ASKING]:
				_no(WORDS.get(str(m.get("why")), "The server closed the line."))
			else:
				_over(str(m.get("why")))


func _account(m: Dictionary) -> void:
	var d: Dictionary = Wire.unpack_state(m)
	if d.is_empty():
		_no("The account did not arrive whole. Try again.")
		return
	session = GameSession.from_dict(d)
	if Wire.digest(session) != m.get("digest"):
		session = null
		_no(WORDS["rules"])
		return
	fresh = m.has("code")
	if fresh:
		code = str(m["code"])
	_seat = str(m["seat"])
	number = int(m["n"])
	away_hours = int(m.get("away", 0))
	_queue.clear()
	_sent = 0
	_at = session.raid.ticks if session.raid != null else 0
	_reached = _at
	_told = []
	_fight_n = number
	state = PLAYING
	_spoke = Time.get_ticks_msec()
	entered.emit()


## The line is back. What the server has done is settled, the rest goes up again.
func _resumed(m: Dictionary) -> void:
	var done: Dictionary = {}
	for a: Dictionary in m.get("done", []):
		done[a["id"]] = a
	for q: Dictionary in _queue.duplicate():
		if done.has(q["m"]["id"]):
			_did(done[q["m"]["id"]])
			if state == OVER:
				return
	if int(m["n"]) != (int(_queue[0]["m"]["n"]) if not _queue.is_empty() else number):
		_over("moved")
		return
	state = PLAYING
	_spoke = Time.get_ticks_msec()
	var in_fight: bool = _fight_n == int(m["n"])
	if in_fight and (session.raid != null or not _queue.is_empty()):     # a fight that is over here may not be over there
		_sent = mini(int(m["got"]), session.orders.size())
		_at = int(m["tick"])
		_told = []
		if session.raid != null:
			fight()
		else:
			_flush_last_fight()
	for q: Dictionary in _queue:
		_wire.send(q["m"])
		if q["m"]["c"] in ["start_expedition", "start_mock", "start_weekly", "go_on"] and int(q["m"]["n"]) + 1 == _fight_n:
			_sent = 0
			_at = 0
			_told = []
			if session.raid != null:
				fight()
			else:
				_flush_last_fight()              # begun and over, and the server knows of neither
	if session.raid == null and not _back:
		command("come_back", [])             # however long that took


func _did(m: Dictionary) -> void:
	if _queue.is_empty() or _queue[0]["m"]["id"] != m.get("id"):
		return
	var q: Dictionary = _queue.pop_front()
	if not m.get("ok", false):
		_over("moved" if m.get("why") == "stale" else "other")
		return
	if q["m"]["c"] == "come_back":
		_back = false
		session.clock.carry_real_seconds = CommandGate.inexact(m["carry"], 3600.0 / DilationClock.RATE)
		session.was_away(int(m["hours"]), int(m["minutes"]))
		q["digest"] = Wire.digest(session)
		EventBus.state_changed.emit()
	if q["digest"] != m.get("digest"):
		_over("other")


# ------------------------------------------------------------------ what a device remembers of a server

const KEPT: String = "user://server.cfg"


static func remembered() -> Dictionary:
	var c: ConfigFile = ConfigFile.new()
	c.load(KEPT)
	return {"address": str(c.get_value("server", "address", usual())), "code": str(c.get_value("server", "code", ""))}


## The code lies in the player's own folder, readable for them alone where the system knows such a thing.
static func remember(address: String, with_code: String) -> void:
	var c: ConfigFile = ConfigFile.new()
	c.set_value("server", "address", address)
	c.set_value("server", "code", with_code)
	var f: FileAccess = FileAccess.open(KEPT, FileAccess.WRITE)
	if f != null:
		f.close()
		if OS.get_name() in ["macOS", "Linux"]:
			FileAccess.set_unix_permissions(KEPT, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
		c.save(KEPT)
