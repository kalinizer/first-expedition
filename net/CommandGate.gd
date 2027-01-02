class_name CommandGate extends RefCounted
## What a device may ask of a server, and with what. Everything that comes over the line passes here before a rule sees it:
## a command that is not in this list does not exist, and an argument of the wrong kind or size is turned away.
## Whether the command makes sense is not decided here. GameSession says no to a player and to a cheat in the same words.

const PLACE: float = 1000.0               # no field is larger than this
const MOST: int = 1000000
const PATH: int = 64                      # points in one drawn path

## command -> the kinds of its arguments, see _read()
const COMMANDS: Dictionary = {
	"name_base": ["text"], "set_crest": ["count", "count", "word"], "summon": ["word"], "emergency_levy": [], "dismiss": ["word"], "assign_hero_to_station": ["word", "word"],
	"order_everyone": ["word", "word"], "write_on_wall": ["line"], "say_sorry": [], "note_floor": ["count", "line"], "pin_map": ["count", "count", "count", "line"], "unpin_map": ["count", "count"], "take_short": ["count", "flag"], "fit_camp": ["count", "word"], "fill_posts": [], "undo": [], "upgrade_facility": ["word", "word"], "lay_out": ["laid"], "keep_layout": ["text"], "lay_garden": ["garden"], "move_inside": ["word", "word", "count", "count", "count"], "dress_building": ["word", "word", "word"], "forge_weapon": ["gear", "share"], "equip": ["word", "count"], "greet": [],
	"repair": ["word"], "treat": ["word", "word"], "commit_synthesis": ["word", "word"], "synthesize": ["word", "people"], "start_promotion": ["word", "word"], "conclude_promotion": [], "speak_in_chamber": ["word"], "face_room": ["count", "flag"],
	"choose_road": ["word", "word"], "ask_to_teach": ["word"], "ask_back": ["word"], "duel": ["word", "word"],
	"start_expedition": ["count", "people", "word", "plan", "people", "word", "flag", "flag"], "start_mock": ["count", "people", "word", "plan", "word"], "start_weekly": ["week"], "close_house": [],
	"finish_expedition": [], "go_on": [], "turn_back": [], "resolve_decision": ["word"], "enshrine_from_armory": ["count"], "give_gift": ["word", "word"], "compose_stone": [],
	"craft_item": ["word"], "use_item": ["word", "word"], "start_dig": ["word"], "restore_ward": ["count"], "take_land": ["count"], "use_land": ["count", "word"], "use_ruin": ["word", "word"],
	"seek_engraving": ["word", "word"], "assign_terrace": ["word", "count"], "follow": ["word"], "spar": ["word", "word"], "sell_stones": ["count"], "turn_decree": ["word"],
	"appoint": ["word", "word"], "wear": ["word", "count"], "dress_up": ["word", "look"], "keep_outfit": ["look"], "drop_outfit": ["count"], "set_overtime": ["word", "flag"], "dispatch_trainee": ["word"], "wait_until_dawn": [],
	"hold_funeral": ["word"], "speak_for": ["word", "word"], "strike_name": ["word"], "name_place": ["word", "word"], "read_diary": ["word"], "say_goodbye": ["word"], "answer_question": ["word", "count"], "ask_not_to_swear": ["word"], "salin_switch": ["word", "flag"], "name_moment": ["count", "text"], "seat_table": ["words"], "watched_fight": ["words"], "swear_oath": ["word"], "enter_test_room": ["people"],
	"ask_about": ["count", "word"], "set_right": ["count", "word", "word"], "ask_school": ["word", "word"], "try_school": ["word", "word", "word", "word"],
	"market_buy": ["word", "count"], "market_sell": ["word", "count"], "steer": ["count"], "send_food": ["word"], "set_guarded": ["word", "flag"], "answer_proposal": ["word", "flag"], "hear": ["word"],
	"clear_report": [], "live": ["count"], "come_back": [],          # the server does these itself
}


## Questions that change nothing: what they have to carry besides "t", and how much of it.
const ASKS: Dictionary = {"board": {}, "visit": {"place": [1, GameServer.ACCOUNTS]}}


## Whether a message is one of these and nothing more.
static func asks(m: Dictionary) -> bool:
	var want: Variant = ASKS.get(m.get("t"))
	return want is Dictionary and m.size() == (want as Dictionary).size() + 1 \
		and (want as Dictionary).keys().all(func(k: String) -> bool: return whole(m.get(k), int(want[k][0]), int(want[k][1])))


## JSON knows one kind of number, so 3 arrives as 3.0.
static func whole(v: Variant, least: int, most: int) -> bool:
	return (v is int or v is float and is_finite(v) and v == floorf(v)) and v >= least and v <= most


static func number(v: Variant, least: float, most: float) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and v >= least and v <= most


## A number that has to arrive to the last bit: read back from decimals it can be off by one, and then two sides that
## did the same no longer agree. Places in a fight need no such care, they are only half as fine.
static func exact(f: float) -> String:
	var b: PackedByteArray = []
	b.resize(8)
	b.encode_double(0, f)
	return b.hex_encode()


## The number again, or -1.0 when it is none between 0 and the most there can be.
static func inexact(v: Variant, most: float) -> float:
	if not v is String or (v as String).length() != 16 or not (v as String).is_valid_hex_number():
		return -1.0
	var f: float = (v as String).hex_decode().decode_double(0)
	return f if is_finite(f) and f >= 0.0 and f <= most else -1.0


## Names out of the tables and ids of people. Nothing a player types.
static func word(v: Variant) -> bool:
	if not v is String or (v as String).length() > 48:
		return false
	for c: String in v:
		if not (c >= "a" and c <= "z" or c >= "A" and c <= "Z" or c >= "0" and c <= "9" or c in ["_", "-", ":", ".", " ", "'"]):
			return false
	return true


## Arguments as they go up the line.
static func pack(args: Array) -> Array:
	return args.map(func(a: Variant) -> Variant: return _pack_plan(a) if a is Dictionary else exact(a) if a is float else a)


static func _pack_plan(p: Dictionary) -> Dictionary:
	if p.is_empty():
		return {}
	if not p.has("formation"):             # a layout of the base, see Layout
		var out: Dictionary = {}
		for key: String in p:
			out[key] = [p[key]["ward"], roundi(p[key]["at"].x * 100.0), roundi(p[key]["at"].y * 100.0), roundi(rad_to_deg(p[key]["yaw"]))]
		return out
	return {"formation": p["formation"], "aggro": p["aggro"], "groups": (p["groups"] as Array).map(func(g: Dictionary) -> Dictionary:
		return {"heroes": g["heroes"], "ambush": g["ambush"], "path": (g["path"] as Array).map(func(v: Vector2) -> Array: return [v.x, v.y])})}


## {why: "" or what is wrong, args: ready for GameSession}
static func open(command: Variant, raw: Variant) -> Dictionary:
	if not command is String or not COMMANDS.has(command):
		return {"why": "There is no such command", "args": []}
	var kinds: Array = COMMANDS[command]
	if not raw is Array or (raw as Array).size() != kinds.size():
		return {"why": "That command needs something else", "args": []}
	var args: Array = []
	for i: int in kinds.size():
		var v: Variant = _read(kinds[i], raw[i])
		if v == null:
			return {"why": "That command needs something else", "args": []}
		args.append(v)
	return {"why": "", "args": args}


static func _read(kind: String, v: Variant) -> Variant:
	match kind:
		"word":
			return v if word(v) else null
		"text":
			return v if v is String and (v as String).length() <= 60 else null
		"line":
			return v if v is String and (v as String).length() <= 100 else null
		"look":
			return v if v is String and (v == "" or not StarLook.read((v as String).left(201)).is_empty()) else null
		"count":
			return int(v) if whole(v, 0, MOST) else null
		"share":
			return inexact(v, 1.0) if inexact(v, 1.0) >= 0.0 else null
		"gear":
			return v if v is String and (ForgeEngine.NAMES.has(v) or ForgeEngine.is_armour(v)) else null
		"week":                                # this one, or the one next to it where a clock is off
			return int(v) if whole(v, 0, MOST) and absi(int(v) - Weekly.number(Time.get_unix_time_from_system())) <= 1 else null
		"flag":
			return v if v is bool else null
		"people":
			return _people(v)
		"words":
			return _words(v)
		"plan":
			return _plan(v)
		"laid":
			return _laid(v)
		"garden":
			if not v is Array or (v as Array).size() > 100:
				return null
			var out: Array[Dictionary] = Garden.read_all(v)
			return out if out.size() == (v as Array).size() else null
	return null


static func _words(v: Variant) -> Variant:
	if not v is Array or (v as Array).size() > 64 or not (v as Array).all(word):
		return null
	var out: Array[String] = []
	out.assign(v)
	return out


static func _people(v: Variant) -> Variant:
	if not v is Array or (v as Array).size() > 5 or not (v as Array).all(word):
		return null
	var out: Array[String] = []
	out.assign(v)
	return out


## Built anew as well. Whether the houses may stand there is for the rules.
static func _laid(v: Variant) -> Variant:
	if not v is Dictionary or (v as Dictionary).size() > 40:
		return null
	var out: Dictionary = {}
	for key: Variant in v:
		var at: Variant = v[key]
		if not key is String or not word((key as String).replace("/", "")) or not at is Array or (at as Array).size() != 4 or not whole(at[0], 0, Layout.AWAY) \
				or not whole(at[1], -100000, 100000) or not whole(at[2], -100000, 100000) or not whole(at[3], -35, 35):
			return null
		out[key] = Layout.place(int(at[0]), int(at[1]), int(at[2]), int(at[3]))
	return out


## Built anew from what is known, so that nothing else comes along.
static func _plan(v: Variant) -> Variant:
	if not v is Dictionary:
		return null
	if (v as Dictionary).is_empty():
		return {}
	var formation: Variant = v.get("formation")
	var groups: Variant = v.get("groups")
	var aggro: Variant = v.get("aggro")
	if not formation is String or not CombatSimulator.FORMATIONS.has(formation) or not groups is Array or (groups as Array).size() > 5 or not aggro is Dictionary or (aggro as Dictionary).size() > 5:
		return null
	var out: Array[Dictionary] = []
	for g: Variant in groups:
		if not g is Dictionary or not g.get("ambush") is bool or not g.get("path") is Array or (g["path"] as Array).size() > PATH:
			return null
		var who: Variant = _people(g.get("heroes"))
		if who == null:
			return null
		var path: Array[Vector2] = []
		for at: Variant in g["path"]:
			if not at is Array or (at as Array).size() != 2 or not number(at[0], -PLACE, PLACE) or not number(at[1], -PLACE, PLACE):
				return null
			path.append(Vector2(at[0], at[1]))
		out.append({"heroes": who, "path": path, "ambush": g["ambush"]})
	for id: Variant in aggro:
		if not word(id) or not word(aggro[id]):
			return null
	return {"formation": formation, "groups": out, "aggro": (aggro as Dictionary).duplicate()}


## "" when these are orders somebody could have given, in a possible order. What they do is for the rules to say.
static func orders_problem(orders: Variant, from_tick: int, to_tick: int) -> String:
	const NO: String = "That is not an order"
	if not orders is Array:
		return NO
	var last: int = from_tick
	for o: Variant in orders:
		if not o is Array or (o as Array).size() < 2 or not whole(o[0], last, to_tick) or not o[1] is String or not FightRecord.ORDERS.has(o[1]):
			return NO
		last = int(o[0])
		var shape: String = FightRecord.ORDERS[o[1]]
		if (o as Array).size() != shape.length() + 2:
			return NO
		for i: int in shape.length():
			if not (number(o[i + 2], -PLACE, PLACE) if shape[i] == "n" else word(o[i + 2])):
				return NO
	return ""
