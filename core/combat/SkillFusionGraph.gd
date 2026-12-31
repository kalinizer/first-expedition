class_name SkillFusionGraph extends RefCounted
## Skills grow by use. There is no menu: two skills that are both good enough, plus the right deed,
## fuse by themselves, in the yard or in the middle of a fight.


static func level_for(points: int) -> int:
	var c: Dictionary = Tables.table("skills")["curve"]
	var base: int = int(c["base"])
	var level: int = 0
	while level < int(c["max_level"]) and points >= base * (level + 1) * (level + 2) / 2.0:
		level += 1
	return level


## 0 to 1 towards the next level, for the dossier rings.
static func progress(points: int) -> float:
	var base: float = float(Tables.table("skills")["curve"]["base"])
	var l: int = level_for(points)
	if l >= int(Tables.table("skills")["curve"]["max_level"]):
		return 1.0
	var from: float = base * l * (l + 1) / 2.0
	return (points - from) / (base * (l + 1))


static func skill_name(id: String) -> String:
	var rows: Dictionary = Tables.table("skills")["skills"]
	return rows[id]["name"] if rows.has(id) else fusion_row(id).get("name", id)


static func fusion_row(id: String) -> Dictionary:
	if Forms.is_one(id):
		return Forms.row(id)
	for f: Dictionary in Tables.table("skills")["fusions"]:
		if f["id"] == id:
			return f
	return {}


## Adds points. Returns the ids of skills that went up a level and of fusions that woke.
static func practise(h: HeroData, skill: String, points: int) -> Dictionary:
	var before: int = h.skill_level(skill)
	h.skill_proficiencies[skill] = int(h.skill_proficiencies.get(skill, 0)) + points
	var after: int = h.skill_level(skill)
	var out: Dictionary = {"leveled": "", "fused": ""}
	if after > before:
		out["leveled"] = skill
		EventBus.skill_leveled.emit(h, skill_name(skill), after)
		update_class(h)
	Roads.settle(h)
	out["fused"] = try_fuse(h)
	return out


static func try_fuse(h: HeroData) -> String:
	for f: Dictionary in Tables.table("skills")["fusions"]:
		var id: String = f["id"]
		if int(h.feats.get(f["feat"], 0)) == 0 and int(f["feat_count"]) > 0:
			continue                           # nearly all of them, and the rest of the questions are dear
		if h.fused_skills.has(id) or f.has("road") and not Roads.open_to(h, f["road"]):
			continue
		var need: float = float(f["feat_count"]) * (1.0 - h.effect("fusion_ease"))
		if h.unshown.has(id):                  # it died with somebody, and has to be found from nothing
			need *= float(Tables.table("masters")["found_again"])
		if int(h.feats.get(f["feat"], 0)) < need:
			continue
		var ready: bool = true
		for s: String in (f["needs"] as Dictionary):
			ready = ready and h.skill_level(s) >= int(f["needs"][s])
		for other: String in f.get("fused", []):
			ready = ready and h.fused_skills.has(other)
		if ready:
			h.fused_skills.append(id)
			if f.has("road"):
				Roads.claim(h, f["road"])
			EventBus.skill_fused.emit(h, str(f["name"]))
			return id
	return ""


static func update_class(h: HeroData) -> void:
	var t: Dictionary = Tables.table("heroes")
	if h.hero_class == "Novice" and h.skill_level(h.main_skill()) >= int(t["class_skill_level"]):
		h.hero_class = t["class_by_weapon"][h.weapon["kind"]]
	for row: Dictionary in t["advanced_classes"]:
		if h.hero_class != "Novice" and h.weapon["kind"] == row["weapon"] and h.skill_level(row["skill"]) >= int(row["level"]) and float(h.get(row["stat"])) >= float(row["min"]):
			h.hero_class = row["class"]
