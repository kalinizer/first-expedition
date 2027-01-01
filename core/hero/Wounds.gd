class_name Wounds extends RefCounted
## What a wound costs, how long it takes, and what it leaves behind. HeroData holds the facts, GameSession
## knows where people sleep and who looks after them, and the rules are here.
##
##   Grades: 1 light, 2 serious, 3 grave. A wound from an older save has no grade and counts as serious.
##   A mark for good comes from a grave wound nobody treated, from the third wound of one kind, or from
##   going into the Tower with a grave wound and having it torn open.

const LIGHT: int = 1
const SERIOUS: int = 2
const GRAVE: int = 3


static func rules() -> Dictionary:
	return Tables.table("wounds")


static func row(id: String) -> Dictionary:
	return Tables.table("injuries")[id]


static func grade_row(grade: int) -> Dictionary:
	return rules()["grades"][clampi(grade, LIGHT, GRAVE) - 1]


static func full_hours(id: String, grade: int) -> float:
	return float(row(id)["hours"]) * float(grade_row(grade)["hours"])


## The part of an effect that this wound costs this person now.
static func scale(h: HeroData, id: String) -> float:
	return float(grade_row(h.wound_grade(id))["scale"]) * (0.5 if h.braced.has(id) else 1.0)


## "15% less power, 4% less health". Only what is felt: nobody needs to read about half a percent.
static func words(effects: Dictionary, k: float = 1.0) -> String:
	var out: Array[String] = []
	for key: String in ["power", "max_hp", "speed", "composure", "dodge"]:
		var v: float = -float(effects.get(key, 0.0)) * k
		if v <= 0.0:
			continue
		match key:
			"power":
				out.append("%d%% less power" % roundi(v * 100.0))
			"max_hp":
				out.append("%d%% less health" % roundi(v * 100.0))
			"speed":
				out.append("%d%% slower" % roundi(v * 100.0))
			"composure":
				out.append("%d less composure" % roundi(v))
			"dodge":
				if v >= 0.03:
					out.append("dodges less")
	return ", ".join(out)


## The kinds of harm the monsters of this fight do, one entry for each monster met.
static func causes(units: Array[CombatUnit]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for u: CombatUnit in units:
		if u.team != 1:
			continue
		out.append({"kind": harm_of(u.kind), "by": u.label})
	return out


## The kind of harm one monster does: "cut", "blow", "arrow", "bite" or "fire".
static func harm_of(monster: String) -> String:
	var kind: String = str((rules()["from_monster"] as Dictionary).get(monster, ""))
	if kind == "":
		for l: String in MonsterFactory.row(monster).get("layers", []):
			if l.begins_with("main_"):
				kind = str((rules()["from_weapon"] as Dictionary).get(l, "cut"))
	return kind if kind != "" else "cut"


## Rolls a new wound: {id, grade, by}, or {} when nothing fits. lowest is how little health was left, 0 to 1.
## worst_by: the kind of monster that brought them that low. part: where they took the most, see Anatomy. Both may be unknown.
static func roll(h: HeroData, lowest: float, met: Array[Dictionary], rng: DeterministicStream, worst_by: String = "", part: String = "") -> Dictionary:
	var from: Dictionary = rng.pick(met) if not met.is_empty() else {"kind": "cut", "by": ""}
	if worst_by != "":
		from = {"kind": harm_of(worst_by), "by": from["by"]}
	var limb: String = part.get_slice("_", 0)
	var fits: Array = []
	var others: Array = []
	for id: String in Tables.table("injuries"):
		var only: String = row(id).get("only_weapon", "")
		if h.persistent_injuries.has(id) or (only != "" and only != h.weapon["kind"]):
			continue
		var does: bool = row(id)["kind"] == from["kind"] or (row(id).get("also", []) as Array).has(from["kind"])
		(fits if does else others).append(id)
	var there: Array = fits.filter(func(id: String) -> bool: return row(id)["part"] == limb and str(row(id).get("side", "")) in ["", part.get_slice("_", 1)])
	if part == "arm_l":                  # the arm without the weapon has a wound of its own
		there = there.filter(func(id: String) -> bool: return row(id).get("side", "") == "l")
	if not there.is_empty():
		fits = there
	elif fits.is_empty():
		fits = others
	if fits.is_empty():
		return {}
	var id: String = rng.pick(fits)
	var near: float = clampf(remap(lowest, 0.34, 0.05, 0.0, 1.0), 0.0, 1.0)
	var x: float = rng.randf01()
	var grade: int = GRAVE if x < lerpf(0.03, 0.26, near) else LIGHT if x > lerpf(0.42, 0.80, near) else SERIOUS
	return {"id": id, "grade": grade, "by": from["by"]}


## Where a wound is, by the names of Anatomy.
static func part_of(id: String) -> String:
	var part: String = str(row(id)["part"])
	return part + "_" + str(row(id).get("side", "r")) if part in ["arm", "leg"] else part


## Which parts of somebody hurt from wounds they carry, and how much, 0 to 1: {"arm_r": 0.7}. Names as in Anatomy. A wound does not say
## left or right unless it has a "side"; then it is the arm with the weapon, and a leg is the same one everywhere.
static func parts_of(h: HeroData) -> Dictionary:
	var out: Dictionary = {}
	for id: String in h.persistent_injuries:
		var part: String = part_of(id)
		out[part] = maxf(float(out.get(part, 0.0)), [0.35, 0.7, 1.0][clampi(h.wound_grade(id), LIGHT, GRAVE) - 1])
	return out


## How likely an expedition is to make this wound worse. The warning on screen and the roll afterwards both read it.
static func strain_risk(h: HeroData, id: String) -> float:
	return maxf(0.0, float(grade_row(h.wound_grade(id))["worse"]) + (float(rules()["brace_worse"]) if h.braced.has(id) else 0.0))


## The chance that at least one of their wounds gets worse on the way.
static func risk(h: HeroData) -> float:
	var fine: float = 1.0
	for id: String in h.persistent_injuries:
		fine *= 1.0 - strain_risk(h, id)
	return 1.0 - fine


## One step worse and back to the first day. A grave one leaves its mark at once. Returns the mark, or "".
static func worsen(h: HeroData, id: String) -> String:
	var was: int = h.wound_grade(id)
	h.injury_grade[id] = mini(was + 1, GRAVE)
	h.injury_hours[id] = full_hours(id, h.wound_grade(id))
	h.injury_care.erase(id)
	return leave_mark(h, id) if was == GRAVE else ""


static func leave_mark(h: HeroData, id: String) -> String:
	var m: String = str(row(id).get("mark", ""))
	if m == "" or h.lasting_marks.has(m):
		return ""
	h.lasting_marks.append(m)
	return m


static func mark_row(id: String) -> Dictionary:
	return rules()["marks"][id]


## "2 days", "1 day", "9 hours". Whole days are rounded up, so nobody is promised back too early.
static func span(hours: float) -> String:
	if hours <= 0.0:
		return "no time"
	if hours <= 23.0:
		var n: int = maxi(1, ceili(hours))
		return "1 hour" if n == 1 else "%d hours" % n
	var d: int = ceili(hours / 24.0)
	return "1 day" if d == 1 else "%d days" % d
