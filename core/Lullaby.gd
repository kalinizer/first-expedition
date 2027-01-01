class_name Lullaby extends RefCounted
## A song one of them sings and stops halfway, and that somebody who heard it finishes long after the singer is gone.
## GameSession.lullaby = {singer, singer_name, called: their whole name, which their tune comes from, heard, heard_name, gone: the day they were first missed, sung: the day it was last sung,
## whole: whether to the end}. Once in an account. Its chances are its own and move no other's. Words and numbers in data/lullaby.json.


static func table() -> Dictionary:
	return Tables.table("lullaby")


static func dawn(s: GameSession) -> void:
	var day: int = s.clock.day()
	var t: Dictionary = table()
	var song: Dictionary = s.lullaby
	if song.is_empty():
		if day < int(t["from_day"]) or s.heroes.size() < 2:
			return
		var rng: DeterministicStream = DeterministicStream.derive(s.root, "LULLABY", day)
		if not rng.chance(float(t["chance"])):
			return
		var singer: HeroData = rng.pick(s.heroes)
		var heard: HeroData = rng.pick(s.heroes.filter(func(h: HeroData) -> bool: return h != singer))
		var near: Array[String] = s.bonds.bonded_partners(singer.hero_id)
		if not near.is_empty() and s.hero(near[0]) != null:
			heard = s.hero(near[0])
		s.lullaby = {"singer": singer.hero_id, "singer_name": singer.given_name(), "called": singer.hero_name, "heard": heard.hero_id, "heard_name": heard.given_name(), "sung": day, "whole": false}
		_say(s, "begun")
	elif not bool(song["whole"]) and s.hero(str(song["singer"])) == null:
		if not song.has("gone"):
			song["gone"] = day
		elif day - int(song["gone"]) >= int(t["years"]) and s.hero(str(song["heard"])) != null:
			song["whole"] = true
			song["sung"] = day
			_say(s, "finished")


static func _say(s: GameSession, which: String) -> void:
	s.say(str(table()[which]).format({"singer": s.lullaby["singer_name"], "heard": s.lullaby["heard_name"]}), "plain")


## The notes of it as it was last sung: half of the singer's own tune and then nothing, or all of it, slowly.
static func notes(song: Dictionary) -> Array[Dictionary]:
	var whole: Array[Dictionary] = Tune.of(str(song["singer"]), str(song["called"]))
	var out: Array[Dictionary] = []
	for n: Dictionary in whole if bool(song["whole"]) else whole.slice(0, 3):
		out.append({"n": n["n"], "at": float(n["at"]) * Tune.SLOW})
	return out
