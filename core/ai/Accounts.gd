class_name Accounts extends RefCounted
## The Master sees every fight. The people at home only have what the survivors say. Now and then somebody tells it otherwise than it was:
## because they ran, because they did not listen, because it sounds better, or to spare somebody. The Master is the only one who can say so,
## and does not have to. Each account comes from something the fight really wrote down, and the card gives the time of it. What is left
## standing is not over: it is confessed, or somebody else saw it, or it stays. Words and numbers in data/accounts.json.
## GameSession.accounts: {open: {} or account, list: [account], last: day}
## An account: {kind, day, floor, teller, dead, dead_name, other, friend, at, then, saw: [ids], state "open"|"truth"|"alone"|"kept"|"stands"|"confessed"|"out"|"never", due}


static func table() -> Dictionary:
	return Tables.table("accounts")


static func rules() -> Dictionary:
	return table()["rules"]


static func list(s: GameSession) -> Array:
	return s.accounts.get("list", [])


# ------------------------------------------------------------------ what there is to lie about

## After a fight, while the raid is still there.
static func after(s: GameSession, r: Dictionary) -> void:
	if (r["survivors"] as Array).is_empty() or not (s.accounts.get("open", {}) as Dictionary).is_empty() or s.clock.day() - int(s.accounts.get("last", -99)) < int(rules()["gap"]):
		return
	var able: Array[Dictionary] = found(s, r)
	if able.is_empty():
		return
	var used: Array = list(s).slice(-3).map(func(a: Dictionary) -> String: return a["kind"])
	able.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return used.count(x["kind"]) < used.count(y["kind"]) if used.count(x["kind"]) != used.count(y["kind"]) else str(x["kind"]) + x["teller"] < str(y["kind"]) + y["teller"])
	var fewest: int = used.count(able[0]["kind"])
	able = able.filter(func(x: Dictionary) -> bool: return used.count(x["kind"]) == fewest)
	var a: Dictionary = DeterministicStream.derive(s.root, "ACCOUNT", list(s).size()).pick(able)
	s.accounts["open"] = a


## Every untruth this fight would bear, and somebody who would tell it.
static func found(s: GameSession, r: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var here: Array = r["survivors"]
	var line: Array = r["timeline"]
	var kill: Dictionary = {}
	for e: Dictionary in line:
		if e["kind"] in ["boss_kill", "last_kill"] and here.has(e["hero"]):
			kill = e
	for d: Dictionary in line:
		if d["kind"] != "death":
			continue
		var friend: String = _closest(s, d["hero"])
		if str(d["killer"]) == "the closing portal":
			for id: String in here:
				if _would(s, id, "portal"):
					_add(s, out, r, "portal", id, d, d, friend, [])
			continue
		for id: String in d.get("idle", []):          # a few steps away, and hardly a scratch on them
			if here.has(id) and _would(s, id, "late"):
				_add(s, out, r, "late", id, d, d, friend, d["near"])
		if float(d.get("fear", 0.0)) >= float(rules()["afraid"]) and friend != "":
			for id: String in d.get("near", []):
				if here.has(id) and id != friend and _would(s, id, "kind"):
					_add(s, out, r, "kind", id, d, d, friend, d["near"])
		for e: Dictionary in line:
			var ago: float = float(d["at"]) - float(e["at"])
			if ago < 0.0 or ago > float(rules()["before"]) or not e.has("hero"):
				continue
			if e["kind"] == "panic" and here.has(e["hero"]) and (d.get("near", []) as Array).has(e["hero"]) and _would(s, e["hero"], "ran"):
				_add(s, out, r, "ran", e["hero"], d, e, friend, d["near"])
			elif e["kind"] == "refusal" and here.has(e["hero"]) and _would(s, e["hero"], "refused"):
				_add(s, out, r, "refused", e["hero"], d, e, friend, here)
	if not kill.is_empty():
		for id: String in here:
			if id != kill["hero"] and _would(s, id, "credit"):
				_add(s, out, r, "credit", id, {}, kill, "", here, kill["hero"])
	return out


static func _add(s: GameSession, out: Array[Dictionary], r: Dictionary, kind: String, teller: String, d: Dictionary, e: Dictionary, friend: String, saw: Array, other: String = "") -> void:
	if friend == teller:                 # the one they would be telling it to is somebody else
		friend = ""
	if friend == "" and kind in ["ran", "kind", "late"]:
		for h: HeroData in s.heroes:
			if friend == "" and h.hero_id != teller:
				friend = h.hero_id
	if friend == "" and kind in ["ran", "kind", "late"]:
		return
	out.append({"kind": kind, "day": s.clock.day(), "floor": int(r["floor"]), "teller": teller, "teller_name": s.hero(teller).given_name(), "dead": str(d.get("hero", "")), "dead_name": str(d.get("name", "")).get_slice(" ", 0), "other": other,
		"friend": friend, "bonded": s.bonds.bonded_partners(str(d.get("hero", ""))).has(friend), "at": float(e["at"]), "then": float(d.get("at", 0.0)), "saw": saw.filter(func(id: String) -> bool: return (r["survivors"] as Array).has(id) and id != teller and id != other), "state": "open", "due": 0})


## Who tells it otherwise. Somebody who trusts the Master enough says it as it was.
static func _would(s: GameSession, id: String, kind: String) -> bool:
	var h: HeroData = s.hero(id)
	if h == null:
		return false
	match kind:
		"kind":
			return h.has_trait("Loyal") or h.has_trait("Protective") or h.has_trait("Stoic") or h.loyalty >= 55.0
		"credit":
			return h.has_trait("Proud") or h.has_trait("Reckless")
		"portal":
			return h.loyalty < 60.0 or h.has_trait("Cautious")
	return h.loyalty < float(rules()["honest"]) and not h.has_trait("Stoic")


static func _closest(s: GameSession, dead: String) -> String:
	for id: String in s.bonds.bonded_partners(dead):
		if s.hero(id) != null:
			return id
	var best: String = ""
	var most: float = 0.0
	for h: HeroData in s.heroes:
		var near: float = float(s.bonds.closeness.get(SocialBondManager._key(dead, h.hero_id), 0.0))
		if near > most:
			most = near
			best = h.hero_id
	return best


# ------------------------------------------------------------------ the morning after

static func _name(s: GameSession, id: String) -> String:
	var h: HeroData = s.hero(id)
	return h.given_name() if h != null else "Somebody"


static func _clock(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]


static func values(s: GameSession, a: Dictionary) -> Dictionary:
	var v: Dictionary = {"teller": a["teller_name"], "dead": a["dead_name"], "other": _name(s, a["other"]), "friend": _name(s, a["friend"]), "at": _clock(a["at"]), "then": _clock(a["then"]), "witness": _name(s, str(a.get("witness", "")))}
	v["dead_id"] = str(a["dead"])
	v["said"] = str(table()["kinds"][a["kind"]]["said"]).format(v)
	return v


static func asks(s: GameSession) -> Dictionary:
	var a: Dictionary = s.accounts.get("open", {})
	if a.is_empty():
		return {}
	var gone: bool = [a["teller"], a["other"], a["friend"]].any(func(id: String) -> bool: return id != "" and s.hero(id) == null)
	if gone or Today.settled(s, str(a["dead"])) or s.clock.day() - int(a["day"]) > int(rules()["stale"]):
		s.accounts["open"] = {}
		return {}
	var v: Dictionary = values(s, a)
	var row: Dictionary = table()["kinds"][a["kind"]]
	v.merge({"title": str(row["title"]).format(v), "words": "%s\n\n%s" % [str(row["says"]).format(v), str(row["saw"]).format(v)]})
	for i: int in 3:
		var c: Dictionary = table()["choices"][a["kind"]][i]
		v["say%d" % i] = str(c["label"]).format(v)
		v["hint%d" % i] = str(c["hint"]).format(v)
	var out: Dictionary = CourtyardEvents._event(s.hero(a["teller"]), s.hero(a["other"] if a["other"] != "" else a["friend"]) if a["other"] != "" or a["friend"] != "" else null, v)
	out["id"] = "account"
	return out


static func answered(s: GameSession, e: Dictionary) -> void:
	if not e.has("account") or (s.accounts.get("open", {}) as Dictionary).is_empty():
		return
	var a: Dictionary = s.accounts["open"]
	s.accounts["open"] = {}
	s.accounts["last"] = s.clock.day()
	(s.accounts.get_or_add("list", []) as Array).append(a)
	var c: Dictionary = table()["choices"][a["kind"]][int(e["account"])]
	a["state"] = c["end"]
	for who: String in ["teller", "friend", "other", "all"]:
		if c.has(who):
			for h: HeroData in s.heroes:
				if who == "all" or h.hero_id == a[who]:
					for k: String in c[who]:
						h.call("add_" + k, float(c[who][k]))
	s.say(str(c["after"]).format(values(s, a)), "bond")
	var teller: HeroData = s.hero(a["teller"])
	if c.get("feud", false) and s.hero(a["friend"]) != null and teller != null and a["bonded"]:
		s.bonds.bind(s.hero(a["friend"]), teller, "sworn_enemies", "Bad Blood", str(table()["kinds"][a["kind"]]["title"]).format(values(s, a)))
	if c["end"] == "truth" and a["kind"] in ["ran", "late"]:
		Mornings.apart(s, a["friend"], a["teller"], int(a["floor"]))
	if c.get("word", false):              # the Master says it as it was, also when it is not pleasant
		Reading.seen(s, "word", true, a["saw"])
	if c.get("blamed", false):
		Reading.seen(s, "wait", false, [])
	_blame(s, a, c["end"] == "stands")
	match str(c["end"]):
		"alone":
			a["due"] = s.clock.day() + 1
		"stands":
			var days: Array = rules()["wait"]
			a["due"] = s.clock.day() + DeterministicStream.derive(s.root, "ACCOUNT", 5000 + list(s).size()).range_i(int(days[0]), int(days[1]))
	_wall(s, a, "" if c["end"] == "truth" else str(table()["text"]["wall"]))


## In what is told of this death, whether it was the Master's fault. See Witness.
static func _blame(s: GameSession, a: Dictionary, master: bool) -> void:
	if not bool(table()["kinds"][a["kind"]].get("blames", false)):
		return
	for story: Dictionary in s.stories:
		if story["kind"] == "death" and story["about_id"] == a["dead"] and a["dead"] != "":
			if master:
				if (story["versions"] as Dictionary).has(a["teller"]):
					story["versions"][a["teller"]]["blame"] = "master"
				continue
			# Only who was in on it knows today. The others hear it at supper, one from the other. See Witness.supper
			var know: Array = [a["teller"], a["friend"], a["other"], str(a.get("witness", ""))] + (a["saw"] as Array)
			Witness.set_right(s, story, know.filter(func(id: String) -> bool: return id != "" and s.hero(id) != null))


## The wall says it the way it is told here. What really happened stands above it, and only the Master reads that.
static func _wall(s: GameSession, a: Dictionary, text: String) -> void:
	for f: Dictionary in s.memorial.fallen:
		if a["dead"] != "" and f["id"] == a["dead"]:
			f["told"] = text.format(values(s, a))


static func dawn(s: GameSession) -> void:
	for a: Dictionary in list(s):
		if int(a["due"]) == 0 or s.clock.day() < int(a["due"]):
			continue
		a["due"] = 0
		var teller: HeroData = s.hero(a["teller"])
		var other: String = a["other"] if a["other"] != "" else a["friend"]
		if teller == null or other != "" and s.hero(other) == null:
			a["state"] = "never"
			continue
		var close: Array = (a["saw"] as Array).filter(func(id: String) -> bool: return s.hero(id) != null and id != other and not s.hero(id).has_trait("Stoic"))
		var how: String = "confess" if a["state"] == "alone" or a["kind"] != "kind" and teller.loyalty >= float(rules()["confess"]) else "out" if not close.is_empty() else "never"
		if how == "never":
			a["state"] = "never"
			s.say(str(table()["later"]["never"]).format(values(s, a)))
			continue
		var alone: bool = a["state"] == "alone"
		a["state"] = "confessed" if how == "confess" else "out"
		if how == "out":
			a["witness"] = close[0]
		s.say(str(table()["later"][how][a["kind"]]).format(values(s, a)), "good" if how == "confess" else "bad")
		_blame(s, a, false)
		_wall(s, a, str(table()["text"]["true"]))
		if how == "confess":
			teller.add_stress(-10.0)
			teller.add_loyalty(5.0 if alone else 2.0)
			if s.hero(other) != null:
				s.hero(other).add_stress(3.0)
			continue
		teller.add_stress(10.0)
		if s.hero(other) != null:
			s.hero(other).add_loyalty(-5.0 if a["kind"] != "kind" else -2.0)
			s.hero(other).add_stress(6.0)
			if a["kind"] == "ran" and a["bonded"]:
				s.bonds.bind(s.hero(other), teller, "sworn_enemies", "Bad Blood", str(table()["kinds"]["ran"]["title"]).format(values(s, a)))
		if a["kind"] in ["ran", "late"]:
			Mornings.apart(s, other, a["teller"], int(a["floor"]))
		if a["kind"] in ["ran", "credit", "late"]:          # you had known
			Reading.seen(s, "word", false, [other, a["witness"]])


## For somebody's page: what they told the others, and only you know that it was not so.
static func carries(s: GameSession, id: String) -> String:
	for a: Dictionary in list(s):
		if a["teller"] == id and a["state"] in ["stands", "never", "kept", "alone"]:
			return str(table()["text"]["carries"]).format(values(s, a))
	return ""
