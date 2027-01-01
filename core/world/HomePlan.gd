class_name HomePlan extends RefCounted
## The plan of a settlement, second way of making one (HomeMaker.VERSION 2): one of six ways to lie in the land, three wards
## with outlines of their own, how high each lies, the stairs or bridges between them, where every building stands and which
## way it is turned, and the open plots. Numbers in data/base_archetypes.json. Nothing here draws anything: faults() can say
## whether a plan is any good without a screen, and nothing with a fault is ever given to an account.
##
## All of it is metres seen from above, x to the right and y toward the camera. A turn is in radians, and a building turned
## by 0 has its door toward the camera.

const SIDES: int = 48                    # corners of an outline, one for every 7.5 degrees from its middle
const EDGE: float = 2.9                  # from the wall to anything that stands
const GAP: float = 2.02                  # between two buildings
const TIGHT: float = 0.8                 # beside a place that has no walls
const TURN: float = 0.6108               # 35 degrees
const WIDEST: Vector2 = Vector2(118.0, 106.0)
const LANTERNS: float = 8.7              # room for the lanterns of the dead
const GATE_CLEAR: float = 2.9
const APART: float = 4.6                 # between two wards
const PITCH: float = 50.0                # of the camera when homes were laid out. It stays, or every home that exists would be another one; the camera is lower now
const EYE: float = 1.0                   # what has to be seen of a doorway, above its floor
const WALL: float = 3.4                  # the far wall of a ward at its highest


static func table() -> Dictionary:
	return Tables.table("base_archetypes")


## {archetype, middles, radii, outlines, heights, links, cells, plots, lanterns, island}
static func make(root: int, kind: String) -> Dictionary:
	var id: String = _which(DeterministicStream.derive(root, "DIMENSION", 6), kind)
	var out: Dictionary = {}
	for i: int in 40:
		var rng: DeterministicStream = DeterministicStream.derive(root, "DIMENSION", 300 + i)
		out = _wards_that_fit(rng, id)
		if not out.is_empty() and _furnish(rng, out) and faults(out).is_empty():
			out["tries"] = i + 1
			return out
	return _sure(root, id)


## Every kind of land may lie in any of the ways, some much more often than others.
static func _which(rng: DeterministicStream, kind: String) -> String:
	var ids: Array = (table()["archetypes"] as Dictionary).keys()
	var w: Dictionary = table()["weights"].get(kind, {})
	var all: float = 0.0
	for id: String in ids:
		all += float(w.get(id, 1.0))
	var at: float = rng.range_f(0.0, all)
	for id: String in ids:
		at -= float(w.get(id, 1.0))
		if at <= 0.0:
			return id
	return ids[-1]


## The plan that comes out when forty tries did not fit: other seeds' tries, until one does. Hardly ever needed.
static func _sure(root: int, id: String) -> Dictionary:
	for i: int in 400:
		var rng: DeterministicStream = DeterministicStream.derive(root + 1 + i, "DIMENSION", 340)
		var out: Dictionary = _wards_that_fit(rng, id if i < 200 else "asymmetric_outworks")
		if not out.is_empty() and _furnish(rng, out) and faults(out).is_empty():
			out["tries"] = 41 + i
			return out
	push_error("no plan for seed %d" % root)
	return {}


# ------------------------------------------------------------------ the wards

static func _wards_that_fit(rng: DeterministicStream, id: String) -> Dictionary:
	for i: int in 120:
		var out: Dictionary = _wards(rng, id)
		if not out.is_empty():
			return out
	return {}


static func _wards(rng: DeterministicStream, id: String) -> Dictionary:
	var a: Dictionary = table()["archetypes"][id]
	var rows: Array = table()["wards"]["size"]
	var lines: Array[PackedVector2Array] = []
	var wide: Array[float] = []
	for t: int in 3:
		lines.append(_outline(rng, a["shape"], rng.range_f(rows[t][0], rows[t][1]), a["stretch"]))
		wide.append(_reach(lines[t]))
	var flip: float = -1.0 if bool(a["mirror"]) and rng.chance(0.5) else 1.0
	var at: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	if a.has("basin"):
		var hole: float = rng.range_f(a["basin"][0], a["basin"][1])
		var way: float = 90.0 + rng.range_f(-22.0, 22.0)
		for t: int in 3:
			at[t] = _push(lines[t], deg_to_rad(way), hole)
			way += flip * rng.range_f(a["turn"][0], a["turn"][1])
	else:
		for t: int in [1, 2]:
			var way: float = deg_to_rad(rng.range_f(a["way"][t - 1][0], a["way"][t - 1][1]))
			var d: Vector2 = Vector2(cos(way) * flip, sin(way))
			var from: int = t - 1
			at[t] = at[from] + d * (_edge(lines[from], d.angle()) + _edge(lines[t], (-d).angle()) + rng.range_f(a["gap"][0], a["gap"][1]))
	var box: Rect2 = Rect2(at[0] + lines[0][0], Vector2.ZERO)
	for t: int in 3:
		for p: Vector2 in lines[t]:
			box = box.expand(at[t] + p)
	if box.size.x > WIDEST.x or box.size.y > WIDEST.y:
		return {}
	var shift: Vector2 = Vector2(0, -8.0) - box.get_center()
	for t: int in 3:
		at[t] += shift
		for i: int in SIDES:
			lines[t][i] += at[t]
	for t: int in 3:
		for o: int in range(t + 1, 3):
			if _overlap(_grown(lines[t], APART), lines[o]):
				return {}
	var low: float = rng.range_f(a["rise"][0], a["rise"][1])
	var out: Dictionary = {"archetype": id, "middles": at, "radii": wide, "outlines": lines, "heights": [0.0, low, low + rng.range_f(a["rise"][0], a["rise"][1])],
		"links": [], "cells": {}, "plots": {}}
	var pairs: Array = [[0, 1], [1, 2]]
	if a.has("also"):
		pairs.append(a["also"])
	for pair: Array in pairs:
		if not _join(rng, out, int(pair[0]), int(pair[1]), a["link"]):
			return {}
	if rng.chance(float(a["second"])):
		var pair: Array = rng.pick(pairs)
		_join(rng, out, int(pair[0]), int(pair[1]), a["link"])
	var far: float = maxf(box.size.x * 0.98, box.size.y * 1.08) * 1.88
	var top: float = float(out["heights"][2]) * 0.3
	out["island"] = {"focus": [0, top, -11], "distance": far, "carry_focus": [0, top, -11], "carry_distance": far * 0.6,
		"limits": [-box.size.x / 2.0 - 6.0, -8.0 - box.size.y / 2.0 - 4.0, box.size.x + 12.0, box.size.y + 6.0]}
	return out


## The middle of an outline whose nearest edge is this far from the middle of the basin.
static func _push(line: PackedVector2Array, way: float, hole: float) -> Vector2:
	var d: Vector2 = Vector2.from_angle(way)
	return d * (hole + _edge(line, (-d).angle()))


## A closed line round (0, 0) with the area of a circle of this radius, 48 corners. Every point of it can be seen from the middle.
static func _outline(rng: DeterministicStream, shape: String, size: float, stretch: Array) -> PackedVector2Array:
	var raw: PackedVector2Array = []
	var phase: Array[float] = [rng.range_f(0, TAU), rng.range_f(0, TAU), rng.range_f(0, TAU)]
	match shape:
		"broken":                                        # walls somebody measured, and corners that slipped
			var n: int = rng.range_i(4, 6)
			for i: int in n:
				raw.append(Vector2.from_angle(phase[0] + TAU * (i + rng.range_f(-0.16, 0.16)) / n) * rng.range_f(0.90, 1.12))
		"ledge":                                         # wide, with a straight back
			for i: int in 96:
				var a: float = TAU * i / 96.0
				var r: float = pow(pow(absf(cos(a)), 3.0) + pow(absf(sin(a)), 3.0), -1.0 / 3.0)
				raw.append(Vector2.from_angle(a) * r * (1.0 + 0.045 * sin(3.0 * a + phase[0]) + 0.035 * sin(7.0 * a + phase[1])))
		_:
			var waves: Array = {"lobes": [0.05, 0.10, 0.05], "kidney": [0.10, 0.04, 0.03], "deep": [0.07, 0.12, 0.07]}[shape]
			for i: int in 96:
				var a: float = TAU * i / 96.0
				raw.append(Vector2.from_angle(a) * (1.0 + waves[0] * sin(2.0 * a + phase[0]) + waves[1] * sin(3.0 * a + phase[1]) + waves[2] * sin(5.0 * a + phase[2])))
	var long: float = sqrt(rng.range_f(stretch[0], stretch[1]))
	var mid: Vector2 = Vector2.ZERO
	var twice: float = 0.0
	for i: int in raw.size():
		raw[i] = Vector2(raw[i].x * long, raw[i].y / long)
	for i: int in raw.size():
		var c: float = raw[i].cross(raw[(i + 1) % raw.size()])
		twice += c
		mid += (raw[i] + raw[(i + 1) % raw.size()]) * c
	mid /= 3.0 * twice
	var out: PackedVector2Array = []
	for i: int in raw.size():
		raw[i] -= mid
	for i: int in SIDES:
		out.append(Vector2.from_angle(TAU * i / SIDES) * _edge(raw, TAU * i / SIDES))
	var area: float = 0.0
	for i: int in SIDES:
		area += out[i].cross(out[(i + 1) % SIDES]) / 2.0
	var by: float = size * sqrt(PI / area)
	for i: int in SIDES:
		out[i] *= by
	return out


## How far a closed line is from (0, 0) in this direction.
static func _edge(line: PackedVector2Array, a: float) -> float:
	var far: Vector2 = Vector2.from_angle(a) * 1000.0
	for i: int in line.size():
		var hit: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, far, line[i], line[(i + 1) % line.size()])
		if hit != null:
			return (hit as Vector2).length()
	return 0.0


static func _reach(line: PackedVector2Array) -> float:
	var top: float = 0.0
	for p: Vector2 in line:
		top = maxf(top, p.length())
	return top


static func _grown(line: PackedVector2Array, by: float) -> PackedVector2Array:
	var best: PackedVector2Array = []
	for p: PackedVector2Array in Geometry2D.offset_polygon(line, by, Geometry2D.JOIN_MITER):
		if p.size() > best.size() or best.is_empty():
			best = p
	return best


static func _overlap(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	return not Geometry2D.intersect_polygons(a, b).is_empty()


## One way between two wards, leaving and arriving squarely enough, and not over the third. Never from the front of the
## lower ward: the lanterns are there, and whatever climbed from it would stand in the way of everything behind.
static func _join(rng: DeterministicStream, out: Dictionary, a: int, b: int, kind: String) -> bool:
	var at: Array = out["middles"]
	var rise: float = float(out["heights"][b]) - float(out["heights"][a])
	var third: PackedVector2Array = _grown(out["outlines"][3 - a - b], 2.8)
	var best: Dictionary = {}
	for i: int in 60:
		var straight: float = (at[b] - at[a] as Vector2).angle()
		var u: Vector2 = Vector2.from_angle(straight + rng.range_f(-0.9, 0.9))
		var v: Vector2 = Vector2.from_angle(straight + PI + rng.range_f(-0.9, 0.9))
		if a == 0 and u.y > 0.35:
			continue
		var p: Vector2 = at[a] + u * (_local_edge(out, a, u) - 2.6)
		var q: Vector2 = at[b] + v * (_local_edge(out, b, v) - 1.6)
		var d: Vector2 = (q - p).normalized()
		if d.dot(u) < 0.62 or d.dot(-v) < 0.62 or p.distance_to(q) < maxf(7.5, rise * 1.15) or p.distance_to(q) > 34.0:
			continue
		if not _overlap(PackedVector2Array([p + d.orthogonal(), q + d.orthogonal(), q - d.orthogonal(), p - d.orthogonal()]), third) \
				and out["links"].all(func(l: Dictionary) -> bool: return _clear_of(l, p, q)):
			if best.is_empty() or p.distance_to(q) < (best["from"] as Vector2).distance_to(best["to"]) - 4.0:
				best = {"wards": [a, b], "from": p, "to": q, "kind": kind}
			if i > 12 and not best.is_empty():
				break
	if best.is_empty():
		return false
	out["links"].append(best)
	return true


static func _clear_of(l: Dictionary, p: Vector2, q: Vector2) -> bool:
	if Geometry2D.segment_intersects_segment(l["from"], l["to"], p, q) != null:
		return false
	for pair: Array in [[l["from"], p, q], [l["to"], p, q], [p, l["from"], l["to"]], [q, l["from"], l["to"]]]:
		if Geometry2D.get_closest_point_to_segment(pair[0], pair[1], pair[2]).distance_to(pair[0]) < 7.0:
			return false
	return true


static func _local_edge(out: Dictionary, t: int, d: Vector2) -> float:
	return edge(out["outlines"][t], out["middles"][t], d.angle())


## How far the wall of a ward is from its middle in this direction. Between two corners it runs straight.
static func edge(line: PackedVector2Array, middle: Vector2, a: float) -> float:
	var at: float = fposmod(a, TAU) / TAU * SIDES
	var i: int = int(at) % SIDES
	var p: Vector2 = line[i] - middle
	var q: Vector2 = line[(i + 1) % SIDES] - middle
	var d: Vector2 = Vector2.from_angle(a)
	var across: float = d.cross(q - p)
	return p.cross(q - p) / across if absf(across) > 0.0001 else p.length()


# ------------------------------------------------------------------ what stands on them

## Home rectangle of a cell, "<ward>/<name>".
static func home(cell: String) -> Rect2:
	for c: Array in Tables.table("home_ground")["wards"][cell.get_slice("/", 0).to_int()]["cells"]:
		if c[0] == cell.get_slice("/", 1):
			return Rect2(c[1], c[2], c[3] - c[1], c[4] - c[2])
	return Rect2()


## Corners of a rectangle turned about its middle.
static func quad(at: Vector2, size: Vector2, yaw: float) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for c: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		out.append(at + turned(c * size, yaw))
	return out


## The same turn as Basis(Vector3.UP, yaw) makes, on x and z.
static func turned(p: Vector2, yaw: float) -> Vector2:
	return Vector2(p.x * cos(yaw) + p.y * sin(yaw), -p.x * sin(yaw) + p.y * cos(yaw))


## In front of the door of something this deep: where the road to it ends.
static func door(at: Vector2, size: Vector2, yaw: float) -> Vector2:
	return at + turned(Vector2(0, size.y / 2.0 + 0.9), yaw)


static func _furnish(rng: DeterministicStream, out: Dictionary) -> bool:
	var w: Dictionary = table()["wards"]
	for t: int in 3:
		var list: Array[Dictionary] = []
		for id: String in w["cells"][t]:
			list.append({"id": id, "size": home(id).size, "open": (w["no_walls"] as Array).has(id)})
		for id: String in w["plots"][t]:
			list.append({"id": id, "size": Vector2(w["plots"][t][id][0], w["plots"][t][id][1]), "open": false})
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var x: float = a["size"].x * a["size"].y
			var y: float = b["size"].x * b["size"].y
			return x > y or (x == y and str(a["id"]) < str(b["id"])))
		var gates: Array[Vector2] = []
		for l: Dictionary in out["links"]:
			for e: int in 2:
				if int(l["wards"][e]) == t:
					gates.append(l[["from", "to"][e]])
		var done: Dictionary = {}
		for i: int in 14:
			if t == 0:
				out["lanterns"] = _lanterns(rng, out)
			done = _pack(rng, out, t, list, gates)
			if not done.is_empty():
				break
		if done.is_empty():
			return false
		for id: String in done:
			if id.contains("/"):
				out["cells"][id] = done[id]
			else:
				out["plots"][id] = done[id]
	return true


static func _lanterns(rng: DeterministicStream, out: Dictionary) -> Vector2:
	var a: float = PI / 2.0 + rng.range_f(-0.5, 0.5)
	return (out["middles"][0] as Vector2) + Vector2.from_angle(a) * (_local_edge(out, 0, Vector2.from_angle(a)) - LANTERNS - 0.9)


## Throws them down largest first, each where it has room, and turns each toward what is in front of it.
static func _pack(rng: DeterministicStream, out: Dictionary, t: int, list: Array[Dictionary], gates: Array[Vector2]) -> Dictionary:
	var inner: PackedVector2Array = _grown(out["outlines"][t], -EDGE)
	if inner.is_empty():
		return {}
	var box: Rect2 = Rect2(inner[0], Vector2.ZERO)
	for p: Vector2 in inner:
		box = box.expand(p)
	var heart: Vector2 = out["lanterns"] if t == 0 else gates[0]
	var done: Dictionary = {}
	var stood: Array[Dictionary] = []                   # {at, r, open, quad}
	for thing: Dictionary in list:
		var size: Vector2 = thing["size"]
		var r: float = size.length() / 2.0
		var found: bool = false
		for i: int in 130 if size.x * size.y > 40.0 else 70:
			var at: Vector2 = Vector2(rng.range_f(box.position.x, box.end.x), rng.range_f(box.position.y, box.end.y))
			if not Geometry2D.is_point_in_polygon(at, inner):
				continue
			if size.x * size.y > 40.0 and i % 2 == 0:      # great houses go toward the wall, or nothing else has room
				var out_by: Vector2 = (at - out["middles"][t]).normalized()
				for step: int in 12:
					if not Geometry2D.is_point_in_polygon(at + out_by * (size.y * 0.5 + 0.7), inner):
						break
					at += out_by * 0.7
			var yaw: float = _facing(rng, heart - at)
			var q: PackedVector2Array = quad(at, size, yaw)
			if t == 0 and _apart(q, out["lanterns"]) < LANTERNS or gates.any(func(g: Vector2) -> bool: return _apart(q, g) < GATE_CLEAR):
				continue
			if not Geometry2D.clip_polygons(q, inner).is_empty():
				continue
			var hit: bool = false
			for o: Dictionary in stood:
				var gap: float = TIGHT if o["open"] or thing["open"] else GAP
				if at.distance_to(o["at"]) < r + float(o["r"]) + gap and between(o["quad"], q) < gap:
					hit = true
					break
			if hit:
				continue
			done[thing["id"]] = {"ward": t, "at": at, "yaw": yaw, "size": size}
			stood.append({"at": at, "r": r, "open": thing["open"], "quad": q})
			found = true
			break
		if not found:
			return {}
	return done


## A building looks at what people gather round, as far as it can turn and still show its door. With that behind it, it
## stands square to it all the same, its back to the crowd.
static func _facing(rng: DeterministicStream, to: Vector2) -> float:
	var yaw: float = atan2(to.x, to.y)
	if absf(yaw) > PI / 2.0:
		yaw -= signf(yaw) * PI
	return clampf(yaw + rng.range_f(-0.12, 0.12), -TURN, TURN)


## Clear ground between two buildings.
static func between(a: PackedVector2Array, b: PackedVector2Array) -> float:
	if _overlap(a, b):
		return 0.0
	var best: float = INF
	for i: int in a.size():
		best = minf(best, minf(_apart(a, b[i]), _apart(b, a[i])))
	return best


static func _apart(q: PackedVector2Array, p: Vector2) -> float:
	if Geometry2D.is_point_in_polygon(p, q):
		return 0.0
	var best: float = INF
	for i: int in q.size():
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, q[i], q[(i + 1) % q.size()]).distance_to(p))
	return best


# ------------------------------------------------------------------ the open plots

## The buildings that have no ground of their own and stand on an open plot.
static func buildings() -> Array:
	return (table()["plot_needs"] as Dictionary).keys().filter(func(id: String) -> bool: return not id.begins_with("_"))


## May this building stand on this plot? It has to have the room, and some belong no lower than a certain ward.
static func fits(out: Dictionary, building: String, plot: String) -> bool:
	if not buildings().has(building):
		return false
	var need: Array = table()["plot_needs"][building]
	if not (out["plots"] as Dictionary).has(plot):
		return false
	var it: Dictionary = out["plots"][plot]
	return int(it["ward"]) + 1 >= int(need[2]) and it["size"].x >= float(need[0]) and it["size"].y >= float(need[1])


## A plot for each of these, for whoever does not choose: the one that needs the most room first, on the smallest that will do.
static func share_out(out: Dictionary, buildings: Array, taken: Dictionary = {}) -> Dictionary:
	var spots: Dictionary = taken.duplicate()
	var needs: Dictionary = table()["plot_needs"]
	var order: Array = buildings.filter(func(id: String) -> bool: return buildings().has(id) and not spots.has(id))
	order.sort_custom(func(a: String, b: String) -> bool:
		var x: float = float(needs[a][0]) * float(needs[a][1]) + 1000.0 * float(needs[a][2])
		var y: float = float(needs[b][0]) * float(needs[b][1]) + 1000.0 * float(needs[b][2])
		return x > y or (x == y and a < b))
	for id: String in order:
		var best: String = ""
		for plot: String in out["plots"]:
			if fits(out, id, plot) and not spots.values().has(plot) and (best == "" or out["plots"][plot]["size"].x < out["plots"][best]["size"].x):
				best = plot
		if best != "":
			spots[id] = best
	return spots


## "stairs" for the plot of its ward that lies nearest a way in or out, "far" for the one farthest from all of them, else "".
static func side(out: Dictionary, plot: String) -> String:
	if not (out["plots"] as Dictionary).has(plot):
		return ""
	var ward: int = out["plots"][plot]["ward"]
	var near: String = ""
	var far: String = ""
	var least: float = INF
	var most: float = -1.0
	for id: String in out["plots"]:
		if int(out["plots"][id]["ward"]) != ward:
			continue
		var d: float = INF
		for l: Dictionary in out["links"]:
			for e: int in 2:
				if int(l["wards"][e]) == ward:
					d = minf(d, (l[["from", "to"][e]] as Vector2).distance_to(out["plots"][id]["at"]))
		if d < least:
			least = d
			near = id
		if d > most:
			most = d
			far = id
	return "stairs" if plot == near else "far" if plot == far else ""


## Metres on foot between two buildings, over whichever ways join their wards. A building stands in its cell, or on the plot in spots.
static func walk(out: Dictionary, spots: Dictionary, a: String, b: String) -> float:
	var ends: Array[Dictionary] = []
	for id: String in [a, b]:
		var it: Dictionary = out["plots"].get(spots.get(id, ""), {})
		for key: String in out["cells"]:                 # "1/smithy": the ward it had in the first settlement comes first
			if key.get_slice("/", 1) == id:
				it = out["cells"][key]
		if it.is_empty():
			return INF
		ends.append(it)
	return _walk(out, ends[0]["at"], int(ends[0]["ward"]), ends[1]["at"], int(ends[1]["ward"]), [int(ends[0]["ward"])])


static func _walk(out: Dictionary, p: Vector2, at: int, to: Vector2, goal: int, been: Array) -> float:
	if at == goal:
		return p.distance_to(to)
	var best: float = INF
	for l: Dictionary in out["links"]:
		for e: int in 2:
			if int(l["wards"][e]) == at and not been.has(int(l["wards"][1 - e])):
				var foot: Vector2 = l[["from", "to"][e]]
				var head: Vector2 = l[["to", "from"][e]]
				best = minf(best, p.distance_to(foot) + foot.distance_to(head) + _walk(out, head, int(l["wards"][1 - e]), to, goal, been + [int(l["wards"][1 - e])]))
	return best


# ------------------------------------------------------------------ is it any good

## Everything wrong with a plan, in words. Empty is good.
static func faults(out: Dictionary) -> Array[String]:
	var bad: Array[String] = []
	var things: Dictionary = (out["cells"] as Dictionary).merged(out["plots"])
	var open: Array = table()["wards"]["no_walls"]
	var quads: Dictionary = {}
	for id: String in things:
		quads[id] = quad(things[id]["at"], things[id]["size"], things[id]["yaw"])
		if absf(float(things[id]["yaw"])) > TURN + 0.0001:
			bad.append("%s is turned too far" % id)
		if not Geometry2D.clip_polygons(quads[id], out["outlines"][things[id]["ward"]]).is_empty():
			bad.append("%s stands over the edge" % id)
	var ids: Array = things.keys()
	for i: int in ids.size():
		for j: int in range(i + 1, ids.size()):
			if things[ids[i]]["ward"] == things[ids[j]]["ward"]:
				var gap: float = 0.0 if open.has(ids[i]) or open.has(ids[j]) else 2.0
				if between(quads[ids[i]], quads[ids[j]]) <= gap:
					bad.append("%s and %s are too close" % [ids[i], ids[j]])
	for t: int in 3:
		bad.append_array(_unreached(out, t, things, quads))
	for id: String in things:
		if not open.has(id):
			var by: String = _hidden(out, id, things, quads)
			if by != "":
				bad.append("the door of %s is behind %s" % [id, by])
	return bad


## Doors on a ward that cannot be walked to from where its first stairs arrive. One step is 0.75 m, and nobody squeezes.
static func _unreached(out: Dictionary, t: int, things: Dictionary, quads: Dictionary) -> Array[String]:
	const STEP: float = 0.75
	var line: PackedVector2Array = _grown(out["outlines"][t], -0.6)
	var walls: Array[PackedVector2Array] = []
	var from: Array[Vector2] = []
	var doors: Dictionary = {}
	for id: String in things:
		if things[id]["ward"] == t:
			if not (table()["wards"]["no_walls"] as Array).has(id):
				walls.append(_grown(quads[id], 0.45))
			doors[id] = door(things[id]["at"], things[id]["size"], things[id]["yaw"])
	if t == 0:
		from.append(doors["0/plaza"])                     # everybody begins there
	for l: Dictionary in out["links"]:
		for e: int in 2:
			if int(l["wards"][e]) == t:
				if from.is_empty():
					from.append(l[["from", "to"][e]])
				else:
					doors["%s to ward %d" % [l["kind"], int(l["wards"][1 - e]) + 1]] = l[["from", "to"][e]]
	var free: Dictionary = {}
	var ask: Callable = func(c: Vector2i) -> bool:
		if not free.has(c):
			var p: Vector2 = Vector2(c) * STEP
			free[c] = Geometry2D.is_point_in_polygon(p, line) and not walls.any(func(w: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, w))
		return free[c]
	var near: Callable = func(p: Vector2) -> Array:
		var c: Vector2i = Vector2i((p / STEP).round())
		return [c, c + Vector2i(1, 0), c + Vector2i(-1, 0), c + Vector2i(0, 1), c + Vector2i(0, -1), c + Vector2i(1, 1), c + Vector2i(-1, 1)].filter(ask)
	var seen: Dictionary = {}
	var edge_of: Array = near.call(from[0])
	for c: Vector2i in edge_of:
		seen[c] = true
	while not edge_of.is_empty():
		var c: Vector2i = edge_of.pop_back()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not seen.has(c + d) and ask.call(c + d):
				seen[c + d] = true
				edge_of.append(c + d)
	var bad: Array[String] = []
	for id: String in doors:
		if not (near.call(doors[id]) as Array).any(func(c: Vector2i) -> bool: return seen.has(c)):
			bad.append("nobody can walk to %s" % id)
	return bad


## What stands between a doorway and the camera, or "". The camera looks down at PITCH, always the same way.
static func _hidden(out: Dictionary, id: String, things: Dictionary, quads: Dictionary) -> String:
	var it: Dictionary = things[id]
	var tall: Dictionary = table()["wards"]["tall"]
	var p: Vector2 = door(it["at"], it["size"], it["yaw"])
	var up: float = tan(deg_to_rad(PITCH))
	var floor_y: float = out["heights"][it["ward"]]
	for o: String in things:
		if o == id or things[o]["ward"] != it["ward"] or (table()["wards"]["no_walls"] as Array).has(o):
			continue
		var reach: float = (float(tall.get(o, 2.4)) - EYE) / up
		var hit: PackedVector2Array = quads[o]
		for i: int in 4:
			var x: Variant = Geometry2D.segment_intersects_segment(p, p + Vector2(0, reach), hit[i], hit[(i + 1) % 4])
			if x != null:
				return o
	for t: int in 3:
		var over: float = float(out["heights"][t]) + WALL - floor_y - EYE
		if t == it["ward"] or over <= 0.0:
			continue
		if not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([p, p + Vector2(0, over / up)]), out["outlines"][t]).is_empty():
			return "ward %d" % (t + 1)
	return ""
