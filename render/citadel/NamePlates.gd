class_name NamePlates extends Node3D
## The names of those who sleep in a house, each on a board of their own, between two posts by its front corner: every
## world builds its walls, doors and windows in other places. Whoever died keeps theirs for as
## long as their bed is left made, with a line through it. See Beds.

const HOUSES: Dictionary = {"barracks": [100, Vector3(3.8, 0, 4.6)], "quarters": [300, Vector3(3.5, 0, 4.9)]}       # first bed, and where the posts stand
const MOST: int = 8
const WIDE: float = 1.12
const HIGH: float = 0.40

var _shown: String = ""


## [[name, whether they are gone], ...] of one house, in the order of its beds.
static func names(s: GameSession, first: int) -> Array:
	var rows: Dictionary = {}
	for bed: String in s.beds.get("by", {}):
		var h: HeroData = s.hero(str(s.beds["by"][bed]))
		if h != null and (int(bed) / 100) * 100 == first:
			rows[int(bed)] = [h.given_name(), false]
	for bed: String in s.beds.get("left", {}):
		if (int(bed) / 100) * 100 == first and not rows.has(int(bed)):
			var gone: Dictionary = s.memorial.of(str(s.beds["left"][bed]))
			if not gone.is_empty() and s.clock.day() - int(gone["day"]) < int(Tables.table("farewell")["empty_bed_days"]):
				rows[int(bed)] = [str(gone["name"]).get_slice(" ", 0), true]
	var order: Array = rows.keys()
	order.sort()
	return order.slice(0, MOST).map(func(n: int) -> Array: return rows[n])


func refresh(s: GameSession) -> void:
	var all: Dictionary = {}
	for house: String in HOUSES:
		all[house] = names(s, HOUSES[house][0]) if s.citadel.level(house) > 0 else []
	var now: String = str([all, s.citadel.laid])
	if now == _shown:
		return
	_shown = now
	for c: Node in get_children():
		c.queue_free()
	for house: String in HOUSES:
		if all[house].is_empty():
			continue
		var home: Vector3 = FacilityBuilder.at(house)
		var wall: Node3D = Node3D.new()
		var way: Vector2 = ThreeTerraceCitadel.turned(home, Vector2(0, 1))
		wall.position = ThreeTerraceCitadel.moved(home) if ThreeTerraceCitadel.planned() else home
		wall.rotation.y = atan2(way.x, way.y)
		add_child(wall)
		var k: CitadelKit = CitadelKit.new()
		var foot: Vector3 = HOUSES[house][1]
		var wide: int = 1 if all[house].size() < 3 else 2
		var tall: float = 0.75 + ceili(float(all[house].size()) / wide) * (HIGH + 0.07)
		for side: float in [-1.0, 1.0]:
			k.box(foot + Vector3(side * (wide * (WIDE + 0.08) / 2.0 + 0.04), 0, -0.02), Vector3(0.12, tall + 0.16, 0.12), "logs")
		for i: int in all[house].size():
			var at: Vector3 = foot + Vector3((i % wide - (wide - 1) / 2.0) * (WIDE + 0.08), tall - HIGH / 2.0 - (i / wide) * (HIGH + 0.07), 0)
			k.box(at - Vector3(0, HIGH / 2.0, 0), Vector3(WIDE, HIGH, 0.07), "planks_dark" if all[house][i][1] else "planks")
			var l: Label3D = Label3D.new()
			l.text = all[house][i][0]
			l.font = UiKit.font("strong")
			l.font_size = 56
			l.pixel_size = minf(0.0052, (WIDE - 0.12) / maxf(1.0, l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 56).x))
			l.outline_size = 0
			l.modulate = Color(0.10, 0.06, 0.05, 0.55 if all[house][i][1] else 0.95)
			l.position = at + Vector3(0, 0, 0.045)
			wall.add_child(l)
			if all[house][i][1]:
				k.box(at + Vector3(0, -0.015, 0.03), Vector3(WIDE * 0.86, 0.03, 0.03), "iron")
		wall.add_child(k.node(false))
