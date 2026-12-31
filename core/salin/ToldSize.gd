class_name ToldSize extends RefCounted
## Stage 5: how large somebody is in what is told of them, beside what they really did. 1.0 when what is said is what was.
## It only reads: Accounts (untruths that still stand), Minds and Witness (what each of the living holds), Deeds (what was). No chance.
## Nothing is saved. What was worked out is kept until the hour, the deeds, the people or an account change.

static var worked: int = 0               # how often it was really worked out, for the tests
static var _key: String = ""
static var _kept: Dictionary = {}        # hero id -> [size, why]


static func table() -> Dictionary:
	return Tables.table("salin_shadows")


## 0.5 to 2.2.
static func of(s: GameSession, id: String) -> float:
	return _told(s, id)[0]


## The same in one sentence, or "" when there is nothing to say.
static func why(s: GameSession, id: String) -> String:
	return _told(s, id)[1]


static func after(_s: GameSession, _r: Dictionary) -> void:
	pass


static func dawn(_s: GameSession) -> void:
	pass


static func _told(s: GameSession, id: String) -> Array:
	if s == null or not Salin.on(s, "shadows") or s.hero(id) == null:
		return [1.0, ""]
	var key: String = _state(s)
	if key != _key:
		_key = key
		_kept.clear()
	if not _kept.has(id):
		_kept[id] = _work_out(s, s.hero(id))
	return _kept[id]


## Changes whenever something is said, done or put right. Supper falls on an hour, so the hour is enough for that.
static func _state(s: GameSession) -> String:
	var ends: PackedStringArray = [str(s.get_instance_id()), str(s.clock.hours), str(s.mesh.get("next", 1)), str(s.stories.size()), str(s.heroes.size())]
	for a: Dictionary in _accounts(s):
		ends.append(str(a["state"]))
	return "|".join(ends)


static func _accounts(s: GameSession) -> Array:
	var open: Dictionary = s.accounts.get("open", {})
	return Accounts.list(s) if open.is_empty() else Accounts.list(s) + [open]


static func _work_out(s: GameSession, h: HeroData) -> Array:
	worked += 1
	var t: Dictionary = table()
	var parts: Array[Array] = []         # [how much, which sentence, its words]
	_from_accounts(s, h.hero_id, parts)
	_from_deeds(s, h.hero_id, parts)
	_from_blame(s, h.hero_id, parts)
	var sum: float = 0.0
	for p: Array in parts:
		sum += float(p[0])
	if absf(sum) < float(t["quiet"]):
		return [1.0, ""]
	var most: Array = []
	for p: Array in parts:               # the sentence is the one that weighs most, and says the same as the size
		if signf(p[0]) == signf(sum) and (most.is_empty() or absf(p[0]) > absf(most[0])):
			most = p
	var words: Dictionary = {"name": h.given_name()}
	words.merge(most[2])
	return [snappedf(clampf(1.0 + sum, float(t["least"]), float(t["most"])), 0.01), str(t["why"][most[1]]).format(words)]


static func _others(s: GameSession, id: String) -> Array[HeroData]:
	return s.heroes.filter(func(o: HeroData) -> bool: return o.hero_id != id)


# ------------------------------------------------------------------ what was told at the table

static func _from_accounts(s: GameSession, id: String, parts: Array[Array]) -> void:
	var t: Dictionary = table()
	for a: Dictionary in _accounts(s):
		var row: Dictionary = t["lies"].get(a["kind"], {})
		if not (t["stands"] as Array).has(a["state"]):
			continue
		for who: String in row:
			if a[who] != id:
				continue
			# Whoever saw it knows better and says nothing, so it is still what is said here, only not as loudly
			var others: Array[HeroData] = _others(s, a["teller"])
			var fooled: int = others.filter(func(o: HeroData) -> bool: return not (a["saw"] as Array).has(o.hero_id) and o.hero_id != a["other"]).size()
			var share: float = float(fooled) / maxi(1, others.size())
			var age: float = s.clock.day() - int(a["day"])
			var left: float = 1.0 - clampf((age - float(t["fresh_days"])) / (float(t["gone_days"]) - float(t["fresh_days"])), 0.0, 1.0)
			parts.append([float(row[who]) * lerpf(float(t["in_the_know"]), 1.0, share) * left, a["kind"] if who == "teller" else "robbed",
				{"dead": a["dead_name"], "other": Deeds.name_of(s, a["other"]) if who == "teller" else a["teller_name"]}])


# ------------------------------------------------------------------ what they hold about what was done

static func _from_deeds(s: GameSession, id: String, parts: Array[Array]) -> void:
	var t: Dictionary = table()
	var others: Array[HeroData] = _others(s, id)
	if others.is_empty():
		return
	var did: float = 0.0
	var unspoken: float = 0.0
	for deed: Dictionary in Deeds.all(s):
		var kind: String = deed["kind"]
		if not (deed["who"] as Array).has(id) or not (t["deeds"] as Dictionary).has(kind) and kind != "refused":
			continue
		var know: float = 0.0
		var grown: float = 0.0
		var wrong: Dictionary = {}       # a way of seeing it that is not so -> how many see it so
		for m: Dictionary in _held(s, deed, others):
			know += 1.0
			grown += float(m["grown"]) / float(Deeds.rules()["grown_most"])
			if Minds.fair(deed, {"take": m["take"], "grown": 0}) == "false":
				wrong[m["take"]] = float(wrong.get(m["take"], 0.0)) + 1.0
		var n: float = others.size()
		if kind == "refused":
			if int(deed["facts"].get("cost", 0)) > 0:        # brave is an opinion, until somebody died of it
				_wrong(parts, t, "brave", _held(s, deed, others).filter(func(m: Dictionary) -> bool: return m["take"] == "brave").size() / n, {})
			_wrong(parts, t, "danger", float(wrong.get("danger", 0.0)) / n, {})
			continue
		var worth: float = float(t["deeds"][kind])
		if grown > 0.0:
			parts.append([worth * float(t["grown"]) * grown / n, "grown", {}])
		if kind == "boss":
			var helped: int = int(deed["facts"].get("helped", 0))
			_wrong(parts, t, "alone", float(wrong.get("hero", 0.0)) / n, {"by": deed["by"], "helped": helped}, "alone_one" if helped == 1 else "alone")
			if int(deed["facts"].get("alone", 0)) == 1:
				_wrong(parts, t, "shared", float(wrong.get("all_of_us", 0.0)) / n, {"by": deed["by"]})
		if s.clock.day() - int(deed["day"]) >= int(t["silent"]["after"]):      # before that, word has not had time to go round
			did += worth
			unspoken += worth * (1.0 - know / n)
	if did > 0.0:
		var hush: float = clampf((unspoken / did - float(t["silent"]["from"])) / (1.0 - float(t["silent"]["from"])), 0.0, 1.0)
		if hush > 0.0:
			parts.append([-float(t["silent"]["most"]) * hush * minf(1.0, did / float(t["silent"]["enough"])), "silent", {}])


static func _wrong(parts: Array[Array], t: Dictionary, what: String, share: float, words: Dictionary, say: String = "") -> void:
	if share > 0.0:
		parts.append([float(t[what]) * share, say if say != "" else what, words])


## What each of these holds about it. Whoever knows nothing of it is not in the list.
static func _held(s: GameSession, deed: Dictionary, people: Array[HeroData]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for h: HeroData in people:
		var m: Dictionary = Minds.of(s, deed, h.hero_id)
		if not m.is_empty():
			out.append(m)
	return out


## Said to be to blame for a death. Not counted where they really left somebody.
static func _from_blame(s: GameSession, id: String, parts: Array[Array]) -> void:
	var others: Array[HeroData] = _others(s, id)
	for story: Dictionary in s.stories:
		if story["kind"] != "death":
			continue
		var n: int = 0
		for h: HeroData in others:
			var v: Dictionary = (story["versions"] as Dictionary).get(h.hero_id, {})
			n += int(v.get("blame_id", "") == id and not str(v["blame"]) in ["", "master"])
		if n > 0 and not _accounts(s).any(func(a: Dictionary) -> bool: return a["teller"] == id and a["dead"] == story["about_id"] and a["kind"] in ["ran", "late", "refused"]):
			_wrong(parts, table(), "blamed", float(n) / others.size(), {"dead": story["about"], "by": story["by"]})
