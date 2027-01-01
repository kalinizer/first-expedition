class_name FightReportRun extends RefCounted
## The body of tests/FightReport.gd. A real fight, 60 pictures a second, every joint of everybody in every one of them.
## sudden: how often in a second of one body some joint changes its speed by more than SUDDEN degrees a frame from one frame to the next.
## hard: how hard the hardest joint does it, middle of all frames, the worst in a hundred, and the worst of all.
## start: the same for the whole body over the ground, in centimetres per frame per frame.
## miss: how far the weapon (from fist to point) is beside the middle of the body it hits, as the camera sees it, where the blow lands, centimetres.
## land: how far the weapon arm is from where the clip wants it when a blow lands, degrees over shoulder, elbow and wrist together.

const DT: float = 1.0 / 60.0
const SUDDEN: float = 6.0

var joints: Dictionary = {}
var by_clip: Dictionary = {}          # body and blow -> how far each missed
var stood: Dictionary = {}            # who -> frames since a blow held them still: stopping dead and going on is meant there
var after: Dictionary = {}            # what somebody was doing -> how many sudden moments


func run(tree: SceneTree) -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var floor_num: int = int(args[0]) if args.size() > 0 else 6
	var seconds: float = float(args[1]) if args.size() > 1 else 25.0
	for on: bool in [false, true]:
		var r: Dictionary = await fight(tree, floor_num, seconds, on)
		print("FIGHT floor %d %-6s sudden %.2f a second  hard %.2f / %.1f / %.1f  start %.2f / %.1f cm  land %.0f  miss %.0f / %.0f cm of %d  drag %.2f m/s  bodies %d  cost %d us  after %s joints %s" % [floor_num, "apex" if on else "before",
			r["sudden"], r["mid"], r["p99"], r["worst"], r["start"], r["start_worst"], r["land"], r["miss"], r["miss_worst"], r["blows"], r["drag"], r["bodies"], r["cost"], r["after"], joints])
		print("CLIPS %s %s" % ["apex" if on else "before", by_clip])
		var most: Array = (r["slides"] as Dictionary).keys()
		most.sort_custom(func(x: String, y: String) -> bool: return r["slides"][x][0] > r["slides"][y][0])
		print("SLIDES %s %s" % ["apex" if on else "before", ", ".join(most.slice(0, 10).map(func(x: String) -> String: return "%s %.2f m/s x%d" % [x, r["slides"][x][0] / r["slides"][x][1], r["slides"][x][1]]))])


func fight(tree: SceneTree, floor_num: int, seconds: float, on: bool, seed_value: int = 11) -> Dictionary:
	Motion.on = on
	seed(5)
	var s: GameSession = TheftTrialRun.begun(floor_num, seed_value, false, [] as Array[String])
	var sim: CombatSimulator = s.raid
	var bot: TestBot = TestBot.new(s)
	var game: Node = tree.root.get_node("GameState")
	game.session = s
	var view: ArenaView = ArenaView.new()
	var eye: MasterCamera = MasterCamera.new()
	var over_it: TacticalSwipeOverlay = TacticalSwipeOverlay.new()
	tree.root.add_child(eye)
	tree.root.add_child(view)
	view.set_process(false)
	view.open(sim, eye, over_it)
	await tree.process_frame
	var past: Dictionary = {}             # who -> [rotations, speeds, place, speed over the ground]
	var hards: Array[float] = []
	var starts: Array[float] = []
	var lands: Array[float] = []
	var misses: Array[float] = []
	var slides: Dictionary = {}           # the same by figure, clip and foot: [sum, how many]
	var drags: Array[float] = []          # how fast a foot near the ground goes over it while somebody strikes, metres a second
	var landed: Array = []                # who struck whom since the last picture
	var paces: Array[float] = []          # how fast whoever walks goes, metres a second
	after = {}
	stood = {}
	by_clip = {}
	joints = {}
	var sudden: int = 0
	var bank: float = 0.0
	var cost: int = 0
	var drawn: int = 0
	var frames: int = 0
	var aways: Array[float] = []          # how far a body is from where the fight has it
	while frames < int(seconds / DT) and sim.outcome == "":
		frames += 1
		bank += DT
		if bank >= CombatSimulator.DT:
			bank -= CombatSimulator.DT
			sim.events.clear()
			sim.tick()
			if sim.ticks % 6 == 0:
				bot._command(sim)
			view._on_tick(sim)
			for e: Dictionary in sim.events:
				if e["t"] in ["hit", "hurt"] and sim.unit(int(e.get("by", -1))) != null and sim.unit(int(e["by"])).style == "melee" and sim.unit(int(e["by"])).windup < 0.0 and not landed.has([e["by"], e["uid"]]):      # a flurry is one movement
					landed.append([e["by"], e["uid"]])
				var hits: LiveFigures.Body = view.people._bodies.get(e.get("by", -1)) if e["t"] == "hit" else null
				if on and hits != null and not hits.motion.wanted.is_empty():
					var off: float = 0.0
					for j: int in hits.motion.arm:
						off += rad_to_deg(hits.motion.shown[j].angle_to(hits.motion.wanted[j]))
					lands.append(off)
		var began: int = Time.get_ticks_usec()
		view._process(DT)
		cost += Time.get_ticks_usec() - began
		for l: Array in landed:
			var far: float = miss(view.people, l[0], l[1])
			if is_finite(far):
				misses.append(far)
				var which: LiveFigures.Body = view.people._bodies[l[0]]
				by_clip.get_or_add(which.kind + " " + which.act, []).append(roundi(far))
		landed.clear()
		for who: Variant in view.people._bodies:
			var b: LiveFigures.Body = view.people._bodies[who]
			var turns: Array[Quaternion] = []
			for r: Array in b.turn_of:
				turns.append(b.bones.get_bone_pose_rotation(r[1]))
			turns.append(Quaternion(Vector3.UP, b.yaw))
			drawn += 1
			var u: CombatUnit = sim.unit(who) if who is int else null
			if u != null and not u.dead:
				aways.append(Vector2(b.node.position.x - u.pos.x, b.node.position.z - u.pos.y).length())
			stood[who] = 0 if b.held else int(stood.get(who, 9)) + 1
			var old: Array = past.get(who, [])
			var feet: Array = []
			if b.motion.toes.size() == 2:                  # a foot stands on its ball and turns round it, so that is what may not slide
				for toe: int in b.motion.toes:
					feet.append(Transform3D(Basis(Vector3.UP, b.yaw), Vector3(b.node.position.x / b.size, b.hop, b.node.position.z / b.size)) * view.people._between(b) * b.bones.get_bone_global_pose(toe).origin)
				if old.size() > 4 and (old[4] as Array).size() == 2 and LiveFigures.STRIKES.has(b.act):
					for i: int in 2:
						if feet[i].y < MotionReportRun.TOUCHES and old[4][i].y < MotionReportRun.TOUCHES:
							var slid: float = Vector2(feet[i].x - old[4][i].x, feet[i].z - old[4][i].z).length() / DT
							drags.append(slid)
							var clip: Array = slides.get_or_add(b.kind + " " + b.act + " " + "lr"[i], [0.0, 0])
							clip[0] += slid
							clip[1] += 1
			var speeds: PackedVector3Array = []
			var over: Vector3 = Vector3.ZERO
			if not old.is_empty() and (old[0] as Array).size() == turns.size():
				over = b.node.position - (old[2] as Vector3)
				if b.act == "walk":
					paces.append(over.length() / DT)
				var most: float = 0.0
				var which: int = 0
				for i: int in turns.size():
					speeds.append(Motion._turn_of(turns[i] * (old[0][i] as Quaternion).inverse()))
					if not (old[1] as PackedVector3Array).is_empty():
						var much: float = speeds[i].distance_to(old[1][i])
						if much > most:
							most = much
							which = i
				if not (old[1] as PackedVector3Array).is_empty():
					most = rad_to_deg(most)
					hards.append(most)
					starts.append(over.distance_to(old[3]) * 100.0)
					if most > SUDDEN and int(stood[who]) > 2:
						sudden += 1
						after[b.act] = int(after.get(b.act, 0)) + 1
						var called: String = b.bones.get_bone_name(b.turn_of[which][1]) if which < b.turn_of.size() else "whole body"
						joints[b.kind + " " + called] = int(joints.get(b.kind + " " + called, 0)) + 1
			past[who] = [turns, speeds, b.node.position, over, feet]
	hards.sort()
	starts.sort()
	lands.sort()
	paces.sort()
	aways.sort()
	misses.sort()
	var drag: float = 0.0
	for d: float in drags:
		drag += d / drags.size()
	print("PLACE off by %.2f / %.2f / %.2f m" % [at(aways, 0.5), at(aways, 0.99), at(aways, 1.0)])
	print("PACE %.2f %.2f %.2f %.2f" % [at(paces, 0.1), at(paces, 0.5), at(paces, 0.9), at(paces, 1.0)])
	var body_seconds: float = maxf(DT, drawn * DT)
	var out: Dictionary = {"blows": misses.size(), "slides": slides, "drag": drag, "miss": at(misses, 0.5), "miss_worst": at(misses, 0.9), "away": at(aways, 0.99), "sudden": sudden / body_seconds, "mid": at(hards, 0.5), "p99": at(hards, 0.99), "worst": at(hards, 1.0), "start": at(starts, 0.5), "start_worst": at(starts, 0.99),
		"land": at(lands, 0.5), "bodies": drawn / maxi(1, frames), "cost": cost / maxi(1, frames), "after": after}
	view.free()
	eye.free()
	over_it.free()
	game.session = null
	Motion.on = true
	return out


static func at(sorted: Array[float], part: float) -> float:
	return sorted[int((sorted.size() - 1) * part)] if not sorted.is_empty() else 0.0


## How far somebody's weapon is from the middle line of somebody else, as the camera sees them: bodies are leaned towards it, so a blade that
## points at us looks much shorter than one that goes across. Centimetres beside each other on the screen; 0 when the one crosses the other.
static func miss(people: LiveFigures, by: int, whom: int) -> float:
	var a: LiveFigures.Body = people._bodies.get(by)
	var t: LiveFigures.Body = people._bodies.get(whom)
	if a == null or t == null or a.hand < 0 or not a.tip.is_finite() or not LiveFigures.STRIKES.has(a.act):
		return INF
	var hand: Transform3D = a.node.transform * people._between(a) * a.bones.get_bone_global_pose(a.hand)
	var tall: float = LiveFigures._kind(t.kind).tall
	var near: PackedVector2Array = Geometry2D.get_closest_points_between_segments(seen(hand.origin), seen(hand * a.tip), seen(t.node.transform * Vector3(0, 0.1, 0)), seen(t.node.transform * Vector3(0, tall * 0.95, 0)))
	return near[0].distance_to(near[1]) * 100.0


## A place in the world as the fight camera has it, in metres across and up the picture.
static func seen(p: Vector3) -> Vector2:
	var a: float = deg_to_rad(MasterCamera.PITCH)
	return Vector2(p.x, p.y * cos(a) - p.z * sin(a))
