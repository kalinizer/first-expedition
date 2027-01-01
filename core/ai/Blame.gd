class_name Blame extends RefCounted
## What the living hold of a death. Their accounts of the last words differ, and when one went down carrying out what the
## Master had told them, the closest of those left says so and shows the order, out of the fight's own record. Never made up:
## no order in the record, no blame. Words and numbers: data/loss.json.

## Orders that put somebody somewhere. The way home is not one anybody is blamed for.
const SENT: Array[String] = ["arrow", "flare", "shift", "hold"]


static func table() -> Dictionary:
	return Tables.table("loss")


## Only the first who saw it keeps what was said. Of the others who think they heard, each heard something else.
static func last_words(s: GameSession, dead: String) -> void:
	var story: Dictionary = Witness.of(s, dead)
	if story.is_empty() or str(story["words"]) == "":
		return
	var pool: Array = table()["heard"]
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "LOSS", DeterministicStream.hash_text("heard " + dead))
	var start: int = rng.range_i(0, pool.size() - 1)
	var kept: bool = false
	var n: int = 0
	for id: String in story["versions"]:
		var v: Dictionary = story["versions"][id]
		if not v["saw"]:
			continue
		if not kept:
			v["words"] = story["words"]
			kept = true
		else:
			v["words"] = str(pool[(start + n) % pool.size()])
			n += 1


## The last order that reached them, if they fell soon enough after it. {what, at, gap} or {}.
static func order_behind(record: Dictionary, uid: int, died: float) -> Dictionary:
	var out: Dictionary = {}
	for o: Dictionary in record.get("orders", []):
		var at: float = float(o["at"])
		if o["what"] in SENT and at <= died and died - at <= float(table()["blame"]["within"]) and not (o["refused"] as Array).has(uid) \
				and (o["what"] in Aftermath.TO_ALL or (o["uids"] as Array).has(uid)):
			out = {"what": o["what"], "at": at, "gap": died - at}
	return out


static func after(s: GameSession, r: Dictionary) -> void:
	var t: Dictionary = table()["blame"]
	for d: Dictionary in r["dead"]:
		last_words(s, d["id"])
		var f: Dictionary = s.memorial.of(d["id"])
		var units: Array = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and u.hero.hero_id == d["id"])
		var deaths: Array = r["timeline"].filter(func(e: Dictionary) -> bool: return e["kind"] == "death" and e.get("hero", "") == d["id"])
		if f.is_empty() or units.is_empty() or deaths.is_empty():
			continue
		var order: Dictionary = order_behind(s.raid.record, (units[0] as CombatUnit).uid, float(deaths[0]["at"]))
		var who: HeroData = Keepsake.closest(s, f)
		if order.is_empty() or who == null:
			continue
		var name_of: String = str(f["name"]).get_slice(" ", 0)
		var at: int = int(order["at"])
		f["blame"] = {"by": who.hero_id, "name": who.given_name(), "what": order["what"], "at": order["at"], "gap": order["gap"],
			"order": str(t["order"]).format({"clock": "%d:%02d" % [at / 60, at % 60], "order": t["orders"][order["what"]], "dead": name_of, "gap": maxi(1, roundi(float(order["gap"])))})}
		who.add_loyalty(float(t["loyalty"]))
		s.say(str(t["line"]).format({"who": who.given_name(), "dead": name_of}), "grief")


## The two lines on the page of the dead.
static func page(f: Dictionary) -> Array[String]:
	var b: Dictionary = f.get("blame", {})
	if b.is_empty():
		return []
	return [str(table()["blame"]["says"][posmod(DeterministicStream.hash_text(str(f["id"])), (table()["blame"]["says"] as Array).size())]).format({"who": b["name"]}), b["order"]] as Array[String]


## For the page of whoever holds it against the Master.
static func held_by(s: GameSession, h: HeroData) -> String:
	for f: Dictionary in s.memorial.fallen:
		if str((f.get("blame", {}) as Dictionary).get("by", "")) == h.hero_id:
			return str(table()["blame"]["held"]).format({"dead": str(f["name"]).get_slice(" ", 0), "order": f["blame"]["order"]})
	return ""
