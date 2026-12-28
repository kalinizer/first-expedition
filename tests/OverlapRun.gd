class_name OverlapRun extends RefCounted
## The body of tests/Overlap.gd, apart because it names project classes.

const PITCH: float = 50.0
const PERSON: Vector2 = Vector2(1.3, 1.9)     # metres on screen, after the shader's stretch
const BOSS: Vector2 = Vector2(2.9, 3.9)


static func card(u: CombatUnit) -> Rect2:
	var size: Vector2 = BOSS if u.boss else PERSON
	# Seen from 50 degrees above, a step in depth moves the feet by sin(50) of its length
	return Rect2(u.pos.x - size.x / 2.0, u.pos.y * sin(deg_to_rad(PITCH)) - size.y, size.x, size.y)


## 0 to 1: how much of u is behind people nearer to the camera.
static func covered(u: CombatUnit, all: Array[CombatUnit]) -> float:
	var r: Rect2 = card(u)
	var front: Array[Rect2] = []
	for o: CombatUnit in all:
		if o != u and o.pos.y > u.pos.y and card(o).intersects(r):
			front.append(card(o))
	if front.is_empty():
		return 0.0
	var hit: int = 0
	for ix: int in 8:
		for iy: int in 10:
			var p: Vector2 = r.position + Vector2((ix + 0.5) / 8.0 * r.size.x, (iy + 0.5) / 10.0 * r.size.y)
			for f: Rect2 in front:
				if f.has_point(p):
					hit += 1
					break
	return hit / 80.0


## Share of moments in which somebody's hero is more than half covered, for one fight.
static func hero_share(s: GameSession) -> float:
	var sim: CombatSimulator = s.raid
	var people: int = 0
	var hidden: int = 0
	while sim.outcome == "" and sim.ticks < 12000:
		sim.tick()
		if sim.ticks % 5 != 0 or sim.living(1).is_empty():
			continue
		var all: Array[CombatUnit] = sim.living(0)
		all.append_array(sim.living(1))
		for u: CombatUnit in sim.living(0):
			people += 1
			hidden += int(covered(u, all) > 0.5)
	return float(hidden) / maxi(1, people)


func run(a: PackedStringArray) -> void:
	var n: int = int(a[0]) if a.size() > 0 else 8
	var from: int = int(a[1]) if a.size() > 1 else 1
	var top: int = int(a[2]) if a.size() > 2 else 3
	for f: int in range(1, top + 1):
		var people: int = 0
		var hidden: int = 0
		var foes: int = 0
		var foes_hidden: int = 0
		var wins: int = 0
		var pile: int = 0
		var looks: int = 0
		for i: int in n:
			var s: GameSession = TestCase.raid(from + i * 37, f)
			var bot: TestBot = TestBot.new(s)
			var sim: CombatSimulator = s.raid
			while sim.outcome == "" and sim.ticks < 12000:
				sim.tick()
				if sim.ticks % 6 == 0:
					bot._command(sim)
				if sim.ticks % 5 != 0 or sim.living(1).is_empty():
					continue
				var all: Array[CombatUnit] = sim.living(0)
				all.append_array(sim.living(1))
				var worst: int = 0
				for u: CombatUnit in all:
					var c: bool = covered(u, all) > 0.5
					if u.team == 0:
						people += 1
						hidden += int(c)
					else:
						foes += 1
						foes_hidden += int(c)
					var over: int = 0
					for o: CombatUnit in all:
						over += int(o != u and card(o).grow(-0.35).intersects(card(u).grow(-0.35)))
					worst = maxi(worst, over)
				looks += 1
				pile += int(worst > 2)
			wins += int(sim.outcome == "clear")
		print("Floor %d: %.1f%% of heroes and %.1f%% of monsters more than half covered; %.1f%% of moments have a pile of four or more; %d of %d won" % [
			f, 100.0 * hidden / maxi(1, people), 100.0 * foes_hidden / maxi(1, foes), 100.0 * pile / maxi(1, looks), wins, n])
