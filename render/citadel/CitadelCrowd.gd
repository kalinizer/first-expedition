class_name CitadelCrowd extends Node3D
## Walks everyone to wherever their current activity happens and draws them doing it: at the anvil, in
## bed, on a bench, nose to nose. Only for show: it reads the session and never changes it.

const WALK: float = 1.9
const SILL: Vector3 = Vector3(-12.6, 0.0, 15.4)      # where the row of finds stands, on open ground south of the plaza
const SIZE: float = 1.18               # a little larger than life, or nobody can be told apart on a phone
const OVER_HEAD: float = 3.75 * MasterCamera.SHORTER           # figures are drawn tall for a camera that looks down on them, so this is above their hair
const SCARF_UNDER: float = 1.68        # from there down to the neck and to the brow, measured on the figure in a picture
const BAND_UNDER: float = 1.38
const STROLL: float = 24.0             # how long before somebody out for a walk goes to look at something else
const LONG_WAY: float = 7.0            # whoever has further to go than this many seconds walks faster, never above HURRY
const HURRY: float = 1.35
const APART: float = 0.62              # nobody stands nearer to somebody else than this
const NEARER: float = 0.74             # old friends who stand side by side close up to this, and no strangers do
const WITHIN: float = 2.3              # friends standing this far apart or less step toward each other
const TO_SUPPER: float = 1.7           # nobody dawdles to the table
const EVENING: Array[int] = [16, 20, 21]
const LEISURE: Array[String] = ["Talk", "Stroll", "Own", "Brood", "Lounge"]
const FIRE: Vector3 = Vector3(-5.6, LOW, 11.8)
## Where the half done work of each post lies, by the first standing place of what is done there.
const WORK_AT: Dictionary = {"barracks": "Lounge", "yard": "Train", "smithy": "Craft", "mess": "Cook", "infirmary": "Heal", "workshop": "Build", "altar": "Compose", "tactics": "Study", "arena": "Spar", "dig": "Dig"}
const PIPS: Dictionary = {"sweat": 0, "spark": 1, "eye": 2, "quarrel": 3, "sleep": 4, "bowl": 5, "pot": 6, "swords": 7, "words": 8, "candle": 9, "cloud": 10,
	"letter": 11, "seat": 12, "cross": 13, "shovel": 14, "saw": 15, "gem": 16, "map": 17, "book": 18, "no": 19}
## What floats, small, over whoever does it. The larger marks are for what the Master can do something about, and take its place.
const SIGNS: Dictionary = {"Train": "swords", "Craft": "spark", "Cook": "pot", "Eat": "bowl", "Rest": "seat", "Heal": "cross", "Talk": "words", "Mourn": "candle",
	"Duel": "quarrel", "Brood": "cloud", "Petition": "letter", "Build": "saw", "Compose": "gem", "Dig": "shovel", "Study": "map", "Spar": "swords", "Own": "spark", "Help": "sweat", "Stroll": "eye"}
const ABED: float = 0.80               # a head on a pillow, smaller than one on its feet, because beds are

const LOW: float = ThreeTerraceCitadel.LOW
const MID: float = ThreeTerraceCitadel.MID
const HIGH: float = ThreeTerraceCitadel.HIGH

## Standing places by activity: where, which way they face, and what they do there. First free one wins.
## Places come in pairs where two people belong together.
const SPOTS: Dictionary = {
	"Train": [[Vector3(2.1, LOW, 10.35), Vector2(1, -0.15), "dummy"], [Vector3(4.1, LOW, 10.35), Vector2(1, -0.15), "dummy"], [Vector3(7.9, LOW, 10.35), Vector2(-1, -0.15), "dummy"],
		[Vector3(2.75, LOW, 13.0), Vector2(1, 0.1), "pair"], [Vector3(4.75, LOW, 13.0), Vector2(-1, 0.1), "pair"], [Vector3(5.5, LOW, 12.1), Vector2(1, 0.1), "pair"], [Vector3(7.45, LOW, 12.1), Vector2(-1, 0.1), "pair"]],
	"Lesson": [[Vector3(2.6, LOW, 14.9), Vector2(1, 0.1), "talk"], [Vector3(4.5, LOW, 14.9), Vector2(-1, 0.1), "pair"], [Vector3(5.7, LOW, 14.9), Vector2(1, 0.1), "talk"], [Vector3(7.6, LOW, 14.9), Vector2(-1, 0.1), "pair"]],      # whoever teaches first, then the pupil
	"Duel": [[Vector3(4.4, LOW, 12.2), Vector2(1, 0.1), "stand"], [Vector3(5.2, LOW, 12.2), Vector2(-1, 0.1), "stand"]],      # they square up; nobody swings
	"Spar": [[Vector3(-9.4, HIGH + 0.15, -24.1), Vector2(1, 0.1), "pair"], [Vector3(-7.45, HIGH + 0.15, -24.1), Vector2(-1, 0.1), "pair"],
		[Vector3(-9.6, HIGH, -27.5), Vector2(0.4, 1), "sit"], [Vector3(-7.4, HIGH, -27.5), Vector2(-0.4, 1), "sit"]],
	# A smith stands a pace and a hammer's length off: nearer than that a foot is in the stump under the anvil, or in the table
	"Craft": [[Vector3(32.05, MID, -21.75), Vector2(1, -0.15), "hammer"], [Vector3(34.4, MID, -22.5), Vector2(0.2, -1), "stoke"], [Vector3(30.65, MID, -20.05), Vector2(0, -1), "hammer"], [Vector3(34.45, MID, -20.65), Vector2(1, -0.35), "hammer"]],
	"Cook": [[Vector3(7.9, MID, -22.9), Vector2(0.1, -1), "stir"], [Vector3(10.2, MID, -23.4), Vector2(0.1, -1), "chop"], [Vector3(6.4, MID, -22.9), Vector2(-0.5, -1), "chop"]],
	"Build": [[Vector3(25.9, MID, -21.2), Vector2(0.3, -1), "saw"], [Vector3(28.0, MID, -22.2), Vector2(0.1, -1), "stir"], [Vector3(27.4, MID, -20.5), Vector2(1, 0.1), "chop"]],
	"Compose": [[Vector3(13.6, MID + 0.16, -17.7), Vector2(1, -0.6), "chant"], [Vector3(16.0, MID + 0.16, -17.7), Vector2(-1, -0.6), "chant"]],
	"Dig": [[Vector3(-1.1, 0, 1.0), Vector2(1, -0.4), "dig"], [Vector3(1.2, 0, 0.9), Vector2(-1, -0.4), "dig"], [Vector3(0.1, 0, 1.5), Vector2(0.2, -1), "dig"], [Vector3(-2.0, 0, 0.1), Vector2(1, 0), "dig"]],
	"Study": [[Vector3(-23.7, HIGH, -20.6), Vector2(0.1, -1), "read"], [Vector3(-25.2, HIGH, -21.7), Vector2(1, 0.1), "read"], [Vector3(-22.2, HIGH, -21.7), Vector2(-1, 0.1), "read"]],
	"Eat": [[Vector3(6.0, MID, -21.72), Vector2(0.3, 1), "eat"], [Vector3(7.6, MID, -21.72), Vector2(-0.3, 1), "eat"], [Vector3(9.3, MID, -21.72), Vector2(0.3, 1), "eat"], [Vector3(10.9, MID, -21.72), Vector2(-0.3, 1), "eat"],
		[Vector3(6.8, MID, -20.28), Vector2(0.3, -1), "eat"], [Vector3(10.1, MID, -20.28), Vector2(-0.3, -1), "eat"], [Vector3(6.1, MID, -20.28), Vector2(0.3, -1), "eat"], [Vector3(9.2, MID, -20.28), Vector2(-0.3, -1), "eat"]],
	"Heal": [[Vector3(13.65, MID, -24.5), Vector2(0.1, 1), "cot"], [Vector3(14.8, MID, -24.5), Vector2(0.1, 1), "cot"], [Vector3(15.95, MID, -24.5), Vector2(0.1, 1), "cot"], [Vector3(14.0, MID, -22.5), Vector2(0.6, 1), "sit"], [Vector3(15.6, MID, -22.5), Vector2(-0.6, 1), "sit"]],
	"Lounge": [[Vector3(-6.75, LOW, 12.5), Vector2(1, -0.2), "sit"], [Vector3(-4.45, LOW, 12.6), Vector2(-1, -0.2), "sit"], [Vector3(-5.7, LOW, 10.95), Vector2(0.2, 1), "sit"], [Vector3(-4.9, LOW, 10.95), Vector2(-0.2, 1), "sit"],
		[Vector3(30.4, MID, -16.25), Vector2(-0.3, 1), "sit"], [Vector3(11.0, LOW, 14.4), Vector2(-0.4, 1), "sit"], [Vector3(13.0, LOW, 14.4), Vector2(0.4, 1), "sit"], [Vector3(1.6, LOW, 14.3), Vector2(-0.4, 1), "sit"], [Vector3(-10.6, LOW, 13.2), Vector2(0.5, 1), "sit"]],
	# The same benches. Whoever stood here would stand on them
	"Own": [[Vector3(-4.9, LOW, 10.95), Vector2(-0.2, 1), "sit"], [Vector3(30.4, MID, -16.25), Vector2(-0.3, 1), "sit"], [Vector3(11.0, LOW, 14.4), Vector2(-0.4, 1), "sit"],
		[Vector3(13.0, LOW, 14.4), Vector2(0.4, 1), "sit"], [Vector3(1.6, LOW, 14.3), Vector2(-0.4, 1), "sit"], [Vector3(-10.6, LOW, 13.2), Vector2(0.5, 1), "sit"]],
	"Talk": [[Vector3(-1.4, LOW, 10.4), Vector2(1, 0.2), "talk"], [Vector3(-0.2, LOW, 10.5), Vector2(-1, 0.2), "talk"], [Vector3(27.0, MID, -17.8), Vector2(1, 0.2), "talk"], [Vector3(28.2, MID, -17.7), Vector2(-1, 0.2), "talk"],
		[Vector3(33.9, MID, -18.1), Vector2(0.3, 1), "talk"], [Vector3(35.1, MID, -18.2), Vector2(-0.8, 0.5), "talk"], [Vector3(-9.6, LOW, 8.6), Vector2(1, 0.2), "talk"], [Vector3(-8.4, LOW, 8.7), Vector2(-1, 0.2), "talk"],
		[Vector3(9.6, LOW, 10.0), Vector2(0.2, 1), "talk"], [Vector3(9.5, LOW, 11.3), Vector2(0.2, -1), "talk"]],
	"Mourn": [[Vector3(-7.9, LOW, 8.0), Vector2(0.2, -1), "kneel"], [Vector3(-6.4, LOW, 8.1), Vector2(-0.2, -1), "kneel"], [Vector3(-9.1, LOW, 7.9), Vector2(0.4, -1), "kneel"], [Vector3(-5.2, LOW, 7.8), Vector2(-0.4, -1), "kneel"]],
	"Brood": [[Vector3(-17.0, LOW, 8.4), Vector2(1, 0.4), "sit"], [Vector3(37.4, MID, -19.1), Vector2(-1, 0.4), "stand"], [Vector3(4.6, MID, -18.6), Vector2(1, 0.4), "sit"], [Vector3(9.3, LOW, 7.2), Vector2(0.4, 1), "sit"], [Vector3(16.6, LOW, 14.5), Vector2(0.6, 1), "stand"]],
	"Petition": [[Vector3(-19.7, HIGH, -22.1), Vector2(0.1, -1), "kneel"], [Vector3(-18.3, HIGH, -22.1), Vector2(-0.1, -1), "kneel"], [Vector3(-19.0, HIGH, -20.9), Vector2(0.1, -1), "stand"]],
}
## The same, for people who live on the High Keep.
const KEEP_SPOTS: Dictionary = {
	"Lounge": [[Vector3(-31.3, HIGH, -24.25), Vector2(0.3, 1), "eat"], [Vector3(-30.3, HIGH, -24.25), Vector2(-0.3, 1), "eat"], [Vector3(-26.8, HIGH, -23.25), Vector2(-0.6, 1), "sit"], [Vector3(-28.4, HIGH, -22.7), Vector2(-1, 0.4), "talk"]],
	"Talk": [[Vector3(-28.6, HIGH, -20.4), Vector2(1, 0.3), "talk"], [Vector3(-27.4, HIGH, -20.3), Vector2(-1, 0.3), "talk"], [Vector3(-12.6, HIGH, -20.4), Vector2(1, 0.4), "talk"], [Vector3(-9.8, HIGH, -20.5), Vector2(-1, 0.4), "talk"]],
}

## Buildings nobody goes into, so they are no rooms: how far to the sides of their middle, and behind it, they hide somebody.
const SOLID: Dictionary = {"promotion": Vector2(4.2, 8.5), "memorial": Vector2(2.4, 5.0)}
## Whose ground each kind of standing place belongs to.
const BELONGS: Dictionary = {"Build": "workshop", "Compose": "altar", "Study": "tactics", "Spar": "arena"}

var figures: LiveFigures
var marks: GroundMarks
var sparks: Sparks
var citadel: ThreeTerraceCitadel
var lifted: String = ""                # hero being dragged
var _laughed: float = -60.0
var shade: Dictionary = {}             # somebody dead, for the film of their life: {h: HeroData, at, face, doing, t}
var lifted_at: Vector3
var selected: String = ""
var actors: Dictionary = {}            # hero id -> {pos, path, spot, goal, state, t, face, do}
var arrivals: Dictionary = {}          # hero id -> seconds since the light brought them
var _pips: MultiMesh
var _lived: float = 0.0               # lobby seconds so far: every movement goes by this, so all of them keep the speed the Master chose
var _read: float = 0.0                # real seconds in which time was running: words stay as long as it takes to read them
var _pip_rows: Array[Array] = []
var _night: bool = false
var _worn: Dictionary = {}             # hero id -> {until, row, base, by_job}: what they wear, worked out twice a second, not sixty times
var _feuds_in: float = 0.0
var _lessons: Dictionary = {}          # hero id -> its place in "Lesson" above, or -1 for a lesson at a post
var _said: Dictionary = {}             # hero id -> the words over their head
var _talk: Dictionary = {}             # two people speaking to each other: {who: [id, id], lines, at, left}. One pair at a time
var feelings: HomeFeelings = HomeFeelings.new()
var _touched: String = ""
var _quiet: float = 6.0                # seconds until somebody may begin
var _board: SupperBoard
var _tones: Dictionary = {}              # id -> what colour they are in a puddle
var household: HouseholdView = HouseholdView.new()
var _air: Fx                           # breath, once it is cold
var _steam_in: float = 0.0
var _lamp_with: String = ""            # who has the lamp tonight
var things: HandThings = HandThings.new()        # bowls, cups, cloth
var home_life: HomeLife = HomeLife.new()          # the fire, the roofs, the watch and the tub, see Hearth
var _seats: Dictionary = {}            # hero id -> seat, while the table is laid
var _visits: Dictionary = {}           # hero id -> {kind: "stop" or "sit", at, face}, see Visits
var _habits: Dictionary = {}           # hero id -> their habits, as rows of data/mannerisms.json
var _asked_at: String = ""             # what the three above were worked out for
var _scarves: Dictionary = {}          # hero id -> the ring round their neck, of somebody dead
var _work: Node3D                      # what the dead left half done
var _signs: Node3D                     # the places that go by a dead name
var _sill: Node3D                      # one thing from every floor, in a row
var _on_sill: int = 0
var _laughing: String = ""             # who laughs this hour
var _laugh: Label3D
var _left_out: Array[Dictionary] = []  # {node, hour}: what somebody dropped where they stopped working
var _bands: Dictionary = {}            # hero id -> the band on their arm while they mourn
var _greeted: Dictionary = {}          # "a|b" -> the day they last greeted each other
var _greeting: Dictionary = {}         # hero id -> [movement, seconds into it]: how they greet whom they begin to talk to
var _wraps: Dictionary = {}            # hero id -> the cloth round their head since they nearly died
var _heard_at: float = -10.0           # when the last habit was heard, so that a full yard is not a din
static var _heard: Dictionary = {}     # exchange id -> when, so that an hour goes by before it is said again. Outlives a rebuilt base


func _ready() -> void:
	marks = GroundMarks.new()
	add_child(marks)
	figures = LiveFigures.new()
	figures.out_of_sight = true
	figures.patient = true
	add_child(figures)
	sparks = Sparks.new()
	add_child(sparks)
	_board = SupperBoard.new()
	add_child(_board)
	add_child(home_life)
	household.crowd = self
	add_child(household)
	add_child(things)
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2.ONE
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/pips.gdshader")
	m.set_shader_parameter("pips", load("res://assets/pips.png"))
	m.set_shader_parameter("count", float(PIPS.size()))
	q.material = m
	_pips = MultiMesh.new()
	_pips.transform_format = MultiMesh.TRANSFORM_3D
	_pips.use_custom_data = true
	_pips.mesh = q
	_pips.instance_count = 48
	_pips.visible_instance_count = 0
	_pips.custom_aabb = AABB(Vector3(-80, -5, -80), Vector3(160, 40, 160))
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = _pips
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	add_child(ToldWall.new())            # what people say, on the cloth behind the fire. Nothing while Salin is off


func _stage() -> ThreeTerraceCitadel:
	if citadel == null or not is_instance_valid(citadel):
		for c: Node in get_parent().get_children():
			if c is ThreeTerraceCitadel and not c.is_queued_for_deletion():
				citadel = c
	return citadel


func welcome(id: String) -> void:
	let_go()
	arrivals[id] = 0.0
	var p: Vector3 = ThreeTerraceCitadel.PADS["plaza"]["at"] + Vector3(0, 0.28, 0)
	actors[id] = _actor(p)
	actors[id]["hold"] = 9.0
	actors[id]["new"] = true               # empty-handed, and not going anywhere yet


## Whoever was just welcomed may go and find a bed.
func let_go() -> void:
	for a: Dictionary in actors.values():
		if a.has("new"):
			a["hold"] = 0.0
			a.erase("new")


func _actor(p: Vector3) -> Dictionary:
	return {"pos": p, "path": [], "lane": 0.0, "pace": 1.0, "spot": Vector3.INF, "goal": "", "state": "idle", "t": randf() * 3.0, "face": Vector2(1, 1), "look": Vector2(1, 1),
		"hold": 0.0, "do": "stand", "beat": randf() * 2.0, "mate": ""}


## Somebody who is still walking to where they belong now.
func on_the_way(id: String) -> bool:
	return actors.has(id) and not (actors[id]["path"] as Array).is_empty()


## Everyone jumps to where they should be. Used after time has been skipped.
func settle() -> void:
	for id: String in actors:
		actors[id]["goal"] = ""
		actors[id]["snap"] = true


# ------------------------------------------------------------------ where to go

## Which list of places fits this person now. Resting means bed at night and a seat by day.
func _wish(h: HeroData) -> String:
	if _seats.has(h.hero_id):
		return "Supper %d" % _seats[h.hero_id]
	if _visits.has(h.hero_id):
		if _visits[h.hero_id]["kind"] == "bed":
			return "Sleep"
		if _visits[h.hero_id]["kind"] == "carry" and actors.has(h.hero_id):
			var c: Dictionary = actors[h.hero_id]
			if (c["path"] as Array).is_empty() and str(c["goal"]).begins_with("Carry"):        # there, and back again for more
				c["trip"] = int(c.get("trip", 0)) + 1
				c["hold"] = 0.9
			return "Carry %d" % int(c.get("trip", 0))
		return "Visit %s %s" % [_visits[h.hero_id]["kind"], _visits[h.hero_id]["at"]]
	if not Selves.sick(h).is_empty():
		return "Sleep"
	if _evening_out(h):
		return "Lanterns"
	var saver: String = _beside(h)
	if saver != "":
		return "Beside %s %s" % [saver, actors[saver]["spot"]]
	if h.activity == "Rest":
		return "Sleep" if _night or h.fatigue > 70.0 else "Lounge"
	var seat: int = _lessons.get(h.hero_id, -1)
	if seat >= 0 and seat < SPOTS["Lesson"].size():
		return "Lesson"
	if h.activity == "Help" and actors.has(str(h.doing.get("with", ""))):      # wherever they are, and after them when they move
		return "Help %s %s" % [h.doing["with"], actors[h.doing["with"]]["spot"]]
	if h.activity == "Stroll":
		return "Stroll %d" % (int(_lived / STROLL + h.summon_index * 0.37) % 1000)
	return h.activity


func _beds(h: HeroData) -> Array:
	var out: Array = []
	var s: GameSession = GameState.session
	if h.terrace >= 3 and s.citadel.level("quarters") > 0:
		var places: int = mini(10, 5 * s.citadel.level("quarters"))
		for i: int in places:            # the bunks above first, where people can be seen
			out.append([FacilityBuilder.suite_at((i + 5) % 10 if places > 5 else i), FacilityBuilder.foot_of(FacilityBuilder._suite((i + 5) % 10 if places > 5 else i)), "sleep"])
	var cap: int = mini(20, s.citadel.housing_cap())
	var rough: Array = []
	for i: int in cap:
		var bed: Array = [FacilityBuilder.bed_at(i), FacilityBuilder.foot_of(FacilityBuilder._bed(i)), "sleep"]
		if i < 8 and i + 8 < cap:
			rough.append(bed)            # under a bunk: taken last, because nobody can be seen there
		else:
			out.append(bed)
	return out + rough


## A list of standing places, moved along with whatever building it belongs to.
static func moved(table: Dictionary, wish: String) -> Array:
	var out: Array = []
	for s: Array in table.get(wish, []):
		var at: Vector3 = s[0]
		var by: Vector3 = ThreeTerraceCitadel.shift(str(BELONGS.get(wish, "")))
		if table == KEEP_SPOTS and at.x < -24.0:              # the seats and the doorstep of the Quarters
			by = ThreeTerraceCitadel.shift("quarters")
		var to: Vector3 = at + by + ThreeTerraceCitadel.ward_offset(at)
		if to.y > -10.0:                                      # its building stands somewhere
			out.append([to, ThreeTerraceCitadel.turned(at, s[1]), s[2]])
	return out


## Every place under the open sky where somebody sits down and no furniture of a building stands under them.
static func open_seats() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for s: Array in moved(SPOTS, "Lounge") + moved(SPOTS, "Own") + moved(SPOTS, "Brood") + moved(KEEP_SPOTS, "Lounge"):
		if s[2] == "sit" and not _too_close(s[0], out, 0.3):
			out.append(s[0])
	return out


## Their own bed as a standing place, or [].
func _bed_of(id: String) -> Array:
	var h: HeroData = GameState.session.hero(id)
	if h == null or h.cot < 0:
		return []
	var beds: Array = _beds(h)
	return beds[h.cot % 100] if h.cot % 100 < beds.size() else []


func _places(h: HeroData, wish: String) -> Array:
	if wish == "Sleep":
		return _beds(h)
	if wish == "Lesson":
		return [moved(SPOTS, wish)[_lessons[h.hero_id]]]
	var out: Array = []
	if h.terrace >= 3 and KEEP_SPOTS.has(wish):
		out.append_array(moved(KEEP_SPOTS, wish))
	if wish == "Dig":
		var c: Vector3 = ThreeTerraceCitadel.PADS["dig"]["at"]
		if c.y < -1.0:
			return moved(SPOTS, "Lounge")
		for s: Array in SPOTS["Dig"]:
			out.append([c + (s[0] as Vector3), s[1], s[2]])
		return out
	out.append_array(OutlandBuilder.spots(wish))
	if wish in ["Rest", "Lounge", "Own"] or not SPOTS.has(wish):        # a bench somebody put there for them is what they take first
		for s: Array in Garden.seats(ThreeTerraceCitadel.garden):
			out.append([Vector3(s[1].x, ThreeTerraceCitadel.FLOOR[s[0]], s[1].y), s[2], "sit"])
	out.append_array(moved(SPOTS, wish if SPOTS.has(wish) else "Lounge"))
	return out


func _spot_for(h: HeroData, wish: String) -> Array:
	if wish.begins_with("Supper "):
		var seat: Dictionary = _board.seat(_seats[h.hero_id])
		return [seat["at"], seat["face"], "eat"]
	if wish.begins_with("Carry "):
		var c: Dictionary = _visits[h.hero_id]
		return [c["at"] if int(wish.get_slice(" ", 1)) % 2 == 0 else c["to"], Vector2(0.2, 1).normalized(), "stand"]
	if wish.begins_with("Visit "):
		var v: Dictionary = _visits[h.hero_id]
		return [v["at"], v["face"], v.get("do", "stand" if v["kind"] == "stop" else "sit")]
	var taken: Array[Vector3] = []
	for other: String in actors:
		if other != h.hero_id:
			taken.append(actors[other]["spot"])
	for other: String in _visits:          # nobody takes the seat somebody is on the way to
		if other != h.hero_id:
			taken.append(_visits[other]["at"])
	if wish == "Lanterns":
		var by: Vector3 = ThreeTerraceCitadel.lantern_at(0)
		return [_near(by + Vector3((h.summon_index % 5 - 2) * 0.9, 0, 0.9), taken), Vector2(0.1, -1), "stand"]
	if wish.begins_with("Beside "):
		var to: Vector3 = actors[h.carried_by]["spot"]
		var at: Vector3 = _near(to + Vector3(0.7, 0, 0.1), taken)
		return [at, Vector2(0.15, 1).normalized(), "stand"]
	if wish.begins_with("Help "):
		var by: Vector3 = actors[h.doing["with"]]["spot"]
		var at: Vector3 = _near(by, taken)
		return [at, Vector2(by.x - at.x, by.z - at.z).normalized(), "talk"]
	if wish.begins_with("Stroll "):                    # a turn round the places worth looking at, not back and forth between two
		var all: Array = (moved(SPOTS, "Brood") + moved(SPOTS, "Talk") + moved(SPOTS, "Mourn")).filter(func(e: Array) -> bool: return e[2] != "sit")
		for i: int in all.size():
			var see: Array = all[(int(wish.get_slice(" ", 1)) * 5 + h.summon_index * 3 + i) % all.size()]
			if not _too_close(see[0], taken, APART) and not _behind_a_house(see[0]):
				return [see[0], see[1], "stand"]
	if wish == "Sleep" and h.cot >= 0:                     # their own bed, the one they were given
		var beds: Array = _beds(h)
		var n: int = h.cot % 100
		if n < beds.size() and not _too_close(beds[n][0], taken, APART):
			return beds[n]
	var free: Array = _places(h, wish).filter(func(s: Array) -> bool:
		return not _too_close(s[0], taken, APART) and not ThreeTerraceCitadel.on_laid(s[0]) and not (s[2] in ["talk", "stand"] and _behind_a_house(s[0])) and not _kept_from(h, s))
	if not free.is_empty():
		return _beside_a_friend(h, free)
	# No place left: stand near it, where nobody else does
	var by_it: Array = _places(h, wish)
	if by_it.is_empty() or by_it[0][2] == "talk":      # nothing to stand beside: not all in one heap, but here and there where they can be seen
		by_it = (moved(SPOTS, "Talk") + moved(SPOTS, "Lounge") + moved(SPOTS, "Mourn")).filter(func(e: Array) -> bool: return not _behind_a_house(e[0]))
		if by_it.is_empty():
			by_it = moved(SPOTS, "Talk")
		by_it = [by_it[h.summon_index % by_it.size()]]
	return [_near(by_it[0][0], taken), Vector2(1.0 if h.summon_index % 2 == 0 else -1.0, 0.6),
		"sleep_rough" if wish == "Sleep" else "stand"]


## The nearest free ground to a place, outside the walls and clear of the things people walk around.
static func _near(home: Vector3, taken: Array[Vector3]) -> Vector3:
	var ward: int = ThreeTerraceCitadel.terrace_of(home)
	for ring: int in range(2, 16):
		for i: int in ring * 6:
			var way: Vector2 = Vector2.from_angle(TAU * i / (ring * 6.0) + PI / 2.0) * ring * 0.95
			var at: Vector3 = Vector3(home.x + way.x, ThreeTerraceCitadel.FLOOR[ward], home.z + way.y)
			if ThreeTerraceCitadel.on_ward(at + Vector3(signf(way.x), 0, signf(way.y)), ward) and ThreeTerraceCitadel.terrace_of(at) == ward \
					and absf(ThreeTerraceCitadel.height_at(at.x, at.z) - at.y) < 0.01 and ThreeTerraceCitadel._room_of(at) < 0 \
					and not ThreeTerraceCitadel.ROUND.any(func(o: Dictionary) -> bool: return Vector2(at.x - o["at"].x, at.z - o["at"].z).length() < float(o["r"]) + 0.3) \
					and not _too_close(at, taken, 0.9) and not _behind_a_house(at) and not ThreeTerraceCitadel.on_laid(at):
				return at
	return home


## The camera always looks from the same side, so whoever stands close behind a building is not seen at all.
static func _behind_a_house(at: Vector3) -> bool:
	for id: String in SOLID:
		var off: Vector3 = (ThreeTerraceCitadel.PADS[id]["at"] as Vector3) - at
		if absf(off.y) < 2.0 and absf(off.x) < SOLID[id].x and off.z > 0.0 and off.z < SOLID[id].y:
			return true
	return ThreeTerraceCitadel._room_of(at) < 0 and [1.0, 2.0, 3.0, 4.0].any(func(off: float) -> bool: return ThreeTerraceCitadel._room_of(at + Vector3(0, 0, off)) >= 0)


static func _too_close(at: Vector3, taken: Array[Vector3], least: float) -> bool:
	return taken.any(func(o: Vector3) -> bool: return absf(o.y - at.y) < 2.0 and Vector2(o.x - at.x, o.z - at.z).length() < least)


# ------------------------------------------------------------------ supper, grief and friends

## Who sits where at supper, who has stopped for somebody, and what habits people have. Worked out again only when the hour or the
## house has changed.
func _look_around(s: GameSession) -> void:
	var now: String = "%d %d %d %d %d %d %s" % [SupperBoard._looks_like(), s.get_instance_id(), s.clock.hours, s.heroes.size(), s.memorial.fallen.size(), s.mourning.size(), ThreeTerraceCitadel.dimension]
	if now == _asked_at:
		return
	_asked_at = now
	_habits.clear()
	_laughing = ""
	for h: HeroData in s.heroes:
		_habits[h.hero_id] = Mannerisms.of(s, h).map(func(id: String) -> Dictionary: return Mannerisms.row(id)) + [Quirks.knack(s, h)]
		var noisy: Dictionary = Selves.noise(s, h)
		if not (noisy.get("habit", {}) as Dictionary).is_empty():
			_habits[h.hero_id].append(noisy["habit"])
		if int(h.selves.get("laughed", -1)) == s.clock.hours:
			_habits[h.hero_id] = [{"id": "laugh", "on": "any", "doing": "laughs", "face": "sides", "every": 5, "lasts": 2.5}]
			_laughing = h.hero_id
	_seats.clear()
	var things: Array = []
	var table: Array[Dictionary] = Supper.seats(s)
	_board.lay(table.size(), Supper.per_side(table.filter(func(e: Dictionary) -> bool: return e["id"] != "").size()))
	if Supper.on(s):
		for i: int in mini(table.size(), _board.room_for()):
			var e: Dictionary = table[i]
			if e["here"]:
				_seats[e["id"]] = i
			elif e["plate"]:
				things.append([i, "plate"])
			elif e["kept_by"] != "":
				things.append([i, "cup"])
	household.look(s)
	household.guest_seat = -1
	if Household.guest(s) != null and Supper.on(s):          # an empty place, or one more at the end
		for i: int in _board.room_for():
			if i >= table.size() or table[i]["id"] == "":
				household.guest_seat = i
				break
	_board.set_out(things, Supper.on(s))
	_visits.clear()
	var stools: Array = []
	var there: Dictionary = {}      # place -> how many stop there already
	for v: Dictionary in Visits.now(s):
		var at: Vector3 = _mourning_place(s, v)
		var behind: int = int(there.get(at, 0))
		there[at] = behind + 1
		at.z += behind * 1.1        # two who mourn the same one stand one behind the other
		_visits[v["who"]] = {"kind": "stop", "at": at, "face": Vector2(0.15, -1).normalized()}
		if v["sitter"] != "":
			stools.append(at + Vector3(0.8, 0, 0.12))
			_visits[v["sitter"]] = {"kind": "sit", "at": stools[-1], "face": Vector2(-0.45, -1).normalized()}
	_board.set_stools(stools)
	var at_home: Dictionary = home_life.look(s, func(id: String) -> bool: return _visits.has(id) or _seats.has(id) or _lessons.has(id), _bed_of)
	for id: String in at_home:
		_visits[id] = at_home[id]
		for other: String in actors:       # and whoever sits there gets up
			if not at_home.has(other) and not _visits.has(other) and (actors[other]["spot"] as Vector3).distance_to(at_home[id]["at"]) < 0.5:
				actors[other]["goal"] = ""
	_lay_work(s)
	_tie_scarves(s)
	_wrap_heads(s)
	_put_signs(s)
	_set_sill(s)
	_pick_up(s)


## A plank on legs west of the benches, and on it one small thing for each floor anybody kept something from.
func _set_sill(s: GameSession) -> void:
	var n: int = mini(Selves.on_the_sill(s), 20)
	if n > 0 and not ThreeTerraceCitadel.ROUND.any(func(o: Dictionary) -> bool: return o.get("of", "") == "sill"):
		ThreeTerraceCitadel.ROUND.append({"at": SILL, "r": 1.3, "of": "sill"})      # nobody walks through it, also after a rebuild
	if n == _on_sill:
		return
	_on_sill = n
	if _sill != null:
		_sill.queue_free()
		_sill = null
	if n == 0:
		return
	var k: CitadelKit = CitadelKit.new()
	k.table(SILL, 2.4, 0.42, "planks", 0.8)
	var cloth: Array[String] = ["linen", "dark_wood", "planks"]
	for i: int in n:                         # sizes and stuffs differ, so the row is read as things and not as pegs
		var spot: Vector3 = SILL + Vector3(-1.05 + (i % 10) * 0.23, 0.83, -0.08 + (i / 10) * 0.17)
		k.drum(spot, 0.06 + 0.02 * (i % 3), 0.025 + 0.025 * ((i + 1) % 2), 0.08 + 0.05 * ((i * 5) % 3), cloth[i % 3], cloth[(i + 1) % 3], 4 + i % 4)
	_sill = k.node()
	add_child(_sill)


## A tool and a rag, left on the ground for an hour of the clock.
func _drop(at: Vector3) -> void:
	var k: CitadelKit = CitadelKit.new()
	var by: Vector3 = at + Vector3(0.45, 0, 0.25)
	k.drum(by, 0.05, 0.05, 0.08, "planks", "planks", 5)
	k.drum(by + Vector3(0.16, 0, 0.04), 0.11, 0.08, 0.05, "linen", "linen", 6)
	k.drum(by + Vector3(-0.2, 0, -0.06), 0.035, 0.035, 0.05, "dark_wood", "dark_wood", 5)
	var node: Node3D = k.node()
	add_child(node)
	_left_out.append({"node": node, "hour": GameState.session.clock.hours})
	while _left_out.size() > 12:
		(_left_out.pop_front()["node"] as Node).queue_free()


## Laughter has no recording here, so it is seen: the words over their head, and whoever stands near turns to look (see _step).
func _heard_laughing(s: GameSession) -> void:
	if _laugh == null:
		_laugh = Label3D.new()
		_laugh.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_laugh.font = UiKit.font("title")
		_laugh.font_size = 44
		_laugh.outline_size = 14
		_laugh.pixel_size = 0.014
		_laugh.text = str(Selves.table()["laugh"]["shout"])
		add_child(_laugh)
	var who: Dictionary = actors.get(_laughing, {})
	var was: bool = _laugh.visible
	_laugh.visible = not who.is_empty() and (who["path"] as Array).is_empty() and who["do"] != "sleep" and fmod(_lived, 7.0) < 2.5
	if not _laugh.visible:
		return
	if not was and _lived - _laughed > 60.0:           # once in a while, and never on a loop
		_laughed = _lived
		Sound.play("laugh", _loud(who["pos"]), randf_range(0.96, 1.04), true)
	var eye: MasterCamera = get_viewport().get_camera_3d() as MasterCamera
	_laugh.position = (who["pos"] as Vector3) + Vector3(0, OVER_HEAD * SIZE - 0.6, 0)
	_laugh.pixel_size = 0.014 * (1.0 if eye == null else clampf(eye.distance / 30.0, 0.3, 1.0))      # as speech does


func _pick_up(s: GameSession) -> void:
	for d: Dictionary in _left_out.duplicate():
		if s.clock.hours > int(d["hour"]):
			(d["node"] as Node).queue_free()
			_left_out.erase(d)


## A post with the name on it, and at the lantern whatever was brought from what killed them.
func _put_signs(s: GameSession) -> void:
	if _signs != null:
		_signs.queue_free()
	_signs = Node3D.new()
	add_child(_signs)
	var k: CitadelKit = CitadelKit.new()
	var any: bool = false
	for i: int in s.memorial.fallen.size():
		var f: Dictionary = s.memorial.fallen[i]
		if f.has("piece"):
			var lantern: Vector3 = ThreeTerraceCitadel.lantern_at(clampi(i, 0, ThreeTerraceCitadel.LANTERNS - 1))
			k.drum(lantern + Vector3(0.28, 0, 0.3), 0.09, 0.05, 0.16, "dark_wood", "linen", 5)
			any = true
		if not f.has("place"):
			continue
		for p: Dictionary in Marking.places():
			if p["id"] != f["place"]:
				continue
			var at: Vector3 = (SPOTS[p["post"]][0][0] as Vector3) + Vector3(-0.9, 0, 0.7)
			k.drum(at, 0.07, 0.07, 1.1, "dark_wood", "dark_wood", 6)
			any = true
			var tag: Label3D = Label3D.new()
			tag.text = Marking.sign_of(f)
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag.font = UiKit.font("title")
			tag.font_size = 40
			tag.outline_size = 12
			tag.pixel_size = 0.012
			tag.position = at + Vector3(0, 1.45, 0)
			_signs.add_child(tag)
	if any:
		_signs.add_child(k.node())


## What the dead left half done stands beside the place where they did it.
func _lay_work(s: GameSession) -> void:
	var k: CitadelKit = CitadelKit.new()
	var taken: Dictionary = {}
	var any: bool = false
	for w: Dictionary in Keepsake.standing(s):
		var post: String = str(WORK_AT.get(w["at"], "Lounge"))
		var n: int = int(taken.get(post, 0))
		taken[post] = n + 1
		var at: Vector3 = (SPOTS[post][0][0] as Vector3) + Vector3(-1.1 - n * 0.9, 0, -0.5)
		k.drum(at, 0.34, 0.34, 0.5, "dark_wood", "planks", 8)
		k.drum(at + Vector3(0, 0.5, 0), 0.24, 0.16, 0.14, "linen", "linen", 7)
		k.drum(at + Vector3(0.12, 0.64, 0.05), 0.07, 0.07, 0.3, "planks", "planks", 6)
		any = true
	if _work != null:
		_work.queue_free()
		_work = null
	if any:
		_work = k.node()
		add_child(_work)


func _wrap_heads(s: GameSession) -> void:
	for id: String in _wraps.keys():
		if s.hero(id) == null or Changed.kind(s.hero(id)) != "wrap":
			(_wraps[id] as Node).queue_free()
			_wraps.erase(id)
	for h: HeroData in s.heroes:
		if Changed.kind(h) == "wrap" and not _wraps.has(h.hero_id):
			_wraps[h.hero_id] = _ring(0.13, 0.19, Color("e8e2d2"))


func _ring(inner: float, outer: float, colour: Color) -> MeshInstance3D:
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = inner
	ring.outer_radius = outer
	ring.rings = 12
	ring.ring_segments = 6
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = colour
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = ring
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## On the left arm while somebody mourns, in the colour their people have for it.
func _tie_bands(s: GameSession) -> void:
	for id: String in _bands.keys():
		if not s.mourning.has(id) or not actors.has(id):
			(_bands[id] as Node).queue_free()
			_bands.erase(id)
	for id: String in s.mourning:
		var h: HeroData = s.hero(id)
		if h != null and int(s.mourning[id]) > 0 and not _bands.has(id):
			var wide: float = 0.105 if str(h.visual.get("folk", "")) != "" else 0.092          # over the sleeve of a robe, or of a coat
			_bands[id] = _ring(wide - 0.022, wide, Customs.mourns_in(s, h))
	for id: String in _bands:
		var at: Variant = figures.sleeve_of(id)
		var band: Node3D = _bands[id]
		band.visible = at != null and not actors[id]["do"] in ["sleep", "cot", "sleep_rough", "bath"]
		if at != null:
			band.transform = (at as Transform3D) * Transform3D(Basis.from_scale(Vector3(1.0, 3.2, 1.0)), Vector3.ZERO)


func _tie_scarves(s: GameSession) -> void:
	for id: String in _scarves.keys():
		var h: HeroData = s.hero(id)
		if h == null or h.wears.is_empty():
			(_scarves[id] as Node).queue_free()
			_scarves.erase(id)
	for h: HeroData in s.heroes:
		if h.wears.is_empty() or _scarves.has(h.hero_id):
			continue
		_scarves[h.hero_id] = _ring(0.08, 0.19, Carriage.colour(h.wears["visual"]))

## In front of the empty bed while it stands out, and in front of their lantern after.
func _mourning_place(s: GameSession, v: Dictionary) -> Vector3:
	if v["bed"]:
		var terrace: int = int(v["dead"]["bed"])
		var row: Array = Bearing.empty_beds(s, terrace).slice(-ThreeTerraceCitadel.MOST_EMPTY)
		var i: int = row.find(v["dead"])
		if i >= 0:
			return ThreeTerraceCitadel.EMPTY_BEDS[terrace - 1] + Vector3(i * 1.9 - 0.35, 0, 1.5)
	return ThreeTerraceCitadel.lantern_at(clampi(int(v["row"]), 0, ThreeTerraceCitadel.LANTERNS - 1)) + Vector3(-0.3, 0, 0.85)


## Whom this one keeps beside just now: whoever once got them out, when both have their time to themselves.
func _beside(h: HeroData) -> String:
	if h.carried_by == "" or not actors.has(h.carried_by) or not h.activity in LEISURE:
		return ""
	var o: HeroData = GameState.session.hero(h.carried_by)
	if o == null or not o.activity in LEISURE or o.carried_by == h.hero_id or _seats.has(o.hero_id) or _visits.has(o.hero_id):
		return ""
	return o.hero_id


## Whether this is the hour somebody with that habit goes and stands by the lanterns.
func _evening_out(h: HeroData) -> bool:
	var s: GameSession = GameState.session
	return h.activity in ["Talk", "Stroll", "Own", "Brood", "Rest", "Help"] and s.clock.hour_of_day() in EVENING and not s.memorial.fallen.is_empty() \
		and (_habits.get(h.hero_id, []) as Array).any(func(r: Dictionary) -> bool: return r.get("place", "") == "lanterns")


## A seat beside somebody who keeps it is not for just anybody.
func _kept_from(h: HeroData, spot: Array) -> bool:
	if (spot[0] as Vector3).distance_to(FIRE) < 2.4 and str(Quirks.fear(GameState.session, h).get("avoid", "")) == "fire":
		return true                           # somebody who keeps away from the open fire
	if spot[2] != "sit":
		return false
	var s: GameSession = GameState.session
	for o: HeroData in s.heroes:
		if o == h or not actors.has(o.hero_id) or actors[o.hero_id]["do"] != "sit":
			continue
		var at: Vector3 = actors[o.hero_id]["spot"]
		if absf(at.y - (spot[0] as Vector3).y) < 1.0 and at.distance_to(spot[0]) < 1.4:
			var kept: String = Supper.keeps(s, o)
			if kept != "" and kept != h.hero_id:
				return true
	return false


## Of the places that are free, the first beside a friend, and otherwise the first.
func _beside_a_friend(h: HeroData, free: Array) -> Array:
	for id: String in GameState.session.bonds.bonded_partners(h.hero_id):
		if actors.has(id):
			for s: Array in free:
				if (s[0] as Vector3).distance_to(actors[id]["spot"]) < 1.7:
					return s
	return free[0]


## Old friends who stand near each other stand nearer still. Only how they are drawn: where they walk from is where they were.
func _draw_together(s: GameSession) -> void:
	var standing: Array = actors.keys().filter(func(id: String) -> bool:
		return (actors[id]["path"] as Array).is_empty() and actors[id]["do"] in ["talk", "stand", "kneel"])
	for id: String in actors:
		actors[id]["lean_to"] = Vector3.ZERO
	for t: Dictionary in s.bonds.ties:
		if t["type"] != "bonded" or not standing.has(t["a"]) or not standing.has(t["b"]):
			continue
		var a: Dictionary = actors[t["a"]]
		var b: Dictionary = actors[t["b"]]
		var way: Vector3 = (b["pos"] as Vector3) - (a["pos"] as Vector3)
		var far: float = way.length()
		if absf(way.y) > 0.5 or far > WITHIN or far <= NEARER or a["lean_to"] != Vector3.ZERO or b["lean_to"] != Vector3.ZERO:
			continue
		var step: Vector3 = way / far * (far - NEARER) * 0.5
		if standing.any(func(o: String) -> bool: return o != t["a"] and o != t["b"] and [(a["pos"] as Vector3) + step, (b["pos"] as Vector3) - step].any(
				func(p: Vector3) -> bool: return p.distance_to(actors[o]["pos"]) < APART)):
			continue
		a["lean_to"] = step
		b["lean_to"] = -step


# ------------------------------------------------------------------ habits

## Whether a habit can show in what somebody is doing now.
static func _fits(r: Dictionary, doing: String) -> bool:
	match r["on"]:
		"table":
			return doing == "eat"
		"walk":
			return doing == "walk"
		"idle":
			return doing in ["stand", "talk"]
		"any":
			return doing in ["stand", "talk", "sit"]
	return false


## The habit that is showing this moment, or {}. Each has its own beat, and the two take turns where both could show.
func _habit_now(h: HeroData, a: Dictionary, doing: String) -> Dictionary:
	if a["mate"] != "" or a.has("new") or h.hero_id == lifted or arrivals.has(h.hero_id) or not _talk.is_empty() and (_talk["who"] as Array).has(h.hero_id):
		return {}
	var can: Array = (_habits.get(h.hero_id, []) as Array).filter(func(r: Dictionary) -> bool: return _fits(r, doing))
	if can.is_empty():
		return {}
	var offset: float = float(h.summon_index * 137 % 100) / 10.0
	var r: Dictionary = can[int((_lived + offset) / 31.0) % can.size()]
	return r if fmod(_lived + offset, float(r["every"])) < float(r["lasts"]) else {}


## Shows it: the movement, the way they face, what is heard and what flies up. What they hold is seen to by whoever draws them.
func _act_habit(h: HeroData, a: Dictionary, r: Dictionary, delta: float) -> void:
	var offset: float = float(h.summon_index * 137 % 100) / 10.0
	var t: float = fmod(_lived + offset, float(r["every"]))
	var turn: int = int((_lived + offset) / float(r["every"]))
	var started: bool = a.get("habit_turn", -1) != turn
	if started:
		a["habit_turn"] = turn
		a["knocks"] = 0
	if r.has("clip"):
		var again: float = float(r.get("repeat", 0.0))
		var nth: int = int(t / again) if again > 0.0 else 0
		if a["state"] != r["clip"] or started or nth != int(a.get("habit_nth", 0)):
			a["habit_nth"] = nth
			a["state"] = r["clip"]
			a["t"] = 0.0
	match r.get("face", ""):
		"away":
			a["face"] = Vector2(0.15, -1).normalized()
		"sides":
			a["face"] = Vector2(1.0 if int(t / 0.8) % 2 == 0 else -1.0, 0.2).normalized()
		"spin":
			a["face"] = Vector2(0.15, 1).rotated(TAU * clampf(t / float(r["lasts"]), 0.0, 1.0))
	var due: int = mini(int(r.get("knocks", 1)), 1 + int(t / 0.28))
	if delta <= 0.0 or int(a.get("knocks", 0)) >= due or not (r.has("sound") or r.has("spark")):
		return
	a["knocks"] = int(a.get("knocks", 0)) + 1
	var pos: Vector3 = a["pos"]
	var ahead: Vector3 = Vector3((a["face"] as Vector2).x, 0, (a["face"] as Vector2).y).normalized()
	if r.has("spark"):
		var where: Vector3 = {"feet": Vector3(0, 0.12, 0), "face": Vector3(0, 2.0, 0) + ahead * 0.35, "body": Vector3(0, 1.1, 0), "ahead": ahead * 0.6 + Vector3(0, 0.1, 0),
			"table": ahead * 0.55 + Vector3(0, 0.75, 0), "hand": ahead * 0.45 + Vector3(0, 1.15, 0)}[r.get("at", "hand")]
		sparks.burst(pos + where * SIZE, Color(str(r["spark"])), 5, 1.2, 0.5, 2.0 if r.get("at", "") == "face" else 6.0, 0.8)
	if r.has("sound") and _lived - _heard_at > 0.2 and _near_enough(pos):
		_heard_at = _lived
		var sound: String = str(r["sound"])
		if sound == "breath":
			sound += "_w" if LiveFigures.kind_of(_wardrobe(h)["base"]) in ["woman", "star_her"] else "_m"
		Sound.play(sound, float(r.get("quiet", -9.0)))


## Heard only from close by: over the whole home nobody hears a cup.
func _near_enough(at: Vector3) -> bool:
	var eye: MasterCamera = get_viewport().get_camera_3d() as MasterCamera
	return eye != null and eye.distance < 40.0 and eye.is_position_in_frustum(at + Vector3.UP)


## How loud something played there is from where one looks, in decibels, or -INF.
func _loud(at: Vector3) -> float:
	var eye: MasterCamera = get_viewport().get_camera_3d() as MasterCamera
	return -6.0 - eye.distance * 0.25 if eye != null and is_visible_in_tree() and _near_enough(at) else -INF


# ------------------------------------------------------------------ every frame

func _process(real: float) -> void:
	var delta: float = GameState.lobby_delta(real)
	_lived += delta
	_read += real if delta > 0.0 else 0.0
	feelings.now += real                # a hand is felt in real time, also while the lobby stands still
	var under: String = lifted if lifted != "" else selected
	if under != _touched:
		if _touched != "" and lifted == "" and actors.has(_touched):
			feelings.lay_hand(_touched)     # let go again: a last look up
		if under != "":
			feelings.lay_hand(under)
		_touched = under
	marks.begin()
	var eye: MasterCamera = get_viewport().get_camera_3d() as MasterCamera
	# Over the whole home a person is a few dozen pixels tall: their joints move on in every second picture, their place in every one
	figures.every = 2 if eye != null and eye.distance > ThreeTerraceCitadel.OVERVIEW_FROM else 1
	figures.begin()
	_pip_rows.clear()
	_sent_off = 0
	var s: GameSession = GameState.session
	var hidden: Array[Vector3] = []
	var mirrored: Array = []                 # who can be seen in a puddle
	var bolts: Array[Dictionary] = []
	if s != null and _stage() != null:
		_night = s.clock.hour_of_day() >= 22 or s.clock.hour_of_day() < 6
		for id: String in actors.keys():
			if s.hero(id) == null:
				actors.erase(id)
				things.drop(id)
				_worn.erase(id)
				_hush(id)
		_seat_lessons(s)
		_look_around(s)
		for h: HeroData in s.heroes:
			if h.activity == "Tower":
				actors.erase(h.hero_id)
				things.drop(h.hero_id)
				_hush(h.hero_id)
				continue
			if not actors.has(h.hero_id):
				actors[h.hero_id] = _actor(Vector3(0, LOW, 11) + ThreeTerraceCitadel.ward_offset(Vector3(0, LOW, 11)))
				actors[h.hero_id]["snap"] = true
			_step(h, actors[h.hero_id], delta)
		_feuds_in -= delta
		if _feuds_in <= 0.0:                 # forty people are 780 pairs: often enough four times a second
			_feuds_in = 0.25
			_pair_up(s)
			_draw_together(s)
			feelings.look_about(actors, s.bonds.ties)
		_converse(s, real if delta > 0.0 else 0.0)
		home_life.go_on(real if delta > 0.0 else 0.0, _loud, func(id: String) -> bool: return actors.has(id) and (actors[id]["path"] as Array).is_empty())
		if _air != null:
			_air.begin(delta)
		_sew_newcomers(s)
		for h: HeroData in s.heroes:
			if actors.has(h.hero_id):
				_draw(s, h, actors[h.hero_id], delta)
				hidden.append(actors[h.hero_id]["pos"])
				if not _tones.has(h.hero_id):
					_tones[h.hero_id] = HouseholdView.cloth_of(h.visual)[0]
				mirrored.append([actors[h.hero_id]["pos"], 1.78, _tones[h.hero_id]])
		GroundMesh.mirror_home(mirrored, eye.focus if eye != null else Vector3.ZERO)
		household.draw(s, figures, marks, delta)
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam != null:
			hidden.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z < b.z)
			hidden.resize(mini(hidden.size(), 8))
			citadel.open_for(hidden, cam.global_position)
	if citadel != null and is_instance_valid(citadel):
		figures.light_with(citadel.burning_lamps)
	_put_pips()
	if _air != null:
		_air.finish(delta)
	_kitchen_steam(s, delta)
	if s != null:
		_tie_bands(s)
	_carry_the_lamp(s)
	sparks.draw(delta, bolts)
	_heard_laughing(s)
	if s != null and str(s.decision.get("id", "")) == "same_light":      # lit for the next one, while somebody sits in front of the ten things
		var ring: Vector3 = ThreeTerraceCitadel.PADS["plaza"]["at"]
		marks.disc(Vector3(ring.x, ThreeTerraceCitadel.height_at(ring.x, ring.z) + 0.3, ring.z), 2.1 + 0.5 * sin(_lived * 1.6), Tune.LIGHT, 3)
	if not shade.is_empty():
		_draw_shade(delta)
	figures.finish(delta)
	marks.finish()


func _step(h: HeroData, a: Dictionary, delta: float) -> void:
	a["t"] = float(a["t"]) + delta
	a["beat"] = float(a["beat"]) + delta
	a["habit"] = {}
	if h.hero_id == lifted:
		return
	if float(a["hold"]) > 0.0:
		a["hold"] = float(a["hold"]) - delta
		return
	var wish: String = _wish(h)
	if a["goal"] != wish and (_sent_off < 3 or a.get("snap", false)):          # a new way costs something, and at the full hour everybody has one
		_sent_off += 1
		var from: String = str(a["goal"])
		a["goal"] = wish
		var ends: String = Selves.finishes(GameState.session, h) if from in WORK_AT.values() and not a.get("snap", false) and (a["path"] as Array).is_empty() else ""
		if ends == "drop":
			_drop(a["pos"])
		var spot: Array = _spot_for(h, wish)
		a["spot"] = spot[0]
		a["look"] = spot[1]
		a["do"] = spot[2]
		if a.get("snap", false):
			a["pos"] = spot[0]
			a["path"] = []
			a["snap"] = false
		else:
			a["path"] = ThreeTerraceCitadel.path(a["pos"], spot[0])
			a["pace"] = TO_SUPPER if wish.begins_with("Supper") else clampf(_length(a["pos"], a["path"]) / (WALK * LONG_WAY), 1.0, HURRY)
			if (a["path"] as Array).size() > 2:          # they do not all get up in the same moment
				a["hold"] = float(h.summon_index * 7 % 5) * 0.22
			if ends == "tidy":                       # down on one knee to put things back first
				a["hold"] = float(Selves.table()["finish"]["tidy_seconds"])
				a["state"] = "kneel"
				return
	var path: Array = a["path"]
	# People on the same way keep to their own side of it, and come back to the middle to go in anywhere
	a["lane"] = move_toward(float(a["lane"]), (float(h.summon_index * 3 % 5) - 2.0) * 0.17 if path.size() > 1 and ThreeTerraceCitadel._room_of(a["pos"]) < 0 else 0.0, delta * 0.7)
	if path.is_empty():
		var r: Dictionary = _habit_now(h, a, a["do"])
		a["habit"] = r
		if r.has("clip"):
			a["face"] = a["look"]
		else:
			_pose(h, a)
		if actors.has(_laughing) and _laugh != null and _laugh.visible and h.hero_id != _laughing and a["do"] in ["stand", "talk"]:
			var to: Vector3 = (actors[_laughing]["pos"] as Vector3) - (a["pos"] as Vector3)
			if to.length() < float(Selves.table()["laugh"]["turn"]):
				a["face"] = Vector2(to.x, to.z).normalized()
		if not r.is_empty():
			_act_habit(h, a, r, delta)
		return
	var pos: Vector3 = a["pos"]
	var next: Vector3 = path[0]
	var flat: Vector2 = Vector2(next.x - pos.x, next.z - pos.z)
	var step: float = WALK * delta * float(a["pace"])
	a["t"] = float(a["t"]) + delta * (float(a["pace"]) - 1.0)          # faster feet for a faster walk, or they would slide
	if flat.length() <= step:
		pos.x = next.x
		pos.z = next.z
		path.pop_front()
	else:
		var d: Vector2 = flat.normalized()
		pos.x += d.x * step
		pos.z += d.y * step
		a["face"] = d
	pos.y = ThreeTerraceCitadel.height_at(pos.x, pos.z)
	if path.is_empty():
		pos = a["spot"]
	a["pos"] = pos
	_set_state(a, "walk")
	a["habit"] = _habit_now(h, a, "walk")
	if not (a["habit"] as Dictionary).is_empty():
		_act_habit(h, a, a["habit"], delta)


var _sent_off: int = 0


static func _length(from: Vector3, path: Array) -> float:
	var out: float = 0.0
	for p: Vector3 in path:
		out += Vector2(p.x - from.x, p.z - from.z).length()
		from = p
	return out


## Who stands with whom this hour. The hour's own activity is asked too, because somebody can tire during it.
func _seat_lessons(s: GameSession) -> void:
	_lessons.clear()
	if s.clock.hour_of_day() > int(Masters.table()["to"]):
		return
	var pair: int = 0
	var now: Dictionary = Masters.now(s)
	for p: HeroData in s.heroes:
		if not now.has(p.hero_id) or p.lessons.is_empty() or p.activity != now[p.hero_id]:
			continue
		var yard: bool = p.activity == "Train"
		_lessons[p.lessons["id"]] = pair * 2 if yard else -1
		_lessons[p.hero_id] = pair * 2 + 1 if yard else -1
		pair += int(yard)


## What this person says at this moment, or "". In a lesson the teacher speaks first, then the pupil.
func _words_of(s: GameSession, h: HeroData) -> String:
	if Beds.asking(s, h) != "":
		return Beds.asking(s, h)
	if home_life.line().get("who", "") == h.hero_id:
		return home_life.line()["text"]
	if home_life.seen.has(h.hero_id):
		return ""
	if not _talk.is_empty() and _talk["lines"][_talk["at"]]["who"] == h.hero_id:
		return _talk["lines"][_talk["at"]]["text"]
	if not _lessons.has(h.hero_id):
		if not _talk.is_empty() and (_talk["lines"] as Array).any(func(l: Dictionary) -> bool: return l["who"] == h.hero_id):
			return ""                    # in the middle of a talk, it is the other one's turn
		var early: String = Mornings.over(s, h)
		return early if early != "" and fmod(_read + float(absi(hash(h.hero_id)) % 11), 11.0) < 5.0 else ""
	var t: float = _read + float(absi(hash(str(h.lessons.get("id", h.hero_id)))) % 14)
	var at: float = fmod(t, 14.0)
	return Masters.speech(s, h, int(t / 14.0)) if (at > 6.0 and at < 9.0 if not h.lessons.is_empty() else at < 5.0) else ""


func _speak(s: GameSession, h: HeroData, head: Vector3, still: bool) -> void:
	var words: String = _words_of(s, h) if still else ""
	if words == "":
		_hush(h.hero_id)
		return
	var l: Label3D = _said.get(h.hero_id)
	if l == null:
		l = Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.font_size = 44
		l.outline_size = 14
		l.pixel_size = 0.018
		l.width = 640.0
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		l.modulate = Color("f2e9df")
		l.outline_modulate = Color("120e10")
		add_child(l)
		_said[h.hero_id] = l
	l.text = words
	var eye: MasterCamera = get_viewport().get_camera_3d() as MasterCamera
	l.pixel_size = 0.018 * (1.0 if eye == null else clampf(eye.distance / 30.0, 0.42, 1.0))      # close by, words need not shout
	l.position = head + Vector3(0, 0.3, 0)


## Whether somebody stands or sits where they can be spoken to.
func _free_to_talk(id: String) -> bool:
	var a: Dictionary = actors.get(id, {})
	return not a.is_empty() and (a["path"] as Array).is_empty() and float(a["hold"]) <= 0.0 and id != lifted and not _lessons.has(id) and not home_life.seen.has(id) \
		and not a["do"] in ["sleep", "cot", "sleep_rough", "kneel"]


## Two people near each other, and in view, say something about what has happened. What it is comes from Talk.
func _converse(s: GameSession, delta: float) -> void:
	var pace: Dictionary = Talk.table()["pace"]
	if not _talk.is_empty():
		_talk["left"] = float(_talk["left"]) - delta
		if not (_talk["who"] as Array).all(_free_to_talk):
			_talk = {}
		elif float(_talk["left"]) <= 0.0:
			_talk["at"] = int(_talk["at"]) + 1
			if int(_talk["at"]) >= (_talk["lines"] as Array).size():
				_talk = {}
			else:
				_talk["left"] = Talk.seconds(_talk["lines"][_talk["at"]]["text"])
		if _talk.is_empty():
			_quiet = float(pace["pause"])
		return
	_quiet -= delta
	var cam: Camera3D = get_viewport().get_camera_3d()
	if _quiet > 0.0 or cam == null or not is_visible_in_tree():
		return
	_quiet = 2.0                         # nobody found: look again soon
	var now: float = Time.get_ticks_msec() / 1000.0
	var said: Array = _heard.keys().filter(func(id: String) -> bool: return now - float(_heard[id]) < float(pace["again"]))
	var here: Array = actors.keys().filter(func(id: String) -> bool: return _free_to_talk(id) and cam.is_position_in_frustum((actors[id]["pos"] as Vector3) + Vector3(0, 2.5, 0)))
	var pairs: Array = []
	for i: int in here.size():
		for j: int in range(i + 1, here.size()):
			if (actors[here[i]]["pos"] as Vector3).distance_to(actors[here[j]]["pos"]) < float(pace["near"]):
				pairs.append([here[i], here[j]])
	pairs.shuffle()
	for two: Array in pairs.slice(0, 6):  # a few at a time, so that a full base costs no frame
		var x: Dictionary = Talk.between(s, s.hero(two[0]), s.hero(two[1]), said)
		if not x.is_empty():
			_heard[x["id"]] = now
			_talk = {"who": two, "lines": x["lines"], "at": 0, "left": Talk.seconds(x["lines"][0]["text"])}
			greet(s, two[0], two[1])
			return


## Once a day two people greet each other before they talk, each in the way of their people, see Customs. Not while they mourn.
func greet(s: GameSession, a: String, b: String) -> void:
	var k: String = a + "|" + b if a < b else b + "|" + a
	if int(_greeted.get(k, -1)) == s.clock.day() or s.mourning.has(a) or s.mourning.has(b) or s.bonds.feuding(a, b):
		return
	_greeted[k] = s.clock.day()
	_greeting[a] = [Customs.greets(s, s.hero(a), s.hero(b)), 0.0]
	_greeting[b] = [Customs.greets(s, s.hero(b), s.hero(a)), -0.35]           # a breath later


func _hush(id: String) -> void:
	if not _talk.is_empty() and (_talk["who"] as Array).has(id):          # nobody goes on talking to somebody who has left
		_talk = {}
	if _said.has(id):
		(_said[id] as Label3D).queue_free()
		_said.erase(id)


## Two people who hate each other and stand close together do not talk about the weather.
func _pair_up(s: GameSession) -> void:
	for id: String in actors:
		actors[id]["mate"] = ""
	var ids: Array = actors.keys()
	for i: int in ids.size():
		var a: Dictionary = actors[ids[i]]
		if not (a["path"] as Array).is_empty() or not a["do"] in ["talk", "stand", "sit", "eat"]:
			continue
		for j: int in range(i + 1, ids.size()):
			var b: Dictionary = actors[ids[j]]
			if (b["path"] as Array).is_empty() and b["do"] in ["talk", "stand", "sit", "eat"] and s.bonds.feuding(ids[i], ids[j]) \
					and (a["pos"] as Vector3).distance_to(b["pos"]) < 3.2:
				a["mate"] = ids[j]
				b["mate"] = ids[i]


func _set_state(a: Dictionary, s: String) -> void:
	if a["state"] != s:
		a["state"] = s
		a["t"] = 0.0


## Repeats a movement every `every` seconds and stands easy in between. True on the frame it lands.
func _beat(a: Dictionary, state: String, every: float, length: float) -> bool:
	var before: String = a["state"]
	if float(a["beat"]) > every:
		a["beat"] = 0.0
		a["state"] = state
		a["t"] = 0.0
		a["struck"] = false
	elif before == state and float(a["t"]) > length:
		_set_state(a, "idle")
	elif before != state and before != "idle":
		_set_state(a, "idle")
	if a["state"] == state and float(a["t"]) > length * 0.55 and not a.get("struck", true):
		a["struck"] = true
		return true
	return false


func _pose(h: HeroData, a: Dictionary) -> void:
	var pos: Vector3 = a["pos"]
	var look: Vector2 = a["look"]
	a["face"] = look
	if a["mate"] != "" and actors.has(a["mate"]):
		var other: Vector3 = actors[a["mate"]]["pos"]
		a["face"] = Vector2(signf(other.x - pos.x + 0.001), 0.25)
		_beat(a, "attack" if absi(hash(h.hero_id)) % 2 == 0 else "hit", 1.7, 0.5)
		return
	if not _talk.is_empty() and (_talk["who"] as Array).has(h.hero_id):
		var to: Vector3 = actors[_talk["who"][1] if _talk["who"][0] == h.hero_id else _talk["who"][0]]["pos"]
		a["face"] = Vector2(signf(to.x - pos.x + 0.001), 0.25)
		_set_state(a, "idle")
		return
	var hand: Vector3 = pos + Vector3(look.x, 0, look.y).normalized() * 0.75
	match a["do"]:
		"dummy":
			if _beat(a, h.weapon_row()["anim"], 1.25, 0.5):
				sparks.burst(pos + Vector3(look.x * 0.85, 1.1, -0.2), Color("d8bd72"), 4, 1.6, 0.4)
		"pair":
			_spar(h, a)
		"hammer":
			if _beat(a, "weapon_swing", 0.85, 0.5):
				sparks.burst(hand + Vector3(0, 0.78, 0), Color("ffd36a"), 7, 3.2, 0.45, 9.0, 0.7)
		"stoke":
			if _beat(a, "attack", 2.4, 0.7):
				sparks.burst(pos + Vector3(0.6, 1.3, -1.2), Color("ff8a35"), 6, 1.5, 0.8, -1.5, 0.7)
		"saw":
			if _beat(a, "attack", 0.8, 0.5):
				sparks.burst(hand + Vector3(0, 0.75, 0), Color("d8b67a"), 4, 1.1, 0.5, 7.0, 0.6)
		"chop":
			if _beat(a, "weapon_swing", 1.3, 0.5):
				sparks.burst(hand + Vector3(0, 0.85, 0), Color("c9b28a"), 2, 1.0, 0.35, 7.0, 0.6)
		"dig":
			if _beat(a, "weapon_swing", 1.15, 0.6):
				sparks.burst(hand + Vector3(0, 0.25, 0), Color("7b5a3e"), 7, 2.4, 0.6, 8.0, 1.2)
		"shovel":
			if _beat(a, "weapon_swing", 1.7, 0.6):
				sparks.burst(hand + Vector3(0, 0.3, 0), Color("eef3f8"), 9, 2.2, 0.7, 6.0, 1.3)
		"stir", "chant":
			_beat(a, "attack", 3.2, 0.8)
		"talk":
			_beat(a, "attack" if hash(h.hero_name) % 3 == 0 else "idle", 4.6, 0.5)
		_:
			_set_state(a, "idle")


## A bout: one strikes, the other blocks or is caught, and then the other way round.
func _spar(h: HeroData, a: Dictionary) -> void:
	var foe: String = ""
	var near: float = 2.3
	for id: String in actors:                   # the one in front, not whoever practises behind them
		var b: Dictionary = actors[id]
		if id == h.hero_id or b["do"] != "pair" or not (b["path"] as Array).is_empty():
			continue
		var way: Vector3 = (b["pos"] as Vector3) - (a["pos"] as Vector3)
		if way.length() < near and (a["look"] as Vector2).dot(Vector2(way.x, way.z).normalized()) > 0.5:
			near = way.length()
			foe = id
	if foe == "":
		_beat(a, h.weapon_row()["anim"], 1.8, 0.5)         # shadow practice until somebody comes
		return
	var clock: float = _lived / 1.15 + (a["pos"] as Vector3).z
	var mine: bool = (int(clock) % 2 == 0) == ((a["pos"] as Vector3).x < (actors[foe]["pos"] as Vector3).x)
	var t: float = fposmod(clock, 1.0) * 1.15
	var caught: bool = int(clock) * 7 % 5 == 0
	if mine:
		_set_state(a, h.weapon_row()["anim"] if t < 0.55 else "idle")
	else:
		_set_state(a, "idle" if t < 0.2 or t > 0.8 else "hit" if caught else "block")
		if t > 0.28 and int(clock) != int(a.get("bout", -1)):
			a["bout"] = int(clock)
			sparks.burst((a["pos"] as Vector3) + Vector3(signf((a["face"] as Vector2).x) * 0.5, 1.15, 0.1), Color("e8eef6"), 3 if caught else 6, 2.2, 0.3, 6.0, 0.6)


# ------------------------------------------------------------------ drawing

## What somebody is seen to be doing, which decides what they hold and wear.
static func _doing(a: Dictionary) -> String:
	if (a["path"] as Array).is_empty() and float(a["hold"]) <= 0.0:
		return a["do"]
	return "stand" if a.has("new") else "walk"


## Several who are not in the picture yet, as on its first showing, get their clothes made side by side, not one after the other.
func _sew_newcomers(s: GameSession) -> void:
	var wanted: Array = []
	for h: HeroData in s.heroes:
		if actors.has(h.hero_id) and not figures.knows(h.hero_id):
			var worn: Dictionary = _wardrobe(h)
			wanted.append([_dressed_for(worn, _doing(actors[h.hero_id])), str(worn["own"].get("cut", ""))])
	if wanted.size() > 1:
		LiveFigures.sew_together(wanted)


func _draw(s: GameSession, h: HeroData, a: Dictionary, delta: float) -> void:
	var pos: Vector3 = a["pos"]
	var state: String = a["state"]
	var still: bool = (a["path"] as Array).is_empty() and float(a["hold"]) <= 0.0
	if still:
		a.erase("new")
	var doing: String = _doing(a)
	var habit: Dictionary = a.get("habit", {})
	a["lean"] = (a.get("lean", Vector3.ZERO) as Vector3).move_toward(a.get("lean_to", Vector3.ZERO) if still else Vector3.ZERO, delta * 0.7)
	pos += a["lean"]
	var load: Dictionary = household.home_row(h.hero_id)
	if not load.is_empty():
		household.shoulder(h.hero_id, load["load"], pos + figures.chin(LiveFigures.kind_of(_wardrobe(h)["base"])) * SIZE, a["face"], int(a.get("trip", 0)) % 2 == 1 and h.hero_id != lifted)
	if habit.has("sway"):
		pos.x += float(habit["sway"]) * sin(_lived * 2.4)
	if not (a["path"] as Array).is_empty() or float(a["lane"]) != 0.0:
		pos += Vector3(-(a["face"] as Vector2).y, 0, (a["face"] as Vector2).x) * float(a["lane"])
	var flash: float = 0.0
	var fade: float = 0.0
	if h.hero_id == lifted:
		pos = lifted_at + Vector3(0, 0.55, 0)
		state = "hit"
		doing = "lifted"
		marks.disc(lifted_at, 0.7, Color("38bdf8"), 3)
	elif h.hero_id == selected:
		marks.disc(pos, 0.72, Color("38bdf8"), 3)
	if arrivals.has(h.hero_id):
		var t: float = float(arrivals[h.hero_id]) + delta
		arrivals[h.hero_id] = t
		flash = clampf(1.0 - t / 1.3, 0.0, 1.0)
		fade = clampf(1.0 - t / 0.8, 0.0, 1.0)
		if t > 2.0:
			arrivals.erase(h.hero_id)
	var worn: Dictionary = _wardrobe(h)
	var held: String = doing
	if habit.has("tool"):
		held = "tool:" + str(habit["tool"])
	elif habit.get("armed", false):
		held = "armed"
	elif not load.is_empty():
		held = "stand"                       # both hands are full
	var layers: Array[String] = _dressed_for(worn, held)
	var draw_at: Vector3 = pos
	var head: Vector3 = pos + Vector3(0, OVER_HEAD * SIZE, 0)
	var size: float = SIZE
	var look: Vector2 = a["face"]
	match doing:
		"sleep", "cot":
			# Only the head shows; the blanket has the rest
			size = ABED * SIZE
			var foot: Vector2 = (a["face"] as Vector2).normalized()         # a bed turns with its house, and the pillow with it
			draw_at = pos + Vector3(-foot.x * 0.66, 0.44, -foot.y * 0.66) - figures.chin(LiveFigures.kind_of(layers)) * size
			state = "idle"
			a["t"] = 0.0
			look = Vector2(1.0 if absi(hash(h.hero_id)) % 2 == 0 else -1.0, 1.0)
			head = pos + Vector3(0, 1.5, -0.4)
			# breathing
			draw_at.y += 0.025 * sin(_lived / 0.9 + pos.x * 3.0)
		"bath":                              # up to the chin in hot water
			draw_at = pos + Vector3(0, HomeLife.WATER + 0.05 + 0.02 * sin(_lived * 1.3), 0) - figures.chin(LiveFigures.kind_of(layers)) * size
			state = "idle"
			a["t"] = 0.0
			head = pos + Vector3(0, 2.3, 0)
		"sleep_rough":
			state = "death"
			a["t"] = 9.0
		"sit", "eat":
			state = busy_with(s, h, doing, worn)
			if state == "do_whet":
				layers = _dressed_for(worn, "armed")
			head.y -= 0.42
		"kneel":
			state = "kneel"
			head.y -= 0.46
		"stand":
			if h.boots != "" and habit.is_empty() and a["state"] == "idle" and fmod(_lived + absi(hash(h.hero_id)) % 23, 23.0) < 9.0:
				state = "do_wash"                # what the Tower left on them comes off in a bucket
				head.y -= 0.46
	if not doing in ["sleep", "cot", "bath"]:
		marks.shadow(Vector3(pos.x, pos.y if still else ThreeTerraceCitadel.height_at(pos.x, pos.z), pos.z) if h.hero_id != lifted else lifted_at, 0.48)
	_speak(s, h, head, still and h.hero_id != lifted)
	var shows: Dictionary = {"worn": worn["dull"], "asleep": doing in ["sleep", "cot", "sleep_rough", "bath"], "calm": true}
	feelings.face(h, actors, {"doing": doing, "state": state, "mate": a["mate"], "lifted": h.hero_id == lifted, "selected": h.hero_id == selected, "speaker": _speaker(),
		"talks": not _talk.is_empty() and (_talk["who"] as Array).has(h.hero_id), "arrives": "" if arrivals.is_empty() else str(arrivals.keys()[0]), "sorrow": s.mourning.has(h.hero_id), "thinks": worn["thinks"]}, shows)
	if _scarves.has(h.hero_id):
		var ring: Node3D = _scarves[h.hero_id]
		ring.visible = not doing in ["sleep", "cot", "sleep_rough", "bath"]
		ring.position = Vector3(draw_at.x, head.y - SCARF_UNDER, draw_at.z)
	if _wraps.has(h.hero_id):
		var cloth: Node3D = _wraps[h.hero_id]
		cloth.visible = not doing in ["sleep", "cot", "sleep_rough", "bath"]
		cloth.position = Vector3(draw_at.x, head.y - BAND_UNDER, draw_at.z)
	shows["snow"] = _snowed_on(h, a, doing, delta)
	if state == "walk":
		state = "limp_walk" if Changed.kind(h) == "limp" else ModularSpriteAssembler.gait(1.0, worn["leg"])
	if _greeting.has(h.hero_id):
		var g: Array = _greeting[h.hero_id]
		g[1] = float(g[1]) + delta
		if float(g[1]) > float(Stances.table()["moves"][g[0]]["long"]) or state != "idle":
			_greeting.erase(h.hero_id)
		elif float(g[1]) >= 0.0:
			state = g[0]
	if Motion.on and h.hero_id != lifted:
		var on: Vector3 = _hand_on(s, h, a, draw_at, state, size)
		if on.is_finite():
			shows["touches"] = on
	figures.add(h.hero_id, layers, worn["row"], draw_at, state, float(a["t"]) if not state.begins_with("greet_") else float(_greeting[h.hero_id][1]), look, delta, flash, fade, 0.0, size,
		shows.merged(worn["own"]))
	things.hold(h.hero_id, "lamp" if h.hero_id == _lamp_with and state in ["walk", "limp_walk", "idle"] else state, figures, draw_at, look)
	if not shows["asleep"] and h.hero_id != lifted:
		_smokes(h, a, head, look, delta)
	# Marks over a head only when the Master can do something about it
	if h.stress >= 85.0:
		_pip_rows.append([head, "sweat"])
	elif a["mate"] != "" and still:
		_pip_rows.append([head, "quarrel"])
	elif doing in ["sleep", "sleep_rough"]:
		if fmod(_lived + pos.x * 1.7, 6.0) < 1.6:
			_pip_rows.append([head, "sleep"])
	elif LobbyLife.refusing(s, h):
		_pip_rows.append([head, "no"])
	elif h.trait_known and h.star_rank <= 2 and h.growth_ceiling - h.star_rank >= 3 and _anomaly_here(s, h):
		_pip_rows.append([head, "eye"])
	elif _seats.has(h.hero_id) or _visits.has(h.hero_id):
		pass                              # one sees what they are doing
	elif SIGNS.has(h.activity) and h.hero_id != lifted and not arrivals.has(h.hero_id) and not a.has("new"):
		_pip_rows.append([head, "book" if _lessons.has(h.hero_id) else SIGNS[h.activity], 0.62])


## What somebody who sits has in their hands. At a table they eat, and drink now and then; anywhere else they see to an edge or a seam, or to
## nothing. Whoever thinks of the dead sits with the others, and the bowl stays full. Nobody does it while they talk or grieve.
func busy_with(s: GameSession, h: HeroData, doing: String, worn: Dictionary) -> String:
	if worn["thinks"] == "dead" or s.mourning.has(h.hero_id) or h.stress >= 85.0 or not _talk.is_empty() and (_talk["who"] as Array).has(h.hero_id):
		return "sit"
	var turn: int = int(_lived / 26.0) + absi(hash(h.hero_id)) % 97
	if doing == "eat":
		return "do_drink" if turn % 3 == 0 else "do_eat"
	match turn % 4:
		0:
			return "do_whet" if EDGES.any(func(e: String) -> bool: return str(h.weapon["kind"]).contains(e)) else "do_drink"
		1:
			return "do_mend"
		2:
			return "do_drink"
	return "sit"


const EDGES: Array[String] = ["sword", "axe", "knife", "dagger", "sabre", "cleaver", "spear", "fork"]


## What their free hand finds: the shoulder of somebody in mourning beside them.
func _hand_on(s: GameSession, h: HeroData, a: Dictionary, at: Vector3, state: String, size: float) -> Vector3:
	if state == "idle" and (a["path"] as Array).is_empty():
		for id: String in s.mourning:
			if id == h.hero_id or not actors.has(id) or not (actors[id]["path"] as Array).is_empty() or s.bonds.feuding(id, h.hero_id):
				continue
			var to: Vector3 = (actors[id]["pos"] as Vector3) - at
			if absf(to.x) < 1.5 and absf(to.z) < 0.7 and to.length() > 0.3:
				var chest: Variant = figures.chest_of(id)
				if chest != null:
					return (chest as Transform3D).origin + Vector3(-signf(to.x) * 0.2, 0.18, 0.0) * size
	return Vector3.INF


static func _anomaly_here(s: GameSession, h: HeroData) -> bool:
	for o: HeroData in s.heroes:
		if o.is_anomaly and o != h:
			return true
	return false


func _wardrobe(h: HeroData) -> Dictionary:
	var now: int = Time.get_ticks_msec()
	var w: Dictionary = _worn.get(h.hero_id, {})
	if w.is_empty() or now > int(w["until"]):
		# Each at a moment of their own within the half second: forty at once were 10 ms out of one picture
		w = {"until": now + 500 - posmod(now + h.summon_index * 137, 500), "own": Carriage.opts(h), "row": Carriage.row(h), "by_job": {}, "leg": ModularSpriteAssembler.bad_leg(h), "thinks": WhyUs.believes(GameState.session, h) if GameState.session != null else "",
			"dull": h.equipped_weapon_durability < ModularSpriteAssembler.WORN,
			"base": ModularSpriteAssembler.hero_layers(h.visual, h.star_rank, h.engraving_awake, h.weapon_broken())}
		_worn[h.hero_id] = w
	return w


## Where somebody stood for what they did at a building: a free place near it, {} if there is none.
func shade_place(wish: String) -> Dictionary:
	var taken: Array[Vector3] = []
	for id: String in actors:
		taken.append(actors[id]["pos"])
	for spot: Array in moved(SPOTS, wish):
		if not _too_close(spot[0], taken, 1.0) and not spot[2] in ["cot", "eat"]:
			return {"at": spot[0], "face": spot[1], "doing": spot[2]}
	return {}


func _draw_shade(delta: float) -> void:
	shade["t"] = float(shade.get("t", 0.0)) + delta
	var h: HeroData = shade["h"]
	var worn: Dictionary = _wardrobe(h)
	var doing: String = shade["doing"]
	var state: String = doing if doing in ["sit", "kneel"] else "idle"
	marks.shadow(shade["at"], 0.48)
	figures.add(h.hero_id, _dressed_for(worn, doing), worn["row"], shade["at"], state, shade["t"], shade["face"], delta, 0.0,
		clampf(1.0 - float(shade["t"]) / 0.8, 0.0, 1.0), 0.0, SIZE, ({"calm": true} as Dictionary).merged(worn["own"]))


## Nobody eats with a shield on, and a smith holds a tool.
static func _dressed_for(worn: Dictionary, doing: String) -> Array[String]:
	var known: Dictionary = worn["by_job"]
	if not known.has(doing):
		var base: Array[String] = worn["base"]
		match doing:
			"sleep", "cot", "bath":
				base = _only(base, ["head_", "star"])          # only the head shows; the blanket has the rest
			"sleep_rough", "sit", "eat", "kneel", "talk", "read", "chant", "stand", "stir":
				base = _unarmed(base)
			"hammer", "chop", "stoke", "saw":
				base = _with_tool(base, "main_axe")
			"dig", "shovel":
				base = _with_tool(base, "main_fork")
			_:
				if doing.begins_with("tool:"):
					base = _with_tool(base, doing.get_slice(":", 1))
		known[doing] = base
	return known[doing]


## Who is speaking at this moment, or "".
func _speaker() -> String:
	return "" if _talk.is_empty() else str(_talk["lines"][_talk["at"]]["who"])


static func _only(layers: Array[String], starts: Array) -> Array[String]:
	var out: Array[String] = []
	for l: String in layers:
		for s: String in starts:
			if l.begins_with(s):
				out.append(l)
	return out


static func _unarmed(layers: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for l: String in layers:
		if not l.begins_with("main_") and not l.begins_with("off_"):
			out.append(l)
	return out


static func _with_tool(layers: Array[String], tool_layer: String) -> Array[String]:
	var out: Array[String] = _unarmed(layers)
	out.append(tool_layer)
	return out


func _put_pips() -> void:
	var n: int = mini(_pip_rows.size(), _pips.instance_count)
	var eye: MasterCamera = get_viewport().get_camera_3d() as MasterCamera
	var near: float = clampf(eye.distance / 34.0, 0.34, 1.0) if eye != null else 1.0          # from close by one sees what they do: the sign only says it again
	for i: int in n:
		var bob: float = 0.06 * sin(_lived / 0.24 + i)
		_pips.set_instance_transform(i, Transform3D(Basis.IDENTITY, (_pip_rows[i][0] as Vector3) + Vector3(0, bob, 0)))
		_pips.set_instance_custom_data(i, Color(float(PIPS[_pip_rows[i][1]]), (_pip_rows[i][2] if _pip_rows[i].size() > 2 else 0.85) * near, 0, 0))
	_pips.visible_instance_count = n


# ------------------------------------------------------------------ for whoever asks

## Somebody at home is on their way.
func walks(id: String) -> bool:
	return actors.has(id) and not (actors[id]["path"] as Array).is_empty() and float(actors[id]["hold"]) <= 0.0


## Something has happened over there: whoever is walking stands still, and everybody on their feet turns to it.
func stop_and_look(pad: String, seconds: float) -> void:
	var at: Vector3 = ThreeTerraceCitadel.PADS[pad]["at"]
	for id: String in actors:
		var a: Dictionary = actors[id]
		var to: Vector3 = at - (a["pos"] as Vector3)
		if id == lifted or not walks(id) or absf(to.y) > 2.5 or Vector2(to.x, to.z).length() < 0.5:
			continue
		a["hold"] = seconds
		a["face"] = Vector2(to.x, to.z).normalized()


## After dark one of those who cross the yard has a lamp, and keeps it until they are where they wanted to be. It lights the stone and
## the faces it passes as any other lamp does.
func _carry_the_lamp(s: GameSession) -> void:
	if citadel == null or not is_instance_valid(citadel):
		return
	if s == null or citadel.night < 0.55:
		_lamp_with = ""
	elif not walks(_lamp_with):
		_lamp_with = ""
		var far: float = 7.0                   # for a few steps nobody fetches one
		for h: HeroData in s.heroes:
			if walks(h.hero_id) and h.hero_id != lifted and household.home_row(h.hero_id).is_empty():
				var way: float = _length(actors[h.hero_id]["pos"], actors[h.hero_id]["path"])
				if way > far:
					far = way
					_lamp_with = h.hero_id
	citadel.carry_lamp(figures.palm(_lamp_with, false) if _lamp_with != "" else _between_two(s))


## At night the fire flickers on the two who talk. By somebody with a lamp there is light enough.
func _between_two(s: GameSession) -> Vector3:
	if s == null or citadel.night < 0.55 or _talk.is_empty() or not (_talk["who"] as Array).all(func(id: String) -> bool: return actors.has(id)):
		return Vector3.INF
	var a: Vector3 = actors[_talk["who"][0]]["pos"]
	var b: Vector3 = actors[_talk["who"][1]]["pos"]
	return (a + b) * 0.5 + Vector3(0.05 * sin(_lived * 9.0), 1.15 + 0.12 * sin(_lived * 6.3) * sin(_lived * 2.1), 0.7)


## Breath in the cold, a small cloud for each of them in their own time.
## Snow settles on whoever is out in it, and melts by the oven, by the forge and in bed.
func _snowed_on(h: HeroData, a: Dictionary, doing: String, delta: float) -> float:
	var falls: float = citadel.snowing() if citadel != null else 0.0
	var warm: bool = doing in ["sleep", "cot", "bath", "eat"] or a["state"] == "idle" and h.station in ["mess", "smithy"]
	a["snow"] = move_toward(float(a.get("snow", 0.0)), 0.0 if warm or falls < 0.05 else 0.85, delta / (6.0 if warm else 40.0))
	return a["snow"]


## The first meal of the day is on the fire: for two hours it stands over the kitchen, as long as somebody cooks.
func _kitchen_steam(s: GameSession, delta: float) -> void:
	if s == null or delta <= 0.0 or citadel == null:
		return
	var hour: int = s.clock.hours % 24
	if hour < 5 or hour > 8 or not s.heroes.any(func(h: HeroData) -> bool: return h.station == "mess"):
		return
	_steam_in -= delta
	if _steam_in > 0.0:
		return
	_steam_in = randf_range(0.35, 0.6)
	if _air == null:
		_air = Fx.new()
		add_child(_air)
	var at: Vector3 = ThreeTerraceCitadel.places()["mess"]["at"] + Vector3(randf_range(-0.6, 0.6), 1.9, randf_range(-0.3, 0.3))
	_air.play(Fx.SMOKE, at, Vector2.ONE * randf_range(0.5, 0.8), Color("fff1dc", 0.34), 3.2, 1.3, "face", 0.0, Vector3(0.12, 0.55, 0.0), 1.4)


func _smokes(h: HeroData, a: Dictionary, head: Vector3, look: Vector2, delta: float) -> void:
	if citadel == null or not citadel.freezing():
		return
	if _air == null:
		_air = Fx.new()
		add_child(_air)
	a["cloud"] = float(a.get("cloud", randf() * 3.0)) - delta
	if float(a["cloud"]) > 0.0:
		return
	a["cloud"] = (1.7 if walks(h.hero_id) else 3.0) * randf_range(0.85, 1.15)
	var way: Vector3 = Vector3(look.x, 0, look.y).normalized()
	var mouth: Variant = figures.chest_of(h.hero_id)
	var at: Vector3 = (mouth as Transform3D).origin + Vector3(0, 0.42, 0) * SIZE if mouth != null else head - Vector3(0, 0.9, 0)
	_air.play(Fx.SMOKE, at + way * 0.24, Vector2.ONE * 0.17, Color("dfe8ee", 0.5), 1.3, 0.35, "face", 0.0, way * 0.4 + Vector3(0, 0.2, 0), 2.2)


func position_of(id: String) -> Vector3:
	return actors[id]["pos"] if actors.has(id) else Vector3.ZERO


## The hero under a screen point, or "". Generous, because thumbs are.
func pick(camera: Camera3D, screen: Vector2, reach: float) -> String:
	var best: String = ""
	var top: float = reach
	for id: String in actors:
		var lying: bool = actors[id]["do"] in ["sleep", "cot"] and (actors[id]["path"] as Array).is_empty()
		var mid: Vector2 = camera.unproject_position((actors[id]["pos"] as Vector3) + (Vector3(0, 0.6, -0.5) if lying else Vector3(0, 1.1, 0)))
		var d: float = mid.distance_to(screen)
		if d < top:
			top = d
			best = id
	return best
