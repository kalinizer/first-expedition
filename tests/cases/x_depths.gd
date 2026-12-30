extends TestCase
## The Promotion Chamber: what waits in there (core/hero/Depths.gd), and the one thing the Master may say.


func title() -> String:
	return "In the dark there is only what they brought with them"


func run() -> void:
	_rooms()
	_every_trauma()
	_friend()
	_word()
	_light()
	_older()
	finished = true


static func ready(s: GameSession, i: int = 0) -> HeroData:
	var h: HeroData = s.heroes[i]
	h.level = h.promotion_level()
	h.skill_proficiencies[h.main_skill()] = 100000
	s.citadel.stones = 50
	return h


func _enter(seed_value: int, won: bool) -> GameSession:
	for n: int in 60:
		var s: GameSession = account(seed_value + n)
		var h: HeroData = ready(s)
		h.growth_ceiling = 6
		if s.start_promotion(h.hero_id)["ok"] and bool(s.trial["success"]) == won:
			return s
	return null


func _rooms() -> void:
	var s: GameSession = account(900)
	var h: HeroData = ready(s)
	var twin: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	same(Depths.rooms(twin, twin.hero(h.hero_id)), Depths.rooms(s, h), "the same life finds the same dark")
	var r: Array[Dictionary] = Depths.rooms(s, h)
	check(r.size() >= 3 and r.size() <= int(Depths.table()["most"]), "a few rooms, never many", str(r.size()))
	check(str(r[0]["text"]).contains(s.world_of(h).world_name), "it begins where they come from", r[0]["text"])
	check(str(r[-1]["text"]).contains(h.given_name()) and r[-1]["props"] == "nothing", "and ends with nobody but themselves", r[-1]["text"])
	check(s.start_promotion(h.hero_id)["ok"], "in they go")
	var beats: int = (s.trial["beats"] as Array).size()
	var way: Array = range(beats).map(func(i: int) -> int: return Depths.room_at(s.trial, i))
	var sorted: Array = way.duplicate()
	sorted.sort()
	check(way == sorted and way[0] == 0 and way[-1] == r.size() - 1 and way[-2] == r.size() - 1, "one after the other, and the last blows in front of themselves", str(way))


func _every_trauma() -> void:
	var s: GameSession = account(901)
	var h: HeroData = s.heroes[0]
	var bad: String = ""
	for t: String in Depths.table()["trauma"]:
		h.trauma = t
		for kind: String in Depths.table()["memory"]:
			h.memories.assign([{"kind": kind, "day": 3, "floor": 4, "who": "Ada", "who_id": "nobody", "foe": "goblin", "foe_name": "A goblin"}])
			for r: Dictionary in Depths.rooms(s, h):
				for k: String in ["text", "well", "badly"]:
					if str(r[k]).contains("{"):
						bad = "%s, %s: %s" % [t, kind, r[k]]
	same(bad, "", "every past can be told, with nothing left blank")
	check((Tables.table("memories")["kinds"] as Dictionary).has_all((Depths.table()["memory"] as Dictionary).keys()), "and every memory in the table is one people have")


## Whoever they lost stands there as they were.
func _friend() -> void:
	var s: GameSession = account(902)
	var h: HeroData = ready(s)
	var friend: HeroData = s.heroes[1]
	var look: Dictionary = friend.visual.duplicate()
	h.remember({"kind": "saw_die", "day": 2, "floor": 3, "who": friend.given_name(), "who_id": friend.hero_id})
	s.memorial.record_death(friend, "", 2, "fell", 3)
	s._remove(friend)
	var there: Array = Depths.rooms(s, h).filter(func(r: Dictionary) -> bool: return r["name"] != "")
	check(there.size() == 1 and there[0]["who"] == look and str(there[0]["text"]).contains(friend.given_name()), "a friend who died is there, and looks as they did")


func _word() -> void:
	var s: GameSession = _enter(910, true)
	var h: HeroData = s.hero(s.trial["hero_id"])
	var star: int = h.star_rank
	var was: float = h.loyalty
	h.loyalty = 40.0
	check(not s.speak_in_chamber("shout")["ok"] and not s.speak_in_chamber("_note")["ok"], "not anything can be said")
	check(s.speak_in_chamber("come")["ok"] and h.loyalty == 48.0 and h.star_rank == star, "one thing can, and it stays with them")
	check(not s.speak_in_chamber("walk")["ok"], "once")
	var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	check(back.trial["word"] == "come" and not back.speak_in_chamber("walk")["ok"], "opening the game again gives no second one")
	var lost: GameSession = _enter(940, false)
	check(lost != null and lost.speak_in_chamber("come")["ok"] and lost.conclude_promotion()["ok"] and lost.memorial.fallen.size() == 1, "and a word alone saves nobody")
	check(not s.speak_in_chamber("")["ok"] and not account(903).speak_in_chamber("walk")["ok"], "an empty chamber hears nothing")
	h.loyalty = was


## The Master's light: every room faced brings back whoever the chamber would have kept, but brings no star.
func _light() -> void:
	var s: GameSession = _enter(1000, false)
	var id: String = s.trial["hero_id"]
	var star: int = s.hero(id).star_rank
	var many: int = (s.trial["rooms"] as Array).size() - 1
	check(not s.face_room(many, true)["ok"] and not s.face_room(-1, true)["ok"], "the last room is theirs alone")
	var half: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	for i: int in many:
		check(s.face_room(i, true)["ok"] and not s.face_room(i, true)["ok"], "room %d is faced once" % i)
		half.face_room(i, i > 0)
	check(not half.face_room(0, true)["ok"], "and nobody goes back to one that was missed")
	s = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	var t: Dictionary = s.conclude_promotion()["trial"]
	check(s.hero(id) != null and t.get("back", false) and s.hero(id).star_rank == star and s.memorial.fallen.is_empty(), "every room faced: they walk out, without a star")
	check(s.hero(id).memories.any(func(m: Dictionary) -> bool: return m["kind"] == "came_out") and s.busy() == "", "and know it")
	half.conclude_promotion()
	check(half.hero(id) == null and half.memorial.fallen.size() == 1, "one room missed, and the chamber keeps them")
	var won: GameSession = _enter(1040, true)
	var h: HeroData = won.hero(won.trial["hero_id"])
	h.stress = 60.0
	for i: int in (won.trial["rooms"] as Array).size() - 1:
		won.face_room(i, true)
	check(h.stress < 60.0 and won.conclude_promotion()["ok"], "whoever comes out with a star carries less for it")


## A trial that was under way when the game still showed nothing but a heartbeat.
func _older() -> void:
	var s: GameSession = _enter(960, true)
	var d: Dictionary = s.to_dict()
	(d["trial"] as Dictionary).erase("rooms")
	var old: GameSession = GameSession.from_dict(d)
	check(not old.speak_in_chamber("walk")["ok"] and old.conclude_promotion()["ok"], "a trial from before opens its doors as it would have")
