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
	_build_ground(sim.bp)
	camera.limits = Rect2(4, 3, sim.bp.size.x - 8, sim.bp.size.y - 5)
	camera.min_distance = 15.0
	camera.max_distance = 34.0
	camera.goal_distance = 27.0 if sim.bp.mission_mode == "Boss" else 24.5
	_aim_camera()
	camera.snap()
	GameState.raid_ticked.connect(_on_tick)


func _exit_tree() -> void:
	if GameState.raid_ticked.is_connected(_on_tick):
		GameState.raid_ticked.disconnect(_on_tick)


static func to3(p: Vector2, y: float = 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


func _build_ground(bp: FloorBlueprint) -> void:
	var k: BlockKit = BlockKit.new()
	var rng: DeterministicStream = DeterministicStream.new(bp.floor_number * 77)
	var w: float = bp.size.x
	var d: float = bp.size.y
	var boss: bool = bp.mission_mode == "Boss"
	k.floor_rect(Rect2(-40, -30, w + 80, d + 60), -0.02, "grass", 0.70)
	k.floor_rect(Rect2(-1.0, -1.0, w + 2, d + 2), 0.0, "dirt")
	if boss:
		k.patch(Vector2(w / 2.0 + 2.0, d / 2.0), 6.6, 0.012, "mud", 5, 1.2)
		for i: int in 22:
			k.box(Vector3(rng.range_f(2, w - 2), 0.01, rng.range_f(1, d - 1)), Vector3(0.34, 0.07, 0.09), "bone")
	else:
		k.floor_rect(Rect2(-1.0, d / 2.0 - 1.5, w + 2, 3.0), 0.01, "path", 0.97)
	for i: int in 9:
		k.patch(Vector2(rng.range_f(0, w), rng.pick([rng.range_f(-0.5, 2.0), rng.range_f(d - 2.0, d + 0.5)])), rng.range_f(0.7, 1.7), 0.014 + i * 0.001, "grass", 60 + i)
	for i: int in bp.mud.size():
		var m: Vector3 = bp.mud[i]
		k.patch(Vector2(m.x, m.y), m.z * 1.04, 0.03, "mud", 90 + i, 0.92)
		k.patch(Vector2(m.x + 0.3, m.y - 0.2), m.z * 0.4, 0.035, "water", 95 + i, 0.8)
	# The edge of the field
	k.palisade(Vector3(-1.0, 0, -1.1), w + 2.0, 2.1 if not boss else 2.8)
	for x: float in [2.0, w * 0.5, w - 2.5]:
		k.drum(Vector3(x, 0, -1.6), 0.24, 0.2, 3.2, "logs", "planks", 6)
		k.box(Vector3(x, 2.2, -1.32), Vector3(0.8, 1.2, 0.05), "canvas_red")
	for w_row: Dictionary in bp.walls:
		var x: float = w_row["x"]
		k.at(Vector3(x, 0, float(w_row["gap_from"])), 90).palisade(Vector3.ZERO, float(w_row["gap_from"]) + 1.0, 1.7)
		k.at(Vector3(x, 0, d + 1.0), 90).palisade(Vector3.ZERO, d + 1.0 - float(w_row["gap_to"]), 1.7)
		k.at(Vector3.ZERO)
		for z: float in [w_row["gap_from"], w_row["gap_to"]]:
			k.drum(Vector3(x, 0, z), 0.32, 0.28, 2.5, "logs", "planks", 7)
			k.box(Vector3(x, 2.5, z), Vector3(0.34, 0.34, 0.34), "bone")
	# Camp clutter along the far side, out of the way
	for i: int in int(w / 4.5):
		var x: float = 2.6 + i * 4.5 + rng.range_f(-0.8, 0.8)
		match rng.range_i(0, 3):
			0:
				k.tent(Vector3(x, 0, -3.4), 2.6, 2.2, 1.9, "canvas" if i % 2 == 0 else "canvas_red")
			1:
				k.box(Vector3(x, 0, -2.6), Vector3(0.9, 0.8, 0.8), "planks")
				k.box(Vector3(x + 0.7, 0, -2.4), Vector3(0.6, 0.5, 0.6), "planks")
			2:
				k.drum(Vector3(x, 0, -2.6), 0.4, 0.4, 0.9, "logs", "planks", 8)
			_:
				k.rock(Vector3(x, 0, -2.8), 0.8, i)
	for i: int in 34:
		var p: Vector2 = Vector2(rng.range_f(-14, w + 14), rng.range_f(-16, d + 9))
		if p.y < -4.8 or p.x < -3.0 or p.x > w + 3.0:
			k.pine(Vector3(p.x, 0, p.y), rng.range_f(3.0, 5.0))
	for i: int in 10:
		k.rock(Vector3(rng.range_f(-2, w + 2), 0, d + rng.range_f(1.6, 3.0)), rng.range_f(0.25, 0.6), 20 + i)
	# Where they came in
	k.drum(Vector3(0.9, 0, d / 2.0), 1.5, 1.45, 0.05, "wall", "flag", 12)
	k.seal(Vector3(0.9, 0.056, d / 2.0), 1.0, "rune", 0.6)
	add_child(k.node())
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, 38, 0) if not boss else Vector3(-36, -48, 0)
	sun.light_color = Color("ffe9c9") if not boss else Color("ffb48a")
	sun.light_energy = 1.15 if not boss else 0.95
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.7
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("6f7f78") if not boss else Color("4c3b45")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a9b8c4") if not boss else Color("8d86a8")
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = env.background_color
	env.fog_depth_begin = 32.0
	env.fog_depth_end = 58.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)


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
			Sound.play("chime")
		"shatter":
			sparks.burst(at, Color("b9c4cf"), 18, 5.0, 0.7)
			overlay.banner("%s's weapon shatters" % u.label, "bad")
			Sound.play("block")
		"ambush":
			overlay.banner("Behind them", "bad")
			camera.shake = 0.4
			Sound.play("roar")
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
	var p: Vector3 = to3(mid) + pan_offset + Vector3(0, 0, 0.9)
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
	if u.dead and u.team == 1 and u.state_time > 2.2:
		return
	var p: Vector3 = to3(u.last_pos.lerp(u.pos, blend) if u.active() else u.pos)
	_shown[u.uid] = p
	_flash[u.uid] = maxf(0.0, float(_flash.get(u.uid, 0.0)) - delta)
	var white: float = 0.85 if float(_flash[u.uid]) > 0.0 else 0.0
	var fade: float = float(_fade.get(u.uid, 0.0)) if u.gone else clampf((u.state_time - 1.2), 0.0, 1.0) if u.dead and u.team == 1 else 0.0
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
