class_name ArenaView extends Node3D
## Draws a CombatSimulator. It reads positions and events and never changes the fight.

const STEP: float = CombatSimulator.DT

var sim: CombatSimulator
var people: ModularSpriteAssembler
var bosses: ModularSpriteAssembler
var marks: GroundMarks
var sparks: Sparks
var overlay: TacticalSwipeOverlay
var camera: MasterCamera
var follow: bool = true
var pan_offset: Vector3 = Vector3.ZERO

var _flash: Dictionary = {}         # uid -> seconds of white left
var _shown: Dictionary = {}         # uid -> smoothed Vector3
var _since_tick: float = 0.0
var _fade: Dictionary = {}          # uid -> 0..1 for leaving through the portal
var _flares: Array[Dictionary] = []
var _env: Environment


func _ready() -> void:
	marks = GroundMarks.new()
	add_child(marks)
	people = ModularSpriteAssembler.new()
	add_child(people)
	people.fit_to_pitch(MasterCamera.PITCH)
	bosses = ModularSpriteAssembler.new()
	bosses.sheet = "boss"
	add_child(bosses)
	bosses.fit_to_pitch(MasterCamera.PITCH)
	sparks = Sparks.new()
	add_child(sparks)


func open(simulator: CombatSimulator, cam: MasterCamera, over: TacticalSwipeOverlay) -> void:
	sim = simulator
	camera = cam
	overlay = over
	_env = ArenaSet.build(self, sim.bp)
	# The lower fifth of the screen belongs to the squad cards, so the camera may look past the near edge
	camera.limits = Rect2(5, sim.bp.size.y * 0.5 - 2.2, sim.bp.size.x - 10, sim.bp.size.y * 0.5 + 2.6)
	camera.min_distance = 14.0
	camera.max_distance = 34.0
	# Close enough to read faces. A narrower screen steps back so the same width of field fits.
	var shape: Vector2 = get_viewport().get_visible_rect().size
	camera.goal_distance = (26.5 if sim.bp.mission_mode == "Boss" else 22.0) * clampf(1.62 / (shape.x / shape.y), 0.95, 1.25)
	_aim_camera()
	camera.snap()
	GameState.raid_ticked.connect(_on_tick)


func _exit_tree() -> void:
	if GameState.raid_ticked.is_connected(_on_tick):
		GameState.raid_ticked.disconnect(_on_tick)


static func to3(p: Vector2, y: float = 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


func _on_tick(s: CombatSimulator) -> void:
	if s != sim:
		return
	_since_tick = 0.0
	for e: Dictionary in s.events:
		_react(e)


func _react(e: Dictionary) -> void:
	var u: CombatUnit = sim.unit(int(e["uid"])) if e.has("uid") else null
	var at: Vector3 = to3(u.pos, 1.2) if u != null else Vector3.ZERO
	match e["t"]:
		"hit":
			_flash[u.uid] = 0.09
			sparks.burst(at, Color("ffe08a") if e["crit"] else Color("e8edf4"), 7 if e["crit"] else 3, 3.6, 0.35)
			overlay.number(at, str(e["amount"]), Color("ffd45e") if e["crit"] else Color("ffffff"), 1.35 if e["crit"] else 1.0)
			Sound.play("crit" if e["crit"] else "hit")
		"hurt":
			_flash[u.uid] = 0.09
			sparks.burst(at, Color("d8364f"), 4, 3.0, 0.4)
			overlay.number(at, str(e["amount"]), Color("ff6b81"), 1.0)
			Sound.play("hurt")
		"block":
			sparks.burst(at, Color("cfe3f5"), 5, 4.0, 0.25)
			overlay.number(at, "block", Color("9fc3dd"), 0.8)
			Sound.play("block")
		"dodge":
			overlay.number(at, "miss", Color("9fb0c3"), 0.8)
		"guard":
			sparks.burst(at, Color("c89b6a"), 3, 3.0, 0.3)
			Sound.play("block")
		"guard_break":
			sparks.burst(at, Color("a87346"), 30, 6.0, 0.9)
			overlay.banner("The gate shield breaks", "good")
			camera.shake = 0.6
			Sound.play("slam")
		"die":
			sparks.burst(to3(u.pos, 0.5), Color("6d8a3c") if not u.boss else Color("cf7a45"), 14 if not u.boss else 50, 3.4, 0.6)
			if u.boss:
				overlay.banner("%s is down" % u.label, "good")
				camera.shake = 0.9
		"hero_die":
			overlay.banner("%s is gone" % u.label, "bad")
			camera.shake = 0.5
			Sound.play("death")
		"refuse":
			Sound.play("refuse")
		"panic":
			Sound.play("refuse")
		"heal":
			overlay.number(at, "+", Color("93e06a"), 1.2)
		"burst":
			sparks.burst(to3(e["at"], 0.4), Color("ff9a3d"), 16, 4.6, 0.45, 4.0, 1.3)
			sparks.burst(to3(e["at"], 0.4), Color("ffd98a"), 7, 3.0, 0.3, 2.0)
			Sound.play("burst")
		"shoot":
			Sound.play("cast" if e["kind"] == "magic" else "shoot")
		"impact":
			sparks.burst(to3(e["at"], 0.2), Color("8a7258"), 34, 6.0, 0.7, 11.0, 1.4)
			camera.shake = 0.75
			Sound.play("slam")
		"roar", "phase":
			camera.shake = 0.8
			if e["t"] == "phase":
				overlay.banner("%s has stopped being careful" % u.label, "bad")
			Sound.play("roar")
		"flare":
			_flares.append({"at": to3(e["at"]), "t": InterferenceController.FLARE_TIME})
			sparks.burst(to3(e["at"], 0.3), Color("fbbf24"), 40, 6.5, 1.0, 5.0)
			Sound.play("flare")
		"awaken", "fusion":
			sparks.burst(at, Color("fbbf24"), 46, 5.0, 1.1, 1.0)
			overlay.banner("%s: %s" % [u.label, e["name"]], "star")
			Sound.play("fusion")
		"shatter":
			sparks.burst(at, Color("b9c4cf"), 18, 5.0, 0.7)
			overlay.banner("%s's weapon shatters" % u.label, "bad")
			Sound.play("block")
		"ambush":
			overlay.banner("Behind them", "bad")
			camera.shake = 0.4
			Sound.play("ambush")
		"overrun":
			overlay.banner("Reinforcements. Get them out", "bad")
		"portal":
			overlay.banner("Four seconds", "portal")
			Sound.play("portal")
		"escape":
			_fade[u.uid] = 0.0
			sparks.burst(at, Color("34d399"), 14, 3.0, 0.6, 0.0)


func _aim_camera() -> void:
	var squad: Array[CombatUnit] = sim.living(0)
	if squad.is_empty():
		return
	var mid: Vector2 = Vector2.ZERO
	for u: CombatUnit in squad:
		mid += u.pos / squad.size()
	var foes: Array[CombatUnit] = sim.living(1)
	if not foes.is_empty():
		var f: Vector2 = Vector2.ZERO
		for m: CombatUnit in foes:
			f += m.pos / foes.size()
		mid = mid.lerp(f, 0.38) if mid.distance_to(f) < 16.0 else mid + (f - mid).normalized() * 4.5
	else:
		mid.x += 2.0
	var p: Vector3 = to3(mid) + pan_offset + Vector3(0, 0, 1.1)
	p.x = clampf(p.x, camera.limits.position.x, camera.limits.end.x)
	p.z = clampf(p.z, camera.limits.position.y, camera.limits.end.y)
	camera.goal_focus = p


func shown_position(uid: int) -> Vector3:
	return _shown.get(uid, Vector3.ZERO)


func _process(delta: float) -> void:
	if sim == null:
		return
	if follow and sim.outcome == "":
		_aim_camera()
	_since_tick += delta
	# The haze starts behind the field at any zoom
	_env.fog_depth_begin = camera.distance + 8.0
	_env.fog_depth_end = camera.distance + 25.0
	var blend: float = clampf(_since_tick / STEP, 0.0, 1.0)
	marks.begin()
	people.begin()
	bosses.begin()
	for f: Dictionary in _flares.duplicate():
		f["t"] = float(f["t"]) - delta * (InterferenceController.SLOWMO_SCALE if sim.ctl.slowmo else 1.0)
		if float(f["t"]) <= 0.0:
			_flares.erase(f)
		else:
			marks.disc(f["at"], InterferenceController.FLARE_RADIUS, Color("fbbf24", minf(1.0, float(f["t"]))), 3)
	if sim.ctl.portal_left > 0.0:
		marks.disc(to3(sim.ctl.portal), 1.25, Color("34d399"), 4)
	for t: Dictionary in sim.telegraphs:
		var fill: float = 1.0 - float(t["left"]) / float(t["total"])
		if t["shape"] == "circle":
			marks.disc(to3(t["at"]), t["radius"], Color("f43f5e"), 1, fill)
		else:
			marks.bar(to3(t["at"]), t["dir"], t["length"], t["width"], Color("f43f5e"), fill)
	for d: Dictionary in sim.drops:
		if not d["taken"]:
			marks.disc(to3(d["at"]), 0.45, Color("fbbf24", 0.8), 3)
	for u: CombatUnit in sim.units:
		_draw_unit(u, blend, delta)
	var shots: Array[Dictionary] = []
	for s: Dictionary in sim.shots:
		var target: CombatUnit = sim.unit(s["to"])
		var v: Vector2 = (target.pos - (s["at"] as Vector2)).normalized()
		shots.append({"at": to3((s["at"] as Vector2) + v * float(s["speed"]) * STEP * blend, 1.25), "dir": to3(v), "bolt": s["kind"] == "bolt"})
	sparks.draw(delta, shots)
	marks.finish()
	people.finish()
	bosses.finish()


func _draw_unit(u: CombatUnit, blend: float, delta: float) -> void:
	if u.gone:
		_fade[u.uid] = float(_fade.get(u.uid, 1.0)) + delta * 2.5
		if float(_fade[u.uid]) >= 1.0:
			return
	if u.dead and u.team == 1 and not u.boss and u.state_time > 2.2:
		return
	var p: Vector3 = to3(u.last_pos.lerp(u.pos, blend) if u.active() else u.pos)
	_shown[u.uid] = p
	_flash[u.uid] = maxf(0.0, float(_flash.get(u.uid, 0.0)) - delta)
	var white: float = 0.85 if float(_flash[u.uid]) > 0.0 else 0.0
	var fade: float = float(_fade.get(u.uid, 0.0)) if u.gone else clampf((u.state_time - 1.2), 0.0, 1.0) if u.dead and u.team == 1 and not u.boss else 0.0
	if not u.dead:
		marks.shadow(p, 0.44 if not u.boss else 1.0)
	var glow: float = 0.0
	if u.flare > 0.0:
		glow = 0.35
	if u.panic > 0.0:
		p.x += sin(Time.get_ticks_msec() * 0.06) * 0.04
	var t: float = u.state_time + (_since_tick if not u.dead else 0.0)
	if u.team == 0:
		people.add(ModularSpriteAssembler.hero_layers(u.hero.visual, u.hero.star_rank, u.hero.engraving_awake, u.hero.weapon_broken()),
			Palettes.hero_row(u.hero.visual), p, u.state, t, u.facing, white, fade, glow)
	elif u.boss:
		var layers: Array[String] = ["body_chief", "head_chief"]
		if u.guard > 0.0:
			layers.append("off_door")
		layers.append("main_cleaver")
		bosses.add(layers, Palettes.row_for("chieftain"), p, u.state, t, u.facing, white, fade, 0.3 if u.enraged else 0.0)
	else:
		var parts: Array[String] = []
		parts.assign(MonsterFactory.row(u.kind)["layers"])
		people.add(parts, Palettes.row_for(u.kind), p, u.state, t, u.facing, white, fade, 0.0)
