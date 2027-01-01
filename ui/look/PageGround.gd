class_name PageGround extends RefCounted
## What a page of the client lies on: black ink, with the light of the place it is about washed over it. The wash is a few
## polygons with colour in their corners, drawn once when the page is laid out, so it costs a phone nothing afterwards.
## Panels lean the way everything here leans: the top to the right.

const LEAN: float = 0.14                   # how far a panel leans for every unit of its height, about 8 degrees
const NARROW: float = 0.22                 # and the most of its own width it may lean
const HOME: Color = Color("d08a44")        # lamps
## The light of each land, by the name the rules give it, and the short name its picture is kept under.
const LANDS: Dictionary = {"Goblin Frontier": ["goblin", Color("c98a3c")], "The Drowned Streets": ["drowned", Color("3f8f8c")], "The Nest": ["nest", Color("b5553a")],
	"The White Road": ["white", Color("9cc0dc")], "The Frozen Bastion": ["bastion", Color("5f7fc4")]}
const SIDE_DOOR: Color = Color("8474b8")
## Rooms that have a light of their own, by the sign in the head of their page. Everything else is lit by lamps.
const ROOMS: Dictionary = {"summon": Color("5f93b4"), "chain": Color("8474b8"), "archive": Color("9a8468"), "cross": Color("a8503c"), "duel": Color("b5553a"), "world": Color("4f8c84"), "eye": Color("7a74ae")}


## The land a floor lies in, as its picture is named. "" for the side doors.
static func land(floor_num: int) -> String:
	return "" if SideDoors.is_door(floor_num) else str((LANDS.get(str(Lands.of(floor_num)["name"]), ["", HOME]) as Array)[0])


static func light_of(floor_num: int) -> Color:
	return SIDE_DOOR if SideDoors.is_door(floor_num) else (LANDS.get(str(Lands.of(floor_num)["name"]), ["", HOME]) as Array)[1]


static func room(sign: String) -> Color:
	return ROOMS.get(sign, HOME)


## A whole page. strength: how much of the light there is at the brightest corner.
static func page(c: CanvasItem, r: Rect2, light: Color, strength: float = 0.17) -> void:
	c.draw_rect(r, UiKit.SLATE)
	_wash(c, r, light, strength)


## The panel at the left, with the place still in view beside it: its edge leans over the picture.
static func side(c: CanvasItem, r: Rect2, light: Color) -> void:
	var over: float = r.size.y * LEAN * 0.75
	var edge: PackedVector2Array = [Vector2(r.end.x + over, r.position.y), r.end]
	c.draw_polygon(PackedVector2Array([r.position, edge[0], edge[1], Vector2(r.position.x, r.end.y)]), PackedColorArray([_mix(light, 0.16), _mix(light, 0.07), UiKit.SLATE, UiKit.SLATE]))
	c.draw_line(edge[0] + Vector2(4, 0), edge[1] + Vector2(4, 0), Color(UiKit.SLATE, 0.55), 5.0, true)
	c.draw_line(edge[0], edge[1], Color(UiKit.TEXT, 0.55), 1.0, true)


static func _wash(c: CanvasItem, r: Rect2, light: Color, strength: float) -> void:
	var a: Vector2 = r.position
	var b: Vector2 = r.end
	var mid: float = lerpf(a.y, b.y, 0.62)
	var none: Color = Color(light, 0.0)
	c.draw_polygon(PackedVector2Array([a, Vector2(b.x, a.y), Vector2(b.x, mid), Vector2(a.x, mid)]), PackedColorArray([Color(light, strength), Color(light, strength * 0.45), none, none]))
	# One leaning shaft of it, so that the page has a direction
	var from: float = lerpf(a.x, b.x, 0.60)
	var wide: float = r.size.x * 0.24
	var lean: float = r.size.y * LEAN * 1.6
	c.draw_polygon(PackedVector2Array([Vector2(from + lean, a.y), Vector2(from + lean + wide, a.y), Vector2(from + wide, b.y), Vector2(from, b.y)]), PackedColorArray([Color(light, strength * 0.42), Color(light, strength * 0.10), none, none]))


static func _mix(light: Color, share: float) -> Color:
	return UiKit.SLATE.lerp(light, share)


# ------------------------------------------------------------------ leaning panels

## How far a panel of this size leans: narrow ones less, or there would be no room left for a name.
static func lean_of(size: Vector2) -> float:
	return minf(size.y * LEAN, size.x * NARROW)


## The part of a leaning panel between two heights. The panel fills r; its top edge starts lean further right than its foot.
static func slice(r: Rect2, lean: float, from: float, to: float, inset: float = 0.0) -> PackedVector2Array:
	var up: float = lean * (1.0 - from / r.size.y)
	var down: float = lean * (1.0 - to / r.size.y)
	var wide: float = r.size.x - lean
	return PackedVector2Array([r.position + Vector2(up + inset, from), r.position + Vector2(up + wide - inset, from), r.position + Vector2(down + wide - inset, to), r.position + Vector2(down + inset, to)])


static func panel(r: Rect2, lean: float) -> PackedVector2Array:
	return slice(r, lean, 0.0, r.size.y)


## A strip of ink on the world, for one line of words. Both its ends lean.
static func strip(c: CanvasItem, r: Rect2, dark: float = 0.80) -> void:
	c.draw_colored_polygon(panel(r, r.size.y * LEAN * 1.6), Color(UiKit.SLATE, dark))


## A stroke down the leaning left side of a panel.
static func left_edge(r: Rect2, lean: float, wide: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(lean, 0), r.position + Vector2(lean + wide, 0), r.position + Vector2(wide, r.size.y), r.position + Vector2(0, r.size.y)])
