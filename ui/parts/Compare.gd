class_name Compare extends Sheet
## Two people side by side, with what differs; what is the same is said once at the foot. It shows only what their own pages show.

var _a: HeroData
var _b: HeroData


static func of(a: HeroData, b: HeroData) -> Compare:
	var c: Compare = Compare.new()
	c._a = a
	c._b = b
	return c


## [[what, of the first, of the second]], in the order of their pages.
static func rows(s: GameSession, a: HeroData, b: HeroData) -> Array:
	var x: Dictionary = _all(s, a)
	var y: Dictionary = _all(s, b)
	for key: String in y:
		if not x.has(key):
			x[key] = "None"
	var out: Array = []
	for key: String in x:
		out.append([key, x[key], y.get(key, "None")])
	return out


static func _all(s: GameSession, h: HeroData) -> Dictionary:
	var out: Dictionary = {"Stars": str(h.star_rank), "Level": str(h.level), "Class": h.hero_class, "Trade": h.profession, "Works": BuildOverlay.post_name(h.station),
		"Mood": Psyche.mood(h), "Loyalty": str(roundi(h.loyalty)), "Stress": str(roundi(h.stress)), "Composure": str(roundi(h.composure)), "Sanity": str(roundi(h.sanity)),
		"Strength": str(roundi(h.strength)), "Dexterity": str(roundi(h.dexterity)), "Intellect": str(roundi(h.intelligence)), "Stamina": str(roundi(h.stamina)),
		"Weapon": _gear(h.weapon), "Armour": _gear(h.armour),
		"Hurt": _list(h.persistent_injuries.map(func(id: String) -> String: return str(Tables.table("injuries")[id]["name"]))),
		"Traits": _list(h.personality_traits) if h.trait_known else "Not known yet",
		"Likes": h.taste if h.taste_known else "Has not said",
		"Times up": str(h.expeditions)}
	for id: String in h.skill_proficiencies:
		out[SkillFusionGraph.skill_name(id)] = "Level %d" % SkillFusionGraph.level_for(h.skill_proficiencies[id])
	return out


static func _gear(g: Dictionary) -> String:
	return "None" if g.is_empty() else "%s, %d%%" % [g["name"], roundi(float(g["quality"]) * 100.0)]


static func _list(words: Array) -> String:
	return "None" if words.is_empty() else ", ".join(PackedStringArray(words))


func _ready() -> void:
	setup("How do %s and %s differ?" % [_a.given_name(), _b.given_name()], 0.72, 0.94)
	var all: Array = rows(GameState.session, _a, _b)
	var table: GridContainer = GridContainer.new()
	table.columns = 3
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.add_theme_constant_override("h_separation", 14)
	table.add_theme_constant_override("v_separation", 7)
	table.add_child(Control.new())
	for h: HeroData in [_a, _b]:
		var who: HBoxContainer = UiKit.row([HeroPlate.face(h, Vector2(40, 46)), UiKit.grow(UiKit.named(h.given_name(), 17, UiKit.TEXT, 15, "strong"))], 8)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		table.add_child(who)
	var same: Array[String] = []
	for r: Array in all:
		if r[1] == r[2]:
			same.append(str(r[0]).to_lower())
			continue
		table.add_child(UiKit.label(str(r[0]), 15, UiKit.FAINT))
		for i: int in [1, 2]:
			var cell: Label = UiKit.para(str(r[i]), 15, UiKit.TEXT)
			table.add_child(cell)
	var inside: VBoxContainer = UiKit.col([table], 10)
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not same.is_empty():
		inside.add_child(UiKit.para("The same: %s." % ", ".join(same), 15, UiKit.SOFT))
	var down: ScrollContainer = UiKit.scroll(inside)
	down.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(down)
