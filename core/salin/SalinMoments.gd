class_name SalinMoments extends RefCounted
## Stage 3: moments worth a word, and how they are handed on and lost. Words and numbers in data/salin_moments.json.
## Nothing here is made up: every offer points at an entry of the timeline, and what the entry does not say comes from what the bodies
## still carry when the fight is over (whom an enemy was after, who struck it, whom it could not get past).
## GameSession.salin["offers"]: [{shape, roles, fits, beats, place, day, line, entry: number in the timeline, at, people: {role: hero id}, saw: [ids], words: [3]}]
## GameSession.salin["heard_from"]: {who listened: {moment id: [eyewitnesses who told them]}}


static func table() -> Dictionary:
	return Tables.table("salin_moments")


static func rules() -> Dictionary:
	return table()["rules"]


# ------------------------------------------------------------------ what there is to name

static func after(s: GameSession, r: Dictionary) -> void:
	if not Salin.on(s, "full"):
		return
	s.salin["offers"] = found(s, r)


## They are there until one has a word, or until the next fight.
static func offers(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if Salin.on(s, "full") and s.raid == null:
		out.assign(s.salin.get("offers", []))
	return out


## What this fight really had in it, the best first, while the raid is still there.
static func found(s: GameSession, r: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var line: Array = r["timeline"]
	for i: int in line.size():
		match line[i]["kind"]:
			"chain":
				_chain(s, r, i, out)
			"pair":
				_pair(s, r, i, out)
			"part", "guard":
				_broke(s, r, i, out)
			"boss_kill", "last_kill":
				_drew(s, r, i, out)
			"evac":
				_held(s, r, i, out)
	var rank: Callable = func(o: Dictionary) -> int: return int(table()["shapes"][o["shape"]]["rank"])
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return rank.call(x) < rank.call(y) if rank.call(x) != rank.call(y) else int(x["entry"]) < int(y["entry"]))
	var best: Array[Dictionary] = []
	for other_kind: bool in [true, false]:        # three different things before three times the same
		for o: Dictionary in out:
			if best.size() < int(rules()["offers"]) and not best.any(func(b: Dictionary) -> bool: return b["shape"] == o["shape"] and (other_kind or b["people"] == o["people"] and b["fits"] == o["fits"])):
				best.append(o)
	var taken: Array = []                    # no two cards suggest the same word
	for o: Dictionary in best:
		o["words"] = _suggest(s, o["shape"], taken)
		taken.append_array(o["words"])
	return best


static func _chain(s: GameSession, r: Dictionary, i: int, out: Array[Dictionary]) -> void:
	var e: Dictionary = r["timeline"][i]
	for c: Dictionary in CombatRules.chains():
		if c["name"] == e["what"] and (table()["chains"] as Dictionary).has(c["id"]):
			_add(s, r, i, out, table()["chains"][c["id"]], _called(s, str(e["with"]), e["hero"]), e["hero"], _foe(s, str(e["on"])))


## The entry does not name the enemy. It is known when there was only one it could have been.
static func _pair(s: GameSession, r: Dictionary, i: int, out: Array[Dictionary]) -> void:
	var e: Dictionary = r["timeline"][i]
	_add(s, r, i, out, "pair", _called(s, str(e["with"]), e["hero"]), e["hero"], _foe(s, str(e.get("on", ""))), str(e["what"]))


## One of them took something off a boss, and another ended him.
static func _broke(s: GameSession, r: Dictionary, i: int, out: Array[Dictionary]) -> void:
	var e: Dictionary = r["timeline"][i]
	for k: Dictionary in (r["timeline"] as Array).slice(i + 1):
		if k["kind"] == "boss_kill":
			var what: String = "the guard" if e["kind"] == "guard" else "the " + str(e["what"]).to_lower().trim_prefix("the ")
			_add(s, r, i, out, "broke", e["hero"], k["hero"], _foe(s, str(k["target"])), what)
			return


## Whoever fell was after somebody, and it was somebody else who struck.
static func _drew(s: GameSession, r: Dictionary, i: int, out: Array[Dictionary]) -> void:
	var e: Dictionary = r["timeline"][i]
	var by: CombatUnit = _body(s, e["hero"])
	if by == null:
		return
	var foe: CombatUnit = null
	for m: CombatUnit in s.raid.units:
		if m.team == 1 and m.dead and m.label == e["target"] and int(m.lived.get("last", -1.0)) == by.uid and absf(s.raid.time - m.state_time - float(e["at"])) <= float(rules()["slack"]):
			foe = m
	if foe == null:
		return
	var prey: CombatUnit = s.raid.unit(foe.target)
	if prey == null or prey.hero == null:
		return
	var sort: String = Ways.sort_of(foe)          # blows from the side are counted for a sort: they are his when he was the only one of it
	var alone: bool = s.raid.units.filter(func(m: CombatUnit) -> bool: return m.team == 1 and Ways.sort_of(m) == sort).size() == 1
	_add(s, r, i, out, "behind" if alone and Lived.count(by, "from_behind", sort) > 0.0 else "drew", prey.hero.hero_id, e["hero"], foe)


## They were called back, and one of them was still in somebody's way when the others were through.
static func _held(s: GameSession, r: Dictionary, i: int, out: Array[Dictionary]) -> void:
	for m: CombatUnit in s.raid.units:
		var a: CombatUnit = s.raid.unit(m.held_by) if m.team == 1 and m.active() else null
		if a == null or a.hero == null or not a.gone:
			continue
		for b: CombatUnit in s.raid.units:
			if b != a and b.hero != null and b.gone and (r["survivors"] as Array).has(b.hero.hero_id):
				_add(s, r, i, out, "held", a.hero.hero_id, b.hero.hero_id, m)
				return


## Adds it when both of them came home and it is known whom it was done to.
static func _add(s: GameSession, r: Dictionary, i: int, out: Array[Dictionary], shape: String, a: String, b: String, foe: CombatUnit, what: String = "") -> void:
	if a == "" or b == "" or a == b or foe == null or not [a, b].all(func(id: String) -> bool: return (r["survivors"] as Array).has(id) and s.hero(id) != null):
		return
	var row: Dictionary = table()["shapes"][shape]
	var saw: Array = []
	for m: CombatUnit in s.raid.units:       # near was whoever had a blade or an arrow in the same one, or in one of the same name
		if m.team == 1 and m.label == foe.label:
			for id: String in m.scars:
				if not saw.has(id) and id != a and id != b and (r["survivors"] as Array).has(id) and s.hero(id) != null:
					saw.append(id)
	out.append({"shape": shape, "roles": ["a", "b"], "fits": fits(foe), "beats": (row["beats"] as Array).duplicate(true), "place": str(r["floor_name"]), "day": s.clock.day(),
		"line": str(row["says"]).format({"a": s.hero(a).given_name(), "b": s.hero(b).given_name(), "foe": _the(s, foe), "what": what}),
		"entry": i, "at": float(r["timeline"][i]["at"]), "people": {"a": a, "b": b}, "saw": saw, "words": []})


## What sort of enemy a moment is for: boss, archer, brute or melee.
static func fits(m: CombatUnit) -> String:
	return table()["sorts"][Ways.sort_of(m)]


static func _body(s: GameSession, id: String) -> CombatUnit:
	for u: CombatUnit in s.raid.units:
		if u.hero != null and u.hero.hero_id == id:
			return u
	return null


## The one of ours an entry only gives by name. "" when two are called that.
static func _called(s: GameSession, label: String, but: String) -> String:
	var all: Array = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and u.label == label and u.hero.hero_id != but)
	return (all[0] as CombatUnit).hero.hero_id if all.size() == 1 else ""


## One of theirs by that name, or by no name when all of them were of one. Null when it cannot be known.
static func _foe(s: GameSession, label: String) -> CombatUnit:
	var all: Array = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.team == 1 and (label == "" or u.label == label))
	if all.is_empty() or all.any(func(u: CombatUnit) -> bool: return u.label != all[0].label or fits(u) != fits(all[0])):
		return null
	return all[0]


## "the Goblin Warlord", "a Goblin" when there was more than one, and a name where it had one.
static func _the(s: GameSession, m: CombatUnit) -> String:
	if m.label.begins_with("The "):
		return "the " + m.label.substr(4)
	if m.label != str(MonsterFactory.row(m.kind)["name"]) and m.elite == "":
		return m.label
	var same: int = s.raid.units.filter(func(o: CombatUnit) -> bool: return o.team == 1 and o.label == m.label).size()
	return Tables.a_or_an(m.label) if same > 1 else "the " + m.label


## Three short words that fit and are still free. No luck in it: another day begins further down the list.
static func _suggest(s: GameSession, shape: String, taken: Array) -> Array:
	var free: Callable = func(w: String) -> bool: return not taken.has(w) and _clash(s, w) == false
	var own: Array = table()["shapes"][shape]["words"]
	var n: int = s.clock.day() % own.size()
	return (own.slice(n) + own.slice(0, n) + (table()["spare"] as Array)).filter(free).slice(0, 3)


# ------------------------------------------------------------------ the name

static func _bare(word: String) -> String:
	return word.trim_suffix("!").to_lower()


static func _clash(s: GameSession, word: String) -> bool:
	return (Salin.book(s)["moments"] as Dictionary).values().any(func(m: Dictionary) -> bool: return _bare(m["word"]) == _bare(word))


## "" when this can be shouted, else what is wrong with it.
static func wrong(s: GameSession, word: String) -> String:
	var t: Dictionary = table()["no"]
	var letters: String = word.trim_suffix("!")
	for i: int in letters.length():
		if letters[i].to_lower() == letters[i].to_upper():
			return t["letters"]
	if letters.length() < int(rules()["least"]):
		return t["least"]
	if letters.length() > int(rules()["most"]):
		return t["most"]
	return t["clash"] if _clash(s, word) else ""


static func name_it(s: GameSession, i: int, word: String) -> Dictionary:
	var t: Dictionary = table()["no"]
	if s.raid != null:
		return GameSession.no(t["raid"])
	var all: Array[Dictionary] = offers(s)
	if i < 0 or i >= all.size():
		return GameSession.no(t["none"])
	var book: Dictionary = Salin.book(s)
	if (book["moments"] as Dictionary).keys().filter(func(m: String) -> bool: return not SalinCore.lost(book, m)).size() >= int(rules()["words"]):
		return GameSession.no(t["full"])
	var w: String = word.strip_edges()
	var why: String = wrong(s, w)
	if why != "":
		return GameSession.no(why)
	var o: Dictionary = all[i]
	var did: Array = (o["people"] as Dictionary).values().filter(func(id: String) -> bool: return s.hero(id) != null)
	if did.is_empty():
		return GameSession.no(t["gone"])
	var n: int = (book["moments"] as Dictionary).size() + 1
	while (book["moments"] as Dictionary).has("w%d" % n):
		n += 1
	var v: String = SalinCore.add(book, {"id": "w%d" % n, "word": w, "day": o["day"], "place": o["place"], "roles": o["roles"], "fits": o["fits"], "beats": o["beats"], "line": o["line"], "who": (o["people"] as Dictionary).duplicate()})
	var trust: Dictionary = Salin.table()["trust"]
	for id: String in did:
		SalinCore.give(book, id, v, "did", "", float(trust["did"]), int(o["day"]))
	for id: String in o["saw"]:
		if s.hero(id) != null:
			SalinCore.give(book, id, v, "saw", "", float(trust["saw"]), int(o["day"]))
	s.salin["offers"] = []
	return GameSession.OK


# ------------------------------------------------------------------ from mouth to mouth

static func dawn(s: GameSession) -> void:
	if not Salin.on(s, "full") or _table_laid(s):
		return
	var book: Dictionary = Salin.book(s)
	var before: Dictionary = {}              # what is heard tonight is not passed on tonight
	for m: String in book["moments"]:
		before[m] = SalinCore.holders(book, m).size()
	var all: Array[Dictionary] = _could(s)
	if all.is_empty():
		return
	var rng: DeterministicStream = s._next_stream("SALIN_TOLD")
	var said: String = ""
	for n: int in int(rules()["tellings"]):
		var friends: Array = all.filter(func(p: Dictionary) -> bool: return p["friend"])
		if all.is_empty():
			break
		if not rng.chance(float(rules()["friend" if not friends.is_empty() else "other"])):
			continue
		var p: Dictionary = rng.pick(friends if not friends.is_empty() else all)
		var got: String = tell(s, p["from"], p["to"], p["moment"], rng.range_i(0, 9999))
		if got == "right" or said == "" and got == "new" and int(before[p["moment"]]) == 1:
			said = str(table()["told"]["right" if got == "right" else "saved"]).format({"who": s.hero(p["to"]).given_name(), "from": s.hero(p["from"]).given_name(), "word": quoted(book["moments"][p["moment"]]["word"])})
		all = all.filter(func(o: Dictionary) -> bool: return o["to"] != p["to"])
	if said != "":
		s.say(said, "bond")


## The table of last evening is stage 4's business, and does all the telling of that night.
static func _table_laid(s: GameSession) -> bool:
	var t: Variant = s.salin.get("table")
	return t is Dictionary and (t as Dictionary).has("day") and int(t["day"]) >= s.clock.day() - 1


## Everybody at home who could tell somebody something new: the word itself, or, from one who was there, how it really went.
static func _could(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var book: Dictionary = Salin.book(s)
	var home: Array = s.heroes.map(func(h: HeroData) -> String: return h.hero_id).filter(func(id: String) -> bool: return s.raid == null or not s.raid_squad.has(id))
	for m: String in book["moments"]:
		for from: String in home:
			var has: Dictionary = SalinCore.of(book, from, m)
			if has.is_empty():
				continue
			for to: String in home:
				if to == from or s.bonds.feuding(from, to):
					continue
				var had: Dictionary = SalinCore.of(book, to, m)
				if had.is_empty() or has["how"] != "heard" and not SalinCore.right(book, had["version"]) and not _told(s, to, m).has(from):
					out.append({"moment": m, "from": from, "to": to, "friend": s.bonds.bonded_partners(from).has(to)})
	return out


static func _told(s: GameSession, who: String, moment: String) -> Array:
	return ((s.salin.get("heard_from", {}) as Dictionary).get(who, {}) as Dictionary).get(moment, [])


## One telling, for the night and for the table. Returns "new" (now they have heard of it, with one part wrong), "right" (the second
## who was there has told them, and now they have it as it was), "again" (nothing they did not believe already) or "" (nobody could say).
static func tell(s: GameSession, from: String, to: String, moment: String, roll: int) -> String:
	var book: Dictionary = Salin.book(s)
	var has: Dictionary = SalinCore.of(book, from, moment)
	var had: Dictionary = SalinCore.of(book, to, moment)
	if has.is_empty() or s.hero(to) == null or not had.is_empty() and had["how"] != "heard":
		return ""
	if has["how"] != "heard":
		var by: Array = ((s.salin.get_or_add("heard_from", {}) as Dictionary).get_or_add(to, {}) as Dictionary).get_or_add(moment, [])
		if not by.has(from):
			by.append(from)
		if by.size() >= 2 and (had.is_empty() or not SalinCore.right(book, had["version"])):
			SalinCore.give(book, to, SalinCore.true_version(moment), "heard", from, maxf(float(rules()["sure"]), trust_in(s, to, from)), s.clock.day())
			return "right"
	if not had.is_empty():
		return "again"
	SalinCore.give(book, to, SalinCore.misheard(book, has["version"], roll), "heard", from, trust_in(s, to, from), s.clock.day())
	return "new"


## How sure somebody is of what they only heard from this one.
static func trust_in(s: GameSession, who: String, from: String) -> float:
	var t: float = float(Salin.table()["trust"]["heard"])
	if s.bonds.bonded_partners(who).has(from):
		t += float(rules()["friend_trust"])
	elif s.bonds.feuding(who, from):
		t += float(rules()["feud_trust"])
	return clampf(t, 0.0, 1.0)


static func quoted(word: String) -> String:
	return "\u201c%s\u201d" % word


# ------------------------------------------------------------------ the end of a word

static func lost(s: GameSession, mark: Dictionary) -> void:
	if not Salin.on(s, "full"):
		return
	var v: Dictionary = {"name": mark["name"], "word": quoted(mark["word"])}
	for who: String in s.salin.get("heard_from", {}):
		(s.salin["heard_from"][who] as Dictionary).erase(mark["moment"])
	s.memorial.record_word({"word": mark["word"], "last": mark["last"], "name": mark["name"], "day": int(mark["day"]), "line": str(table()["lost"]["wall"]).format(v)})
	s.say(str(table()["lost"]["say"]).format(v), "grief")
