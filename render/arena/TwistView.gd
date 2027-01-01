class_name TwistView extends Node3D
## What a floor problem looks like, see Twists: the bell, the lamp and its circle, planks over a gap, water that climbs, a door, a plate, a chest
## between two people. Draws only, and only what somebody has seen. ArenaView calls draw() once a frame, between marks.begin() and finish().

const INK: Color = Color("15131a")
const GOLD: Color = Color("fbbf24")
const LAMP: Color = Color("ffc063")
const GREEN: Color = Color("34d399")
const RED: Color = Color("f43f5e")

var arena: ArenaView
var sim: CombatSimulator
var _things: Dictionary = {}             # name -> node
var _lamp: OmniLight3D
var _was: Vector2
var _walks: float = 0.0
var _high: float = -1.0                  # how far the door has opened, 0 to 1
var _age: float = 0.0


func _init(a: ArenaView) -> void:
	arena = a
	sim = a.sim
	_was = sim.twist["at"]
	if Twists.has(sim, "lamp"):
		_lamp = OmniLight3D.new()
		_lamp.light_color = LAMP
		_lamp.omni_range = float(Twists.row(sim)["reach"]) * 1.5
		_lamp.light_energy = 3.2
		_lamp.omni_attenuation = 0.8
		add_child(_lamp)
		for l: Node in a.get_children():     # the night is darker here than anywhere else
			if l is DirectionalLight3D:
				(l as DirectionalLight3D).light_energy *= 0.5
		a.place.env.ambient_light_energy *= 0.6


## A thing of wood or iron that stands in the land, built when it is first needed.
func _thing(key: String, kind: String, size: float, at: Vector2, lift: float = 0.0) -> Node3D:
	if not _things.has(key):
		var kit: ArenaKit = ArenaKit.new()
		match kind:
			"planks":
				_planks(kit, size)
			"plate":
				kit.drum(Vector3.ZERO, size, size * 0.94, 0.10, "stone_dark", "wall_top", 12).drum(Vector3(0, 0.10, 0), size * 0.72, size * 0.68, 0.07, "iron", "", 12)
			"lantern":
				kit.drum(Vector3.ZERO, 0.13, 0.11, 0.06, "iron", "", 7).drum(Vector3(0, 0.06, 0), 0.10, 0.10, 0.20, "flame", "", 7, 1.0).drum(Vector3(0, 0.26, 0), 0.14, 0.03, 0.12, "iron", "", 7)
			_:
				ArenaThings.build(kit, kind, size)
		var n: MeshInstance3D = kit.node()
		n.material_override = arena.place.prop_material()
		add_child(n)
		_things[key] = n
	var node: Node3D = _things[key]
	node.position = ArenaView.to3(at, lift)
	node.visible = arena.place.unseen == null or arena.place.unseen.at(at) > 0.4
	return node


## Two beams and boards across them, along x.
static func _planks(k: ArenaKit, r: float) -> void:
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0, 0.0, s * 0.85), Vector3(r * 2.3, 0.16, 0.16), "logs_old")
		for x: float in [-r, r]:
			k.drum(Vector3(x, 0, s * 1.05), 0.10, 0.08, 0.95, "logs", "", 6)
		k.box(Vector3(0, 0.78, s * 1.05), Vector3(r * 2.0, 0.05, 0.05), "linen")
	var n: int = ceili(r * 2.2 / 0.42)
	for i: int in n:
		var x: float = -r * 1.1 + (i + 0.5) * r * 2.2 / n
		k.at(Vector3(x, 0.14, 0), 4.0 * sin(i * 2.3)).box(Vector3.ZERO, Vector3(r * 2.2 / n - 0.05, 0.08, 2.0 - 0.12 * (i % 3)), "planks" if i % 3 != 1 else "planks_old").at(Vector3.ZERO)


func draw(delta: float) -> void:
	_age += delta
	if sim.twist.is_empty():
		return
	var q: Dictionary = sim.twist
	var at: Vector2 = q["at"]
	var here: Vector3 = ArenaView.to3(at)
	var on: bool = q["state"] == Twists.ON
	var seen: bool = arena.place.unseen == null or arena.place.unseen.at(at) > 0.4
	match q["kind"]:
		"bell":
			var b: Node3D = _thing("bell", "bell", 1.0, at)
			b.rotation.z = move_toward(b.rotation.z, 0.0, delta * 0.5)
			if on and seen:                  # how long until he strikes again
				var full: float = float(Twists.row(sim)["every"])
				arena.marks.disc(here, 1.7, Color(RED, 0.75), 1, 1.0 - clampf(float(q["t"]) / full, 0.0, 1.0))
		"lamp":
			var who: CombatUnit = Twists.bearer(sim)
			var p: Vector3 = arena.shown_position(who.uid) if who != null and who.active() else here
			var hand: Vector3 = p + (Vector3(who.facing.x * 0.42, 0.95, 0.32) if who != null else Vector3(0, 0.05, 0))
			var l: Node3D = _thing("lantern", "lantern", 1.0, at)
			l.position = hand
			l.visible = true
			_lamp.position = p + Vector3(0, 2.2, 0.8)
			_lamp.light_energy = 1.5 + 0.25 * sin(_age * 9.0) + 0.15 * sin(_age * 23.0)
			arena.marks.disc(p, float(Twists.row(sim)["reach"]), Color(LAMP, 0.55), 3)
			arena.fx.hold(Fx.GLOW, hand + Vector3(0, 0.15, 0.1), Vector2.ONE * 2.2, Color(LAMP, 0.6), 0.0)
			arena.fx.hold(Fx.GLOW, p + Vector3(0, 0.1, 0), Vector2.ONE * float(Twists.row(sim)["reach"]) * 2.0, Color(LAMP, 0.22), 0.0, 0.0, "flat")
		"bridge":
			_gap(here, float(Twists.row(sim)["radius"]), seen, at)
			var n: Node3D = _thing("planks", "planks", float(Twists.row(sim)["radius"]), at)
			n.visible = n.visible and q["state"] != Twists.DONE
			n.rotation.y = -_along(at).angle()
			if on and float(q["t"]) > 0.0:
				n.position.y += 0.03 * sin(_age * 60.0)
				arena.marks.disc(here, float(Twists.row(sim)["radius"]), Color(RED, 0.8), 1, clampf(float(q["t"]) / float(Twists.row(sim)["creaks"]), 0.0, 1.0))
		"gives":
			var r: float = float(Twists.row(sim)["radius"])
			if q["state"] == Twists.DONE:
				_gap(here, r, seen, at)
			elif on and seen:                # cracks, once somebody has felt it
				for i: int in 7:
					arena.marks.bar(here, Vector2.from_angle(i * 0.9 + 0.2), r * (0.55 + 0.4 * absf(sin(i * 2.1))), 0.07, Color(INK, 0.75), 1.0)
				arena.marks.disc(here, r, Color(RED if float(q["t"]) > 0.0 else GOLD, 0.6), 3)
		"water":
			if arena.place.water != null:
				arena.place.water.position.y = lerpf(0.04, float(Twists.row(sim)["above"]), float(q["n"]))
		"plate":
			_door(q, delta)
			_thing("plate", "plate", 0.95, at)
			if on and seen:
				arena.marks.disc(here, 1.3, GREEN if Twists.open(sim) else GOLD, 3)
		"guide":
			if int(q["n"]) == 0:
				_thing("post", "post", 0.8, at + Vector2(0, -0.45))
			if seen and int(q["n"]) == 0 and float(q["t"]) > 0.0:
				arena.marks.disc(here, 0.9, GREEN, 1, clampf(float(q["t"]) / float(Twists.row(sim)["frees"]), 0.0, 1.0))
			if seen or int(q["n"]) == 1:
				_somebody(at, int(q["n"]) == 1, delta)
		"merchant":
			_thing("cart", "cart", 1.0, at + Vector2(0, -0.8))
			if seen:
				var wide: float = float(Twists.row(sim)["near"])
				arena.marks.disc(here, wide, Color(GOLD, 0.55), 3)
				arena.fx.hold(Fx.GLOW, here + Vector3(-0.9, 1.2, -0.3), Vector2.ONE * 3.0, Color(LAMP, 0.45), 0.0)
				_somebody(at + Vector2(0.9, -0.25), false, delta)
		"bare":
			if on:
				_thing("crate", "crate", 0.8, at)
				if seen:
					arena.marks.disc(here, 1.3, GOLD, 3)
		"two":
			for i: int in 2:
				_fire(q, i)
		"heavy":
			var c: Node3D = _thing("box", "crate", 0.9, at, 0.42 if int(q["n"]) == 1 and on else 0.0)
			if on and c.visible and int(q["n"]) == 0:
				arena.marks.disc(here, 1.2, GOLD, 3)
			if on:
				arena.marks.disc(ArenaView.to3(sim.bp.objective_point()), 2.0, Color(GREEN, 0.5), 3)
		"runner":
			var m: CombatUnit = sim.unit(int(q["uid"]))
			if on and m != null and m.active():
				_over_head(m, GOLD)
		"watcher":
			var m: CombatUnit = sim.unit(int(q["uid"]))
			if on and m != null and m.active():
				_eyes(m, int(q["n"]))
		"asleep":
			for m: CombatUnit in sim.in_it(1):
				if Twists.sleeps(m) and fmod(_age * 0.5 + m.uid * 0.37, 1.0) < 0.6:
					var k: float = fmod(_age * 0.5 + m.uid * 0.37, 1.0) / 0.6
					arena.fx.hold(Fx.SPARK, arena.shown_position(m.uid) + Vector3(0.25 + 0.3 * k, 1.3 + 0.9 * k, 0.1), Vector2.ONE * (0.25 + 0.25 * k), Color("cbd5e1", 0.9 * (1.0 - k)), 0.3)
		"wind":
			if Twists.blows(sim) and fmod(_age, 0.07) < delta:
				var mid: Vector2 = Explore.middle(sim) + Vector2(fmod(_age * 37.0, 18.0) - 9.0, fmod(_age * 23.0, 12.0) - 6.0)
				arena.fx.play(Fx.SMOKE, ArenaView.to3(mid, 0.5 + fmod(_age * 11.0, 1.4)), Vector2(1.6, 0.22), Color("e8ecf0", 0.5), 0.55, 0.0, "face", 0.0, Vector3(9.0, 0.0, 1.0), 0.4)


func strikes() -> void:
	if _things.has("bell"):
		(_things["bell"] as Node3D).rotation.z = 0.22


## Which way the way leads there.
func _along(at: Vector2) -> Vector2:
	if not _things.has("dir"):
		var to: Vector2 = sim.bp.land.next(at, sim.bp.objective_point()) - at
		var from: Vector2 = at - sim.bp.land.next(at, sim.bp.spawn_point())
		_things["dir"] = (to.normalized() + from.normalized()).normalized() if to.length() > 0.01 and from.length() > 0.01 else Vector2.RIGHT
	return _things["dir"]


func _gap(_here: Vector3, r: float, seen: bool, at: Vector2) -> void:
	for shade: int in 2:
		var key: String = "gap%d" % shade
		if not _things.has(key):
			var flat: CylinderMesh = CylinderMesh.new()
			flat.top_radius = 1.0
			flat.bottom_radius = 1.0
			flat.height = 0.01
			flat.radial_segments = 11            # broken, not drawn with a compass
			var m: StandardMaterial3D = StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color("2b221e") if shade == 0 else Color("08060c")
			var n: MeshInstance3D = MeshInstance3D.new()
			n.mesh = flat
			n.material_override = m
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.position = ArenaView.to3(at, 0.05 + 0.02 * shade)
			n.rotation.y = -_along(at).angle()
			n.scale = Vector3(r * 0.85, 1.0, 4.2) if Twists.has(sim, "bridge") else Vector3(r, 1.0, r * 0.92)
			n.scale *= Vector3(1.0 - 0.14 * shade, 1.0, 1.0 - 0.07 * shade)
			add_child(n)
			_things[key] = n
		(_things[key] as Node3D).visible = seen


func _door(q: Dictionary, delta: float) -> void:
	var at: Vector2 = q["two"]
	var open: bool = Twists.open(sim)
	_high = move_toward(maxf(0.0, _high), 1.0 if open else 0.0, delta * 1.6)
	var d: Node3D = _thing("door", "gate", 1.5, at)
	d.position.y -= 2.45 * _high
	if arena.place.unseen != null and arena.place.unseen.at(at) < 0.4:
		return
	if q["state"] != Twists.DONE:            # it closes everything round the goal, not only the way through it
		var mid: Vector3 = ArenaView.to3(sim.bp.objective_point())
		arena.marks.disc(mid, at.distance_to(sim.bp.objective_point()) - 0.8, Color(GREEN if open else RED, 0.55), 3)


func _fire(q: Dictionary, i: int) -> void:
	var at: Vector2 = q["at"] if i == 0 else q["two"]
	var n: Node3D = _thing("fire%d" % i, "campfire", 0.8, at)
	var left: float = float(q["late"][i]) if (q["late"] as Array).size() == 2 else 1.0
	if not n.visible or left <= 0.0:
		return
	var full: float = float(Twists.row(sim)["holds"])
	var big: float = 0.45 + 0.55 * left / full
	for k: int in 3:
		arena.fx.hold(Fx.FLAME, ArenaView.to3(at, 1.0 * big) + Vector3((k - 1) * 0.35, 0, 0.1), Vector2(1.5, 2.6 - 0.5 * absf(k - 1)) * big, Color("2f62c8"), fmod(_age * 0.9 + k * 0.37, 1.0), 0.0, "up")
	arena.fx.hold(Fx.GLOW, ArenaView.to3(at, 0.8), Vector2.ONE * 4.5 * big, Color("3a6fd8", 0.2), 0.0)
	arena.marks.disc(ArenaView.to3(at), 1.9, GOLD if left >= full else GREEN, 1 if left < full else 3, 1.0 - left / full)


func _over_head(m: CombatUnit, tone: Color) -> void:
	var p: Vector3 = arena.shown_position(m.uid) + Vector3(0, 2.3 + 0.08 * sin(_age * 4.0), 0)
	arena.fx.hold(Fx.SPARK, p, Vector2.ONE * 0.9, tone, fmod(_age * 0.7, 1.0))
	arena.marks.disc(arena.shown_position(m.uid), 0.85, Color(tone, 0.9), 3)


## Where he looks. Gold the first time, red after that.
func _eyes(m: CombatUnit, times: int) -> void:
	var p: Vector3 = arena.shown_position(m.uid)
	var far: float = float(Twists.row(sim)["eyes"])
	for s: float in [-0.62, -0.31, 0.0, 0.31, 0.62]:
		arena.marks.bar(p, m.facing.rotated(s), far, 0.10 if absf(s) > 0.5 else 0.05, Color(GOLD if times == 0 else RED, 0.65 if absf(s) > 0.5 else 0.3), 1.0)


## Somebody who does not fight: the one from the post, or the merchant.
func _somebody(at: Vector2, free: bool, delta: float) -> void:
	var visual: Dictionary = _look()
	var moved: Vector2 = at - _was
	_was = at
	_walks = 0.15 if moved.length() > 0.001 else maxf(0.0, _walks - delta)
	var p: Vector3 = ArenaView.to3(at)
	arena.marks.shadow(p, 0.5)
	arena.marks.disc(p, 0.62, Color(GREEN if free else GOLD, 0.7), 5)
	var layers: Array[String] = ModularSpriteAssembler.hero_layers(visual, 1, false, true).filter(func(l: String) -> bool: return not l.begins_with("main_") and not l.begins_with("off_"))
	arena.people.add("twist", layers, Palettes.hero_row(visual), p, "walk" if free and _walks > 0.0 else "idle", _age,
		moved.normalized() if moved.length() > 0.001 else Vector2(0.3, 1.0).normalized(), delta, 0.0, 0.0, 0.0, 1.0, {"mood": "worried" if Twists.has(sim, "guide") else "calm", "cut": LiveFigures.cut_of(visual)})


func _look() -> Dictionary:
	if not _things.has("visual"):
		var rng: DeterministicStream = DeterministicStream.derive(GameState.session.root if GameState.session != null else 1, "TWIST", 1000 + sim.bp.floor_number)
		_things["visual"] = MoebiusSummoner.captive(rng, GameState.session.atlas, 90 + sim.bp.floor_number, {}).visual if GameState.session != null else sim.units[0].hero.visual
	return _things["visual"]
