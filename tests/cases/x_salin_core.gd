extends TestCase
## The heart of Salin, pushed hard: one mistake at a time and a real one, versions that stay as they were made, long lines of tellers,
## marks that are left once, a book that comes back from a file, and a switch that forgets nothing.

const BUILT: int = 160
const CHAIN: int = 30
const LETTERS: String = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-:.>"

var _all: Array[Dictionary] = []


func title() -> String:
	return "The heart of Salin"


func run() -> void:
	_all = [Salin.table()["ready"]]
	var rng: DeterministicStream = DeterministicStream.derive(20261231, "SALIN", 7)
	for i: int in BUILT:
		_all.append(_build(rng, i + 1))
	_mistakes()
	_misheard()
	_chains()
	_forgetting()
	_files()
	_switch()
	_old_account()
	finished = true


## Two roles, two to four beats, steps without a gap, nobody doing two things in one step.
func _build(rng: DeterministicStream, n: int) -> Dictionary:
	var beats: Array = []
	var many: int = 2 + n % 3
	var step: int = 0
	var busy: Array = []                     # who has something to do in this step already
	for i: int in many:
		var who: String = ["a", "b"][rng.range_i(0, 1)] if i > 0 else "a"
		if i == many - 1 and not beats.any(func(b: Dictionary) -> bool: return b["who"] == "b"):
			who = "b"
		if busy.has(who) or i > 0 and rng.chance(0.5):
			step += 1
			busy = []
		busy.append(who)
		var does: String = Salin.table()["acts"][rng.range_i(0, 3)]
		var side: String = ["", "front", "behind", "left", "right"][rng.range_i(0, 4)]
		beats.append({"who": who, "does": does, "to": ["target", "mate"][rng.range_i(0, 1)], "side": side, "when": step})
	return {"id": "w%d" % n, "word": "Word", "day": n, "place": "Floor 1", "roles": ["a", "b"], "fits": "boss", "beats": beats, "line": ""}


## What a telling comes to, whatever order the beats are written in and whatever number the first step has.
func _meaning(beats: Array) -> Array:
	var steps: Array = []
	for b: Dictionary in beats:
		if not steps.has(int(b["when"])):
			steps.append(int(b["when"]))
	steps.sort()
	var out: Array = beats.map(func(b: Dictionary) -> String: return "%d %s %s %s %s" % [steps.find(int(b["when"])), b["who"], b["does"], b["to"], b["side"]])
	out.sort()
	return out


## Which parts are told differently: any of who, does, to, side, when, or missing.
func _parts(truth: Array, told: Array) -> Array:
	if told.size() != truth.size():
		for i: int in truth.size():
			var rest: Array = truth.duplicate(true)
			rest.remove_at(i)
			if rest == told:
				return ["missing"]
		return ["missing", "and more"]
	var out: Array = []
	for i: int in truth.size():
		for k: String in truth[i]:
			if told[i][k] != truth[i][k] and not out.has(k):
				out.append(k)
	return out


func _book() -> Dictionary:
	var book: Dictionary = SalinCore.empty()
	for m: Dictionary in _all:
		SalinCore.add(book, m)
	return book


func _none(bad: Array, what: String) -> void:
	check(bad.is_empty(), what, "%d times: %s" % [bad.size(), "\n       ".join(bad.slice(0, 4).map(func(b: Variant) -> String: return str(b)))])


func _mistakes() -> void:
	var part: Dictionary = {"side": "side", "order": "when", "role": "who", "missing": "missing"}
	var none: Array = []
	var more: Array = []
	var plain: Array = []
	var twice: Array = []
	var touched: Array = []
	var kinds: Dictionary = {}
	for m: Dictionary in _all:
		var was: PackedByteArray = var_to_bytes(m)
		var truth: Array = m["beats"]
		var seen: Array = []
		var all: Array[Dictionary] = SalinCore.mistakes(m)
		if all.size() < 2:
			none.append(m["id"])
		for c: Dictionary in all:
			kinds[c["kind"]] = true
			var told: Array = SalinCore.changed(m, c)
			var parts: Array = _parts(truth, told)
			if parts != [part[c["kind"]]] or c["kind"] == "side" and range(truth.size()).filter(func(i: int) -> bool: return told[i] != truth[i]).size() != 1:
				more.append([m["id"], c, parts])
			if _meaning(told) == _meaning(truth):
				plain.append([c, _meaning(truth)])
			if seen.has(c):
				twice.append([m["id"], c])
			seen.append(c)
		if var_to_bytes(m) != was:
			touched.append(m["id"])
	_none(none, "everything can be told wrongly in two ways at least")
	_none(more, "a mistake changes one kind of part and no other")
	_none(plain, "no mistake comes to the same as the truth")
	_none(twice, "no mistake is listed twice")
	_none(touched, "looking for mistakes leaves the moment alone")
	same(kinds.size(), 4, "all four kinds came up")


func _misheard() -> void:
	var book: Dictionary = _book()
	var by_id: Dictionary = {}               # id -> what was meant by it
	var shared: Array = []
	var wrong: Array = []
	var form: Array = []
	for m: Dictionary in _all:
		var all: Array[Dictionary] = SalinCore.mistakes(m)
		var level: Array = [SalinCore.true_version(m["id"])]
		for deep: int in 2:                  # everything the first can hear, and everything those tell
			var next: Array = []
			for parent: String in level:
				for roll: int in range(-1, all.size()):
					var n: int = posmod(roll, all.size())
					if all[n] == book["versions"][parent]["change"]:
						n = (n + 1) % all.size()
					var id: String = SalinCore.misheard(book, parent, roll)
					var meant: Array = [m["id"], all[n]]
					if by_id.has(id) and by_id[id] != meant:
						shared.append([id, by_id[id], meant])
					by_id[id] = meant
					if [book["versions"][id]["moment"], book["versions"][id]["change"]] != meant or SalinCore.right(book, id):
						wrong.append([id, book["versions"][id], meant])
					if not _well_formed(id):
						form.append(id)
					next.append(id)
			level = next
	check(by_id.size() > 1000, "more than a thousand versions", str(by_id.size()))
	_none(shared, "two different mistakes never share an id")
	_none(wrong, "a version holds the mistake that was made")
	_none(form, "ids are short and plain")


func _well_formed(id: String) -> bool:
	return id.length() < 48 and range(id.length()).all(func(i: int) -> bool: return LETTERS.contains(id[i]))


func _chains() -> void:
	var book: Dictionary = _book()
	var rng: DeterministicStream = DeterministicStream.derive(20261231, "SALIN", 8)
	var made: Dictionary = {}                # id -> its bytes when it was made
	for id: String in book["versions"]:
		made[id] = var_to_bytes(book["versions"][id])
	var moments: PackedByteArray = var_to_bytes(book["moments"])
	var many: Array = []
	var form: Array = []
	var stuck: Array = []
	for m: Dictionary in _all:
		var at: String = SalinCore.true_version(m["id"])
		for i: int in CHAIN:
			var from: String = at
			at = SalinCore.misheard(book, from, rng.range_i(-1000000, 1000000))
			if not made.has(at):
				made[at] = var_to_bytes(book["versions"][at])
			var told: Array = SalinCore.beats(book, at)
			if _parts(m["beats"], told).size() != 1:
				many.append([at, _parts(m["beats"], told)])
			if not _well_formed(at):
				form.append(at)
			if book["versions"][at]["change"] == book["versions"][from]["change"]:
				stuck.append([from, at])
			SalinCore.give(book, "p%d" % (i % 9), at, "heard", "p%d" % ((i + 1) % 9), 0.5, i)
			for b: Dictionary in told:       # what was handed out is the reader's own
				b["who"] = "nobody"
				b["when"] = 99
	for i: int in 9:
		SalinCore.forget(book, "p%d" % i, "P", 50)
	for m: Dictionary in _all:
		SalinCore.add(book, m)
	_none(many, "after thirty tellers there is still one mistake")
	_none(form, "and the id is still short and plain")
	_none(stuck, "nobody makes the mistake again that they were told")
	_none(made.keys().filter(func(id: String) -> bool: return not book["versions"].has(id) or var_to_bytes(book["versions"][id]) != made[id]), "no version was edited after it was made")
	same(var_to_bytes(book["moments"]) == moments, true, "and no moment")
	var lines: Array = []
	for id: String in book["versions"]:
		var up: String = id
		var steps: int = 0
		while up != "" and steps <= book["versions"].size():
			steps += 1
			if book["versions"][up]["parent"] == "" and up != SalinCore.true_version(book["versions"][id]["moment"]):
				lines.append(id)
			up = book["versions"][up]["parent"]
		if up != "":
			lines.append(id + " goes round")
	_none(lines, "every version goes back to what happened")


func _forgetting() -> void:
	var book: Dictionary = _book()
	var rng: DeterministicStream = DeterministicStream.derive(20261231, "SALIN", 9)
	var people: Array = range(12).map(func(i: int) -> String: return "p%d" % i)
	var knows: Dictionary = {}               # moment -> who has it, kept beside the book
	for m: Dictionary in _all:
		knows[m["id"]] = rng.shuffled(people).slice(0, rng.range_i(0, 4))
		for p: String in knows[m["id"]]:
			SalinCore.give(book, p, SalinCore.true_version(m["id"]), "did", "", 1.0, 1)
	var known: Array = knows.keys().filter(func(m: String) -> bool: return not knows[m].is_empty())
	same(SalinCore.forget(book, "stranger", "S", 2).size(), 0, "a stranger leaves nothing")
	var bad: Array = []
	for p: String in rng.shuffled(people):
		var want: Array = known.filter(func(m: String) -> bool: return knows[m] == [p])
		for m: String in knows:
			knows[m].erase(p)
		var left: Array[Dictionary] = SalinCore.forget(book, p, "Name " + p, 3)
		var got: Array = left.map(func(k: Dictionary) -> String: return k["moment"])
		want.sort()
		got.sort()
		if got != want or left.any(func(k: Dictionary) -> bool: return k["last"] != p or k["name"] != "Name " + p or k["word"] != book["moments"][k["moment"]]["word"] or int(k["day"]) != 3):
			bad.append([p, got, want])
		if not SalinCore.forget(book, p, "Name " + p, 4).is_empty():
			bad.append(p + " forgotten twice")
	_none(bad, "only the last who knew it leaves a mark")
	var marks: Array = (book["marks"] as Array).map(func(k: Dictionary) -> String: return k["moment"])
	marks.sort()
	known.sort()
	check(marks == known and known.size() < _all.size(), "one mark for each word that was known, none for the others", "%d marks, %d known" % [marks.size(), known.size()])
	check(book["carriers"].is_empty() and book["moments"].size() == _all.size(), "nobody is left, and the words are still there")


func _files() -> void:
	var book: Dictionary = _book()
	for m: Dictionary in _all:
		var v: String = SalinCore.true_version(m["id"])
		SalinCore.give(book, "one", v, "did", "", 1.0, 1)
		SalinCore.give(book, "two", SalinCore.misheard(book, v, 1), "heard", "one", 0.5, 2)
	SalinCore.give(book, "gone", "well:0", "saw", "", 0.8, 1)
	SalinCore.add(book, _named("lost"))
	SalinCore.give(book, "gone", "lost:0", "did", "", 1.0, 1)
	SalinCore.forget(book, "gone", "Gone", 3)
	same(book["marks"].size(), 1, "one word is lost already")
	var text: String = JSON.stringify(book)
	var back: Dictionary = {"bytes": bytes_to_var(var_to_bytes(book)), "text": JSON.parse_string(text)}
	same(var_to_bytes(back["bytes"]) == var_to_bytes(book), true, "bytes: the same book")
	same(JSON.stringify(back["text"].duplicate(true)).length() > 0 and back["text"]["marks"].size() == 1, true, "text: it can be read")
	for how: String in back:
		var b: Dictionary = back[how]
		var mine: Dictionary = book.duplicate(true)
		var told: Array = []
		var retold: Array = []
		for id: String in book["versions"]:
			if not b["versions"].has(id) or SalinCore.right(b, id) != SalinCore.right(book, id) or _meaning(SalinCore.beats(b, id)) != _meaning(SalinCore.beats(book, id)):
				told.append(id)
		_none(told, how + ": every version says what it said")
		for m: Dictionary in _all:
			for roll: int in 12:
				var from: String = SalinCore.of(book, "two", m["id"])["version"]
				var want: String = SalinCore.misheard(mine, from, roll)
				var got: String = SalinCore.misheard(b, from, roll)
				if got != want or _meaning(SalinCore.beats(b, got)) != _meaning(SalinCore.beats(mine, want)):
					retold.append("%s, roll %d: %s, wanted %s" % [from, roll, got, want])
		_none(retold, how + ": it is told on as it would have been")
		same(SalinCore.forget(b, "two", "Two", 5).size(), 0, how + ": one who knew it is not the last")
		same(SalinCore.forget(b, "one", "One", 6).size(), _all.size(), how + ": the last one is")
		same(b["marks"].size(), _all.size() + 1, how + ": and the old mark is still there")


func _named(id: String) -> Dictionary:
	var m: Dictionary = (Salin.table()["ready"] as Dictionary).duplicate(true)
	m["id"] = id
	return m


func _switch() -> void:
	var s: GameSession = account(31, 6)
	same(s.salin, {}, "nothing before the first switch")
	same(Salin.switch(s, "all", false)["ok"], true, "off when it was never on")
	same(s.salin, {}, "leaves nothing")
	same(Salin.switch(s, "nonsense", true)["ok"], false, "there is no such stage")
	same(s.salin, {}, "and that leaves nothing either")
	Salin.switch(s, "all", true)
	check(Salin.on(s, "word") and not Salin.on(s, "theft"), "everything but theft")
	check(Salin.book(s)["moments"].has("well") and SalinCore.holders(Salin.book(s), "well").size() >= 3, "the word is there, and who knows it")
	SalinCore.misheard(Salin.book(s), "well:0", 3)
	var was: PackedByteArray = var_to_bytes(Salin.book(s))
	var bad: Array = []
	for what: String in ["all", "word", "theft", "all"]:
		for to: bool in [false, true, true, false, true]:
			Salin.switch(s, what, to)
			if var_to_bytes(Salin.book(s)) != was:
				bad.append([what, to])
	_none(bad, "off and on again keeps the book")
	for who: String in SalinCore.holders(Salin.book(s), "well"):
		SalinCore.forget(Salin.book(s), who, "X", 1)
	Salin.switch(s, "all", false)
	Salin.switch(s, "all", true)
	check(SalinCore.lost(Salin.book(s), "well") and Salin.book(s)["marks"].size() == 1, "a word that is lost does not come back with the switch")


func _old_account() -> void:
	var s: GameSession = account(32, 6)
	var d: Dictionary = s.to_dict()
	d.erase("salin")
	var old: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(d)))
	check(old != null, "an account from before loads")
	if old == null:
		return
	same(old.salin, {}, "with nothing of it")
	same(bytes(old) == bytes(s), true, "and is the same account")
	same(Salin.switch(old, "all", true)["ok"], true, "it can be turned on there")
	check(Salin.book(old)["moments"].has("well"), "and the word comes")
	var again: GameSession = GameSession.from_dict(bytes_to_var(bytes(old)))
	same(again.salin == old.salin, true, "and is saved with it")
