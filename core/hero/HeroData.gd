class_name HeroData extends RefCounted
## One person. The canonical fields come from the design document; the block below them is what the
## prototype needed on top. Fear and obedience are not here on purpose: they are worked out when asked
## (see Psyche.gd), so they can never disagree with the five attributes.

var hero_id: String
var hero_name: String
var home_dimension_id: int
var faction_polarity: String          # "Loyalist", "Rebel", "Exile"
var star_rank: int = 1                # 1 to 7
var growth_ceiling: int = 1           # 1 to 7, hidden from the player
var level: int = 1
var experience: int = 0
var is_anomaly: bool = false
var equipped_weapon_durability: float = 100.0

var strength: float = 8.0
var dexterity: float = 8.0
var intelligence: float = 8.0
var stamina: float = 8.0

var loyalty: float = 50.0             # 0 to 100
var stress: float = 0.0               # 0 to 100
var composure: float = 50.0           # 0 to 100
var sanity: float = 100.0             # 100 down to 0
var origin_memory: float = 0.0        # 0.0 to 1.0

var persistent_injuries: Array[String] = []
var personality_traits: Array[String] = []
var dormant_engraving: String = ""
var artisan_lineage_hook: String = ""
var artisan_aptitudes: Dictionary = {}     # String -> int
var skill_proficiencies: Dictionary = {}   # String -> int, points and not levels

# --- added for the prototype ---
var summon_index: int = 0
var profession: String = ""
var hero_class: String = "Novice"
var trauma: String = ""
var bio: String = ""
var secret: String = ""
var engraving_awake: bool = false
var trait_known: bool = false
var weapon: Dictionary = {}                # {name, kind, look, quality, maker, history}
var visual: Dictionary = {}                # sprite layer names and palette colours
var injury_hours: Dictionary = {}          # injury id -> hours left
var braced: Array[String] = []
var fused_skills: Array[String] = []
var forming: Dictionary = {}               # a technique somebody is showing them, see Schools
var feats: Dictionary = {}                 # feat name -> count, drives skill fusion
var hunger: float = 10.0
var fatigue: float = 10.0
var station: String = "barracks"
var activity: String = "Rest"
var kills: int = 0
var expeditions: int = 0

# --- stage 1 ---
var favorability: float = 0.0              # 0 to 100, built by gifts and never lost
var taste: String = ""                     # "Scholarly", "Martial", "Glutton" or "Pragmatic"
var taste_known: bool = false
var last_gift_day: int = 0
var armour: Dictionary = {}                # what the Smithy made for them to wear. Empty: only what they arrived in
var overtime: bool = false                 # long shifts: more done, and it comes out of them
var guarded: bool = false                  # the Synthesis Pad may not use them up
var fed: float = 0.3                       # how good the last meal was, see CitadelState.fare
var terrace: int = 1                       # 1 Lower Courtyard, 2 Middle Terrace, 3 High Keep

# --- wounds and days, see Wounds.gd ---
var injury_grade: Dictionary = {}          # injury id -> 1 light, 2 serious, 3 grave
var injury_care: Dictionary = {}           # injury id -> true once a cot, a tonic, a potion or a brace has seen to it
var injury_from: Dictionary = {}           # injury id -> who did it
var wound_count: Dictionary = {}           # injury id -> how many times in their life
var lasting_marks: Array[String] = []      # what never healed quite right
var arrived_day: int = 0                   # 0 in saves from before anybody counted
var taken_goal: Dictionary = {}            # {id, from, from_id}: something a dead friend left unfinished, see Nature

## What has happened to them that they still carry, see data/memories.json: {kind, day, and who, who_id,
## floor, foe, foe_name, star, what, faced as the kind needs}. Only real events put anything here.
var memories: Array[Dictionary] = []
var roads: Dictionary = {}                # weapon kind -> which of its two roads they are on, see Roads
var changes: Array[Dictionary] = []      # {day, from, to, line}: traits a life has turned into others, see Traits
var last_lost: String = ""              # the last friend they buried
# --- learning from a person, see Masters.gd ---
var lessons: Dictionary = {}
var reads: Dictionary = {}               # what they expect of the Master, see Reading
var habits: Dictionary = {}              # how a life has changed the way they fight, see Habits
var kept: Dictionary = {}
var handed: Dictionary = {}
var teaching: Dictionary = {}
var unshown: Array[String] = []
# --- what they are doing at home and why, see LobbyLife.gd ---
var doing: Dictionary = {}                 # {do, why, who, until, station, order, wounds, long}
var lately: Array[Dictionary] = []         # {do, why, who, from, to}, oldest first; the last one is now
var asked_day: int = 0                     # the last day they were asked to work, and had the chance to say no
var no_until: int = 0                      # the hour a refusal ends, and what they said
var no_why: String = ""
# --- at home, see Beds.gd and Mannerisms.gd ---
var cot: int = -1                          # which bed is theirs, -1 before they have one
var asks: Dictionary = {}                  # {dead, hour}: they asked who had their bed before them
var first_words: String = ""               # what they said once, on arriving, see Quirks
var nick: String = ""                      # what the squad calls them, see Called
var nick_why: String = ""
var nick_next: String = ""                 # talked about, and theirs from the next morning
var first_order: Dictionary = {}           # {text, day}: the first thing the Master told them, see Ties
var carried_by: String = ""                # who once got them out, and whom they keep beside, see Ties
var boots: String = ""                     # "mud", "blood" or "snow" on them until the next morning at home
var changed: Dictionary = {}               # {kind, day}: how nearly dying shows, see Changed
var wears: Dictionary = {}                 # {id, name, thing, visual}: something of a dead friend, see Keepsake
var selves: Dictionary = {}                  # small things that happened to them, see Selves
var taken_up: Dictionary = {}              # {id, from}: a habit of a friend who died

const FIELDS: Array[String] = [
	"hero_id", "hero_name", "home_dimension_id", "faction_polarity", "star_rank", "growth_ceiling", "level",
	"experience", "is_anomaly", "equipped_weapon_durability", "strength", "dexterity", "intelligence", "stamina",
	"loyalty", "stress", "composure", "sanity", "origin_memory", "persistent_injuries", "personality_traits",
	"dormant_engraving", "artisan_lineage_hook", "artisan_aptitudes", "skill_proficiencies", "summon_index",
	"profession", "hero_class", "trauma", "bio", "secret", "engraving_awake", "trait_known", "weapon", "visual",
	"injury_hours", "braced", "fused_skills", "feats", "hunger", "fatigue", "station", "activity", "kills",
	"expeditions", "favorability", "taste", "taste_known", "last_gift_day", "terrace", "overtime", "guarded", "fed", "armour",
	"injury_grade", "injury_care", "injury_from", "wound_count", "lasting_marks", "arrived_day", "memories", "taken_goal", "changes", "last_lost", "roads",
	"lessons", "kept", "handed", "teaching", "unshown", "doing", "lately", "asked_day", "no_until", "no_why", "habits", "forming", "reads", "cot", "asks", "taken_up", "wears", "changed", "first_words", "nick", "nick_why", "nick_next", "first_order", "carried_by", "selves", "boots",
]


func to_dict() -> Dictionary:
	var out: Dictionary = {}
	for f: String in FIELDS:
		var v: Variant = get(f)
		out[f] = v.duplicate(true) if v is Dictionary or v is Array else v
	return out


static func from_dict(d: Dictionary) -> HeroData:
	var h: HeroData = HeroData.new()
	for f: String in FIELDS:
		if not d.has(f):
			continue                     # a save from an older build: keep the default
		var v: Variant = d[f]
		if v is Array:
			(h.get(f) as Array).assign(v)
		else:
			h.set(f, v.duplicate(true) if v is Dictionary else v)
	h.habits = Habits.sound(h.habits)
	h.forming = Schools.forming(h.forming)
	h.fused_skills.assign(h.fused_skills.filter(func(f: String) -> bool: return not Forms.is_one(f) or Forms.sound(f)))
	while h.fused_skills.filter(Forms.is_one).size() > Forms.MOST:      # more than anybody could have come to
		h.fused_skills.erase(h.fused_skills.filter(Forms.is_one)[-1])
	if h.taste == "":
		h.taste = taste_from_id(h.hero_id)
	return h


## For people who arrived before anybody asked what they liked.
static func taste_from_id(id: String) -> String:
	var tags: Array = Tables.table("gifts")["tags"]
	return tags[posmod(DeterministicStream.hash_text(id), tags.size())]


func given_name() -> String:
	return nick if nick != "" else hero_name.get_slice(" ", 0)


func has_trait(t: String) -> bool:
	return personality_traits.has(t)


func level_cap() -> int:
	return promotion_level() + int(effect("level_cap"))


## The level the Promotion Chamber asks for. Exceed goes past it, the Chamber does not.
func promotion_level() -> int:
	return int(Tables.table("heroes")["level_caps"][star_rank - 1])


func weapon_row() -> Dictionary:
	return Tables.table("heroes")["weapons"][weapon["kind"]]


## What the other hand holds: the second of a pair, a shield, or "" for nothing. shield is the one they would carry.
func off_hand(shield: String) -> String:
	var row: Dictionary = weapon_row()
	return "off_" + str(row["pair"]) if row.has("pair") else shield if bool(row.get("shield", false)) else ""


## What their armour takes off each blow, and off their pace.
func armour_worth() -> float:
	return float(Tables.table("heroes")["armours"][armour["kind"]]["armor"]) * float(armour["quality"]) if not armour.is_empty() else 0.0


func armour_drag() -> float:
	return float(Tables.table("heroes")["armours"][armour["kind"]]["drag"]) if not armour.is_empty() else 0.0


## Whether what they carry belonged to somebody the Tower kept.
func inherited() -> bool:
	return str(weapon.get("owner_id", hero_id)) != hero_id


func weapon_broken() -> bool:
	return equipped_weapon_durability <= 0.0


func main_skill() -> String:
	return weapon_row()["skill"]


func skill_level(skill: String) -> int:
	return SkillFusionGraph.level_for(int(skill_proficiencies.get(skill, 0)))


## {} for a class with no rule of its own, otherwise {class, text, dormant, why}. The rule sleeps without the
## weapon the class was made with.
func class_bonus() -> Dictionary:
	for row: Dictionary in Tables.table("heroes")["advanced_classes"]:
		if row["class"] != hero_class:
			continue
		var armed: bool = weapon["kind"] == row["weapon"] and not weapon_broken()
		return {"class": hero_class, "text": row["bonus"], "dormant": not armed, "why": "" if armed else
			"Needs %s in hand. %s" % [row["needs"], "Theirs is broken" if weapon_broken() else "They carry %s" % Tables.a_or_an(weapon["kind"])]}
	return {}


func xp_to_next() -> int:
	var x: Dictionary = Tables.table("heroes")["xp"]
	return int(x["base"]) + int(x["per_level"]) * level


func at_level_cap() -> bool:
	return level >= level_cap()


## Returns how many levels were gained.
func gain_xp(amount: int) -> int:
	if at_level_cap():
		return 0
	var gained: int = 0
	experience += roundi(amount * (1.25 if has_trait("Quick Study") else 1.0) * Traits.times(self, "learns"))
	while not at_level_cap() and experience >= xp_to_next():
		experience -= xp_to_next()
		level += 1
		gained += 1
		var g: float = float(Tables.table("heroes")["stat_growth_per_level"])
		var main_stat: String = weapon_row()["stat"]
		for s: String in ["strength", "dexterity", "intelligence", "stamina"]:
			set(s, float(get(s)) + g * (1.6 if s == main_stat else 1.2 if s == "stamina" else 0.6))
	if at_level_cap():
		experience = 0
	return gained


## Keeps the most telling ones: a second memory of the same thing replaces the first, and past the cap the
## lightest and oldest goes.
func remember(m: Dictionary) -> void:
	var rules: Dictionary = Tables.table("memories")
	for old: Dictionary in memories:
		if old["kind"] == m["kind"] and old.get("who_id", "") == m.get("who_id", "") and old.get("foe", "") == m.get("foe", ""):
			memories.erase(old)
			break
	memories.append(m)
	while memories.size() > int(rules["cap"]):
		var drop: int = -1
		for i: int in memories.size():
			if not is_core(memories[i]) and (drop < 0 or memory_weight(memories[i]) < memory_weight(memories[drop])):
				drop = i
		if drop < 0 and memories.size() <= int(rules["core_cap"]):
			break                            # nothing left but what made them who they are
		memories.remove_at(maxi(drop, 0))


static func is_core(m: Dictionary) -> bool:
	return bool(Tables.table("memories")["kinds"][m["kind"]].get("core", false))


static func memory_weight(m: Dictionary) -> float:
	var row: Dictionary = Tables.table("memories")["kinds"][m["kind"]]
	return float(row["boss_weight"]) if bool(m.get("boss", false)) else float(row["weight"])


func add_stress(amount: float) -> void:
	var k: float = 1.0
	if amount > 0.0:
		k = 1.25 - composure / 200.0
		if has_trait("Stoic"):
			k *= 0.7
		k *= Traits.times(self, "stress")
	stress = clampf(stress + amount * k, 0.0, 100.0)


func add_loyalty(amount: float) -> void:
	loyalty = clampf(loyalty + amount * Traits.times(self, "thanks" if amount > 0.0 else "resents"), 0.0, 100.0)


func add_sanity(amount: float) -> void:
	sanity = clampf(sanity + amount, 0.0, 100.0)


func add_fatigue(amount: float) -> void:
	fatigue = clampf(fatigue + amount, 0.0, 100.0)


func add_composure(amount: float) -> void:
	composure = clampf(composure + amount, 0.0, 100.0)


## Sums one effect over traits, injuries, the awakened engraving, fused skills, lineage and the weapon in hand.
func effect(key: String) -> float:
	if not _summing:
		return _summed(key)
	if not _sums.has(key):
		_sums[key] = _summed(key)
	return _sums[key]


## A fight asks for the same few sums hundreds of times a second. While a step of it runs they are kept, and forgotten as soon as
## anything they are made of has changed. Never saved.
var _summing: bool = false
var _sums: Dictionary = {}
var _sums_of: Array = []


func begin_sums() -> void:
	var now: Array = [personality_traits, persistent_injuries, injury_grade, lasting_marks, dormant_engraving, engraving_awake, star_rank,
		fused_skills, artisan_lineage_hook, weapon_broken(), weapon, roads]
	if now != _sums_of:
		_sums.clear()
		_sums_of = now.duplicate(true)
	_summing = true


func end_sums() -> void:
	_summing = false


func forget_sums() -> void:
	_sums.clear()


func _summed(key: String) -> float:
	var total: float = Traits.effect(self, key)
	var rows: Dictionary = Tables.table("injuries")
	var worst: Dictionary = {}           # two wounds on one arm are not two arms: the worse one counts
	for i: String in persistent_injuries:
		var part: String = Wounds.part_of(i)
		worst[part] = minf(float(worst.get(part, 0.0)), float(rows[i]["effects"].get(key, 0.0)) * Wounds.scale(self, i))
	for part: String in worst:
		total += float(worst[part])
	for m: String in lasting_marks:
		total += float(Wounds.mark_row(m)["effects"].get(key, 0.0))
	total += EngravingData.adds(self, key)
	for f: String in fused_skills:
		total += float(SkillFusionGraph.fusion_row(f)["effects"].get(key, 0.0))
	for s: Dictionary in Tables.table("heroes")["secrets"]:
		if s["id"] == artisan_lineage_hook:
			total += float(s["effects"].get(key, 0.0))
	if not weapon_broken():
		total += float((weapon.get("effects", {}) as Dictionary).get(key, 0.0))
		total += float((weapon_row().get("effects", {}) as Dictionary).get(key, 0.0)) + Roads.effect(self, key) + HighStars.weapon_effect(self, key)
	return total


## 0 to 1. Above 60 fatigue the arms get heavy: at 100 they hit 18% softer and walk 15% slower.
func tired() -> float:
	return clampf((fatigue - 60.0) / 40.0, 0.0, 1.0)


func max_hp() -> float:
	return (48.0 + stamina * 6.5 + level * 4.0) * (1.0 + effect("max_hp"))


func add_injury(id: String, grade: int = Wounds.SERIOUS, from: String = "") -> void:
	if not persistent_injuries.has(id):
		persistent_injuries.append(id)
		wound_count[id] = int(wound_count.get(id, 0)) + 1
	injury_grade[id] = maxi(grade, int(injury_grade.get(id, 0)))
	injury_hours[id] = maxf(float(injury_hours.get(id, 0.0)), Wounds.full_hours(id, wound_grade(id)))
	if from != "":
		injury_from[id] = from


func wound_grade(id: String) -> int:
	return int(injury_grade.get(id, Wounds.SERIOUS))


## The worst wound they carry, 0 when there is none.
func worst_wound() -> int:
	var top: int = 0
	for id: String in persistent_injuries:
		top = maxi(top, wound_grade(id))
	return top


## Somebody has looked at it properly, so it will not heal crooked.
func see_to_wounds() -> void:
	for id: String in persistent_injuries:
		injury_care[id] = true


## Closed wounds are returned. A grave one that nobody treated, and the third of one kind, stay in lasting_marks.
func heal_injuries(hours: float) -> Array[String]:
	var healed: Array[String] = []
	for id: String in persistent_injuries.duplicate():
		injury_hours[id] = float(injury_hours[id]) - hours
		if float(injury_hours[id]) <= 0.0:
			var crooked: bool = wound_grade(id) == Wounds.GRAVE and not injury_care.has(id)
			if crooked or int(wound_count.get(id, 1)) >= int(Wounds.rules()["marks_after"]):
				Wounds.leave_mark(self, id)
			persistent_injuries.erase(id)
			for d: Dictionary in [injury_hours, injury_grade, injury_care, injury_from]:
				d.erase(id)
			braced.erase(id)
			healed.append(id)
	return healed


## Sprite layers for what shows on the body. The sheet may not have all of them; missing ones are skipped.
func wound_layers() -> Array[String]:
	var out: Array[String] = []
	if fatigue > 70.0 or not persistent_injuries.is_empty():
		out.append("grime_worn")
	for id: String in persistent_injuries:
		if wound_grade(id) >= Wounds.SERIOUS and not injury_care.has(id) and not out.has("grime_blood"):
			out.append("grime_blood")
		var wrap: String = "wound_" + str(Wounds.row(id)["part"])
		if not out.has(wrap):
			out.append(wrap)
	return out


## For the face on a portrait: "calm", "worried" or "hurt".
func mood() -> String:
	if worst_wound() >= Wounds.SERIOUS:
		return "hurt"
	return "worried" if stress >= 60.0 or worst_wound() > 0 or sanity < 45.0 else "calm"


## Everyone is grown. The day they were born on is by their own calendar, see Quirks.
func age() -> int:
	var n: int = 19 + posmod(DeterministicStream.hash_text(hero_id + "age"), 24) + star_rank * 2
	if trauma == "Mentor" or Dna.elder(visual):
		n += 11
	return n


func combat_ready() -> bool:
	return persistent_injuries.size() < 2 and worst_wound() < Wounds.GRAVE and stress < 95.0


func add_feat(feat: String, n: int = 1) -> void:
	feats[feat] = int(feats.get(feat, 0)) + n
