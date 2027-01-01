class_name Inside extends RefCounted
## Furniture inside a building, put where the Master wants it. Looks, and where people sit, sleep and work; no number depends on it.
##
## CitadelState.inside is {building: {thing: [x, z, turn]}}: centimetres from the back left corner of the room to the middle of the
## thing, and how far it was turned, in degrees, by quarters. What nobody has moved is not in it. A thing takes its seats and the
## places people stand at with it: everything that asks ThreeTerraceCitadel where a spot is gets the one it is at now.

const STEP: float = 0.2                     # the net on which is looked for a way in
const BODY: float = 0.16                    # from a thing, for somebody who goes sideways


static func table() -> Dictionary:
	return Tables.table("inside")


static func has(id: String) -> bool:
	return table().has(id) and id != "_note"


static func things(id: String) -> Dictionary:
	return table()[id]["things"]


static func room(id: String) -> Rect2:
	var r: Array = table()[id]["room"]
	return Rect2(r[0], r[1], r[2], r[3])


static func read_all(v: Variant) -> Dictionary:
	var out: Dictionary = {}
	for id: Variant in v if v is Dictionary else {}:
		if not id is String or not has(id) or not v[id] is Dictionary:
			continue
		for thing: Variant in v[id]:
			var at: Variant = v[id][thing]
			if thing is String and things(id).has(thing) and at is Array and at.size() == 3 and at.all(func(n: Variant) -> bool: return n is float or n is int):
				(out.get_or_add(id, {}) as Dictionary)[thing] = [int(at[0]), int(at[1]), posmod(int(at[2]) / 90 * 90, 360)]
	return out


# ------------------------------------------------------------------ where a thing is

## Its middle, from the middle of the building.
static func at(now: Dictionary, id: String, thing: String) -> Vector2:
	var moved: Array = (now.get(id, {}) as Dictionary).get(thing, [])
	if not moved.is_empty():
		return room(id).position + Vector2(moved[0], moved[1]) / 100.0
	return home(id, thing)


static func home(id: String, thing: String) -> Vector2:
	var a: Array = things(id)[thing]["at"]
	return Vector2(a[0], a[1])


static func turn(now: Dictionary, id: String, thing: String) -> int:
	return int((now.get(id, {}) as Dictionary).get(thing, [0, 0, 0])[2])


static func rect(now: Dictionary, id: String, thing: String) -> Rect2:
	var s: Array = things(id)[thing]["size"]
	var size: Vector2 = Vector2(s[0], s[1]) if turn(now, id, thing) % 180 == 0 else Vector2(s[1], s[0])
	return Rect2(at(now, id, thing) - size / 2.0, size)


## The thing that has this place of the first building, measured from its middle, or "".
static func thing_at(id: String, p: Vector2) -> String:
	for thing: String in things(id):
		if rect({}, id, thing).grow(0.02).has_point(p):
			return thing
	return ""


## From where it was built to where it is.
static func move(now: Dictionary, id: String, thing: String) -> Transform3D:
	if not (now.get(id, {}) as Dictionary).has(thing):
		return Transform3D.IDENTITY
	var from: Vector2 = home(id, thing)
	var to: Vector2 = at(now, id, thing)
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turn(now, id, thing))), Vector3(to.x, 0, to.y)) * Transform3D(Basis.IDENTITY, Vector3(-from.x, 0, -from.y))


# ------------------------------------------------------------------ may it stand there

static func fixed(id: String) -> Array:
	return table()[id]["fixed"]


## What is wrong with the room as it would be, in words, or "". thing: the one that is being moved.
static func problem(now: Dictionary, id: String, thing: String) -> String:
	var r: Rect2 = rect(now, id, thing)
	if not room(id).grow(0.01).encloses(r):
		return "There is a wall"
	for f: Array in fixed(id):
		if Rect2(f[1], f[2], f[3], f[4]).grow(-0.01).intersects(r):
			return "%s is there" % f[0]
	for other: String in things(id):
		if other != thing and rect(now, id, other).grow(-0.01).intersects(r):
			return "%s is there" % things(id)[other]["name"]
	var far: String = shut_off(now, id)
	return "" if far == "" else "Nobody could get to the %s any more" % str(things(id)[far]["name"]).to_lower()


## The first thing nobody can walk up to from a door, or "".
static func shut_off(now: Dictionary, id: String) -> String:
	var r: Rect2 = room(id)
	var wide: int = int(r.size.x / STEP)
	var deep: int = int(r.size.y / STEP)
	var full: Array[Rect2] = []
	for thing: String in things(id):
		full.append(rect(now, id, thing))
	for f: Array in fixed(id):
		full.append(Rect2(f[1], f[2], f[3], f[4]))
	var open: Callable = func(c: Vector2i) -> bool:
		var p: Vector2 = r.position + (Vector2(c) + Vector2.ONE * 0.5) * STEP
		return not full.any(func(t: Rect2) -> bool: return t.grow(BODY).has_point(p))
	var seen: Dictionary = {}
	var next: Array[Vector2i] = []
	for d: Array in table()[id]["doors"]:
		var c: Vector2i = Vector2i(((Vector2(d[0], d[1]) - r.position) / STEP).floor()).clamp(Vector2i.ZERO, Vector2i(wide - 1, deep - 1))
		if open.call(c) and not seen.has(c):
			seen[c] = true
			next.append(c)
	while not next.is_empty():
		var c: Vector2i = next.pop_back()
		for by: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + by
			if n.x >= 0 and n.y >= 0 and n.x < wide and n.y < deep and not seen.has(n) and open.call(n):
				seen[n] = true
				next.append(n)
	for thing: String in things(id):
		var near: Rect2 = rect(now, id, thing).grow(0.45)
		if not seen.keys().any(func(c: Vector2i) -> bool: return near.has_point(r.position + (Vector2(c) + Vector2.ONE * 0.5) * STEP)):
			return thing
	return ""


# ------------------------------------------------------------------ doing it

## x and z: centimetres from the back left corner. thing "all": everything back to where it was.
static func put(c: CitadelState, id: String, thing: String, x: int, z: int, deg: int) -> String:
	if not has(id) or not c.built(id):
		return "There is nothing to move there"
	var now: Dictionary = c.inside.duplicate(true)
	if thing == "all":
		now.erase(id)
		c.inside = now
		return ""
	if not things(id).has(thing) or deg % 90 != 0:
		return "Nobody knows what that is"
	(now.get_or_add(id, {}) as Dictionary)[thing] = [x, z, posmod(deg, 360)]
	var bad: String = problem(now, id, thing)
	if bad == "":
		c.inside = now
	return bad
