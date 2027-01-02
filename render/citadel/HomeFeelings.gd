class_name HomeFeelings extends RefCounted
## What shows in the faces of people at home, and where they look. The same as Feelings does for a fight: every face has a reason in
## what happened to that person, and "why" says which. Nothing here changes the game. CitadelCrowd asks face() for each of them.

const LOOKS_UP: float = 2.6           # seconds somebody looks up at the hand that touched them
const AGAIN: float = 9.0              # while the hand stays there they look up now and then
const SPEAKS: float = 4.5             # metres within which one looks at whoever speaks
const SEES: float = 9.0               # and at somebody who arrives
const PASSING: float = 3.0            # two who know each other and pass
const WINCE: float = 11.0             # a bad wound is felt about this often, in seconds
const HARD: Array[String] = ["hammer", "chop", "dig", "saw", "dummy", "pair", "stoke"]
const UP: float = 0.62
const WATCHES: float = 17.0           # whoever thinks the Master knows looks up this often, for so long
const WATCHING: float = 2.2

var now: float = 0.0
var _hand: Dictionary = {}            # id -> when it was laid on them
var _passed: Dictionary = {}          # id -> [whoever passes, "friend" or "feud"]


func lay_hand(id: String) -> void:
	_hand[id] = now


## Four times a second is often enough. actors: id -> {pos, path, do}. ties: the rows of the book of ties.
func look_about(actors: Dictionary, ties: Array) -> void:
	_passed.clear()
	for t: Dictionary in ties:
		if not (t["type"] == "bonded" or t["type"] == "sworn_enemies" and not t.get("settled", false)) or not actors.has(t["a"]) or not actors.has(t["b"]):
			continue
		var a: Dictionary = actors[t["a"]]
		var b: Dictionary = actors[t["b"]]
		if (a["path"] as Array).is_empty() and (b["path"] as Array).is_empty() or (a["pos"] as Vector3).distance_to(b["pos"]) > PASSING:
			continue
		for two: Array in [[t["a"], t["b"]], [t["b"], t["a"]]]:
			if not _passed.has(two[0]):
				_passed[two[0]] = [two[1], "friend" if t["type"] == "bonded" else "feud"]


## Writes "mood" and "why", and "eyes" and "up" when there is something to look at, into opts.
## about: {doing, state, mate, lifted, selected, speaker (an id or ""), talks (this one is in the talk), arrives (an id or ""), sorrow}
func face(h: HeroData, actors: Dictionary, about: Dictionary, opts: Dictionary) -> void:
	var id: String = h.hero_id
	var doing: String = about["doing"]
	if doing in ["sleep", "cot", "sleep_rough"]:
		if doing == "cot":
			_feel(opts, "worried", "ill in bed")
		return
	if about.get("lifted", false):
		_feel(opts, "shocked", "carried off by a hand from above")
		opts["eyes"] = 0.0
		opts["up"] = UP
		return
	_own(h, about, opts)
	var at: Vector3 = actors[id]["pos"]
	var busy: bool = about["state"] in Feelings.BLOWS
	var since: float = now - float(_hand.get(id, -INF))
	if about.get("selected", false) and since > AGAIN:
		_hand[id] = now
		since = 0.0
	if since < LOOKS_UP:
		if since > 0.15 and not busy:          # it takes a moment to feel it
			opts["eyes"] = 0.0                 # the Master is where the picture is seen from
			opts["up"] = UP
			var thinks: Array = of_the_master(h)
			_feel(opts, thinks[0], thinks[1])
		return
	if busy:
		return
	if about.get("thinks", "") == "you" and fposmod(now + h.summon_index * 5.3, WATCHES) < WATCHING:
		opts["eyes"] = 0.0
		opts["up"] = UP
		_feel(opts, "grim", "thinks that the Master knows, and watches")
		return
	if about.get("thinks", "") == "dead" and doing == "eat":
		opts["up"] = -0.25
		_feel(opts, "sad", "thinks that they are dead, and does not see what a meal is for")
		return
	var speaker: String = about.get("speaker", "")
	var comes: String = about.get("arrives", "")
	if comes != "" and comes != id and _far(actors, at, comes) < SEES:
		_toward(opts, at, actors[comes]["pos"])
		_feel(opts, "shocked", "somebody new stands in the light")
	elif speaker != "" and speaker != id and (about.get("talks", false) or _far(actors, at, speaker) < SPEAKS):
		_toward(opts, at, actors[speaker]["pos"])
		if about.get("talks", false) and opts.get("mood", "") == "":
			_feel(opts, "warm", "listening")
	elif speaker == id and opts.get("mood", "") == "":
		_feel(opts, "warm", "talking to somebody")
	elif _passed.has(id) and actors.has(_passed[id][0]):
		if _passed[id][1] == "friend":
			_toward(opts, at, actors[_passed[id][0]]["pos"])
			if opts.get("mood", "") in ["", "grim", "tired"]:
				_feel(opts, "glad", "a friend goes by")
		else:                                       # whoever is at odds looks away
			_toward(opts, actors[_passed[id][0]]["pos"], at)
			_feel(opts, "angry", "somebody they are at odds with goes by")


## What they carry with them, whoever is near.
func _own(h: HeroData, about: Dictionary, opts: Dictionary) -> void:
	var doing: String = about["doing"]
	if about.get("mate", "") != "":
		_feel(opts, "angry", "a quarrel")
	elif hurts(h) and fposmod(now + h.summon_index * 3.7, WINCE) < 0.9:
		_feel(opts, "hurt", "a wound that is felt")
	elif doing == "kneel" or about.get("sorrow", false):
		_feel(opts, "sad", "mourning")
		opts["up"] = -0.25
	elif h.stress >= 70.0:
		_feel(opts, "worried", "it is all too much")
	elif h.fatigue >= 75.0:
		_feel(opts, "tired", "worn out")
	elif h.hunger >= 80.0 and doing != "eat":
		_feel(opts, "worried", "hungry")
	elif doing in HARD:
		_feel(opts, "grim", "hard work")
	elif doing == "eat" and h.stress < 40.0:
		_feel(opts, "glad", "a meal among others")


static func hurts(h: HeroData) -> bool:
	for i: String in h.persistent_injuries:
		if int(h.injury_grade.get(i, Wounds.LIGHT)) >= Wounds.SERIOUS and not h.injury_care.get(i, false):
			return true
	return false


## The face somebody makes at the hand that touches them: what they have learned to expect of it. [mood, why]
static func of_the_master(h: HeroData) -> Array:
	if h.loyalty < 25.0:
		return ["angry", "does not want this hand on them"]
	if h.stress >= 70.0:
		return ["worried", "afraid of what the hand wants"]
	if h.loyalty < 45.0:
		return ["grim", "wary of the hand"]
	if h.loyalty >= 70.0 or h.favorability >= 50.0:
		return ["warm", "knows the hand"]
	return ["", "looks up"]


static func _feel(opts: Dictionary, mood: String, why: String) -> void:
	opts["mood"] = mood
	opts["why"] = why


static func _far(actors: Dictionary, at: Vector3, id: String) -> float:
	return (actors[id]["pos"] as Vector3).distance_to(at) if actors.has(id) else INF


## Eyes go to the other one's face: down to somebody who sits, up to somebody on a step.
static func _toward(opts: Dictionary, from: Vector3, to: Vector3) -> void:
	var way: Vector3 = to - from
	var flat: float = Vector2(way.x, way.z).length()
	if flat > 0.05:
		opts["eyes"] = atan2(way.x, way.z)
		opts["up"] = clampf(atan2(way.y, flat), -0.4, 0.5)
