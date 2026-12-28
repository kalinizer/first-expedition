class_name ArenaView extends Node3D
## Draws a CombatSimulator. It reads positions and events and never changes the fight.

const STEP: float = CombatSimulator.DT
const CHEST: float = 1.15
const SCREEN_TOP: float = 78.0           # what the interface leaves free of a 720 pixel tall screen
const SCREEN_TOP_BOSS: float = 128.0     # his bar takes more
const SCREEN_BOTTOM: float = 528.0
const TALL: float = 2.75                 # how high a person reaches on screen, name included, in metres across the view
const TALL_BOSS: float = 4.7
const TEAM: Color = Color("5fd0ff")
const LEAD: Color = Color("ffc94d")
const WOOD: Array[Color] = [Color("8a6442"), Color("6c4c30"), Color("a87346"), Color("4b3423")]
const EARTH: Array[Color] = [Color("6b5442"), Color("4f3f31"), Color("8a7258")]
const STEEL: Array[Color] = [Color("b9c4cf"), Color("7d8896"), Color("e6edf3")]

var sim: CombatSimulator
var people: ModularSpriteAssembler
var bosses: ModularSpriteAssembler
var marks: GroundMarks
var sparks: Sparks
var fx: Fx
var place: ArenaSet
var overlay: TacticalSwipeOverlay
var camera: MasterCamera
var follow: bool = true
var pan_offset: Vector3 = Vector3.ZERO

var _flash: Dictionary = {}         # uid -> seconds of white left
var _shown: Dictionary = {}         # uid -> smoothed Vector3
var _since_tick: float = 0.0
var _fade: Dictionary = {}          # uid -> 0..1 for leaving through the portal
var _flares: Array[Dictionary] = []
var _swung: Dictionary = {}         # uid -> true once the arc of the current swing is drawn
var _shove: Dictionary = {}         # uid -> how far a hit has knocked the picture sideways
var _hold: float = 0.0              # hit-stop: the picture stands still, the fight does not
var _zoom: float = 1.0              # what the player pinched, on top of the automatic framing
var _set_distance: float = 0.0
var _age: float = 0.0
var _scared: float = -1.0
var _behind: Dictionary = {}        # uid -> true while somebody stands in front of this person
var _aside: Dictionary = {}         # uid -> metres the picture steps sideways, see _spread
var _boss_thin: float = 0.0         # how far the boss has dimmed while he hides someone
var _breath: float = 0.0            # paces embers, dust and smoke
var _bolt_lamp: OmniLight3D
var _gate_lamp: OmniLight3D
var _built: Dictionary = {}         # structure id -> node
var _falling: Array[Dictionary] = []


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
	fx = Fx.new()
	add_child(fx)
	_bolt_lamp = _lamp(Color("ff8a3d"), 4.5, 2.6)
	_gate_lamp = _lamp(Color("34d399"), 7.0, 2.4)


func _lamp(color: Color, reach: float, energy: float) -> OmniLight3D:
	var l: OmniLight3D = OmniLight3D.new()
	l.light_color = color
	l.omni_range = reach
	l.light_energy = energy
	l.visible = false
	add_child(l)
	return l


func open(simulator: CombatSimulator, cam: MasterCamera, over: TacticalSwipeOverlay) -> void:
	sim = simulator
	camera = cam
	overlay = over
	place = ArenaSet.build(self, sim.bp, float(GameState.session.clock.hour_of_day()) if GameState.session != null else 12.0)
	for crowd: ModularSpriteAssembler in [people, bosses]:
		_cast_shadows(crowd)
	# The lower fifth of the screen belongs to the squad cards, so the camera may look past the near edge
	camera.limits = Rect2(4, sim.bp.size.y * 0.5 - 4.6, sim.bp.size.x - 8, sim.bp.size.y * 0.5 + 7.2)
	camera.min_distance = 13.0
	camera.max_distance = 36.0
	_aim_camera(0.0)
	camera.snap()
	for u: CombatUnit in sim.living(0):
		if sim.time < 0.2:
			fx.play(Fx.BEAM, to3(u.pos, 2.2), Vector2(1.1, 4.4), Color("6fd3ff"), 0.9, 0.0, "up", 0.0, Vector3.ZERO, 0.0, 0.10 * u.uid)
			fx.play(Fx.RING, to3(u.pos, 0.07), Vector2(2.4, 2.4), Color("6fd3ff"), 0.7, 0.0, "flat", 0.0, Vector3.ZERO, 0.0, 0.10 * u.uid)
	GameState.raid_ticked.connect(_on_tick)


## The crowd's own instances again, laid on the ground by another material: one more draw call and every
## swing and stagger has its shadow.
func _cast_shadows(crowd: ModularSpriteAssembler) -> void:
	var source: MultiMeshInstance3D = crowd.get_child(0)
	source.layers = 2
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://render/shaders/sprite_shadow.gdshader")
	m.set_shader_parameter("sprite_atlas", load("res://assets/%s.png" % crowd.sheet))
	m.set_shader_parameter("frame_table", ModularSpriteAssembler.frame_table(crowd.sheet))
	m.set_shader_parameter("cell_foot", Vector2(crowd.meta["cell"], crowd.meta["foot"]))
	m.set_shader_parameter("pixels_per_meter", float(crowd.meta.get("ppm", 28.0)))
	m.set_shader_parameter("one_byte", crowd.meta.has("ppm"))
	m.set_shader_parameter("lean", place.shadow_lean)
	m.render_priority = -1
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = source.multimesh
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _exit_tree() -> void:
	if GameState.raid_ticked.is_connected(_on_tick):
		GameState.raid_ticked.disconnect(_on_tick)


static func to3(p: Vector2, y: float = 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


## The angle on screen of a direction on the ground.
static func screen_angle(d: Vector2) -> float:
	return atan2(-d.y * sin(deg_to_rad(MasterCamera.PITCH)), d.x)


func _stop(seconds: float) -> void:
	if not sim.ctl.slowmo:
		_hold = maxf(_hold, seconds)


## Anime punctuation for the few blows that matter: lines rushing in from the edges, toward the place it happened.
func _speed_lines(at: Vector3, color: Color = Color("fff6e4"), life: float = 0.24, strength: float = 0.5) -> void:
	var eye: Vector3 = camera.global_position
	var shape: Vector2 = get_viewport().get_visible_rect().size
	var near: float = 5.0            # close to the lens, or the ground would cut the card in half
	var wide: float = 2.0 * near * tan(deg_to_rad(camera.fov / 2.0)) * shape.x / shape.y
	fx.play(Fx.LINES, eye + (at - eye).normalized() * near, Vector2.ONE * wide * 2.4, Color(color, strength), life)


func _startle() -> void:
	if _scared < 0.0:
		_scared = 0.0


func _on_tick(s: CombatSimulator) -> void:
	if s != sim:
		return
	_since_tick = 0.0
	for e: Dictionary in s.events:
		_react(e)


func _dust(at: Vector2, n: int, size: float, reach: float, color: Color = Color("9a8468")) -> void:
	n = Quality.some(n)
	for i: int in n:
		var a: float = TAU * i / n + randf() * 0.6
		var d: Vector3 = Vector3(cos(a), 0, sin(a))
		fx.play(Fx.SMOKE, to3(at, 0.22) + d * reach * 0.8, Vector2.ONE * size * randf_range(0.6, 1.0), color, randf_range(0.35, 0.6), 1.0, "face", 0.0,
			d * reach * 1.7 + Vector3(0, 0.35, 0), 0.5)


func _react(e: Dictionary) -> void:
	var u: CombatUnit = sim.unit(int(e["uid"])) if e.has("uid") else null
	var at: Vector3 = to3(u.pos, CHEST if not u.boss else 1.9) if u != null else Vector3.ZERO
	match e["t"]:
		"hit":
			_flash[u.uid] = 0.09
			var by: CombatUnit = sim.unit(int(e["by"]))
			var from: Vector2 = (u.pos - by.pos).normalized() if by != null else Vector2.RIGHT
			_shove[u.uid] = from * (0.05 if u.boss else 0.16)
			var where: Vector3 = at - to3(from) * u.radius + Vector3(0, 0, 0.15)
			var crit: bool = e["crit"]
			fx.play(Fx.SPARK, where, Vector2.ONE * (1.9 if crit else 1.25), Color("ffab2e") if crit else Color("ffd98a"), 0.22 if crit else 0.14)
			sparks.burst(where, Color("ffe08a") if crit else Color("e8edf4"), Quality.some(9 if crit else 3), 4.6, 0.35)
			if crit:
				fx.play(Fx.CUT, at + Vector3(0, 0, 0.2), Vector2(4.4, 0.26), Color("ffb23e"), 0.24, 0.0, "face", screen_angle(from) + (0.5 if u.uid % 2 == 0 else -0.5))
				fx.light(where, Color("ffd070"), 3.5, 1.6, 0.16)
				camera.shake = maxf(camera.shake, 0.22)
				_stop(0.06)
			overlay.number(at, str(e["amount"]), Color("ffd45e") if e["crit"] else Color("ffffff"), 1.35 if e["crit"] else 1.0)
			Sound.play("crit" if e["crit"] else "hit")
		"hurt":
			_flash[u.uid] = 0.09
			_shove[u.uid] = -u.facing * 0.14
			sparks.burst(at, Color("d8364f"), 6, 3.4, 0.45)
			fx.play(Fx.SPARK, at + to3(u.facing) * 0.3 + Vector3(0, 0, 0.15), Vector2.ONE * 1.25, Color("ff4a62"), 0.16)
			overlay.number(at, str(e["amount"]), Color("ff6b81"), 1.0)
			Sound.play("hurt")
		"block":
			var front: Vector3 = at + to3(u.facing) * 0.45
			fx.play(Fx.ARC, front, Vector2.ONE * 1.7, Color("5cb8ff"), 0.18, 0.0, "face", screen_angle(u.facing))
			fx.play(Fx.SPARK, front + Vector3(0, 0, 0.15), Vector2.ONE * 1.3, Color("7cc8ff"), 0.14)
			sparks.burst(front, Color("ffe7b0"), 7, 5.0, 0.3)
			overlay.number(at, "block", Color("9fc3dd"), 0.8)
			Sound.play("block")
		"dodge":
			_dust(u.pos, 3, 0.5, 0.5)
			overlay.number(at, "miss", Color("9fb0c3"), 0.8)
		"guard":
			sparks.debris(at + to3(u.facing) * 0.7, WOOD, 3, 3.0, 1.2)
			Sound.play("block")
		"guard_break":
			sparks.debris(at + to3(u.facing) * 0.6, WOOD, 34, 7.0, 3.4, 0.8)
			fx.play(Fx.SPARK, at + Vector3(0, 0, 0.4), Vector2.ONE * 4.2, Color("ffb45e"), 0.26)
			_speed_lines(at)
			_dust(u.pos + u.facing, 9, 1.2, 1.8)
			if sim.boss_parts.is_empty():         # otherwise the part says so itself, a moment later
				overlay.banner("The gate shield breaks", "good")
			camera.shake = 0.7
			_stop(0.10)
			Sound.play("slam")
		"part_break":
			sparks.debris(at + Vector3(0, 0.6, 0), [Color("e4dabd"), Color("8f8468"), Color("7a2f38")] as Array[Color], 20, 6.5, 2.8, 0.5)
			fx.play(Fx.SPARK, at + Vector3(0, 0.5, 0.4), Vector2.ONE * 3.4, Color("ffb93e"), 0.26)
			_speed_lines(at)
			overlay.banner("%s broken" % str(e["name"]), "good")
			camera.shake = 0.6
			_stop(0.09)
			Sound.play("crit")
		"die":
			var tone: Color = Color("6d8a3c") if not u.boss else Color("cf7a45")
			sparks.burst(to3(u.pos, 0.5), tone, 14 if not u.boss else 60, 3.4, 0.6)
			_dust(u.pos, 5 if not u.boss else 14, 0.8 if not u.boss else 1.8, 0.9 if not u.boss else 2.6)
			if u.boss:
				_speed_lines(at, Color("fff6e4"), 0.5, 0.8)
				fx.play(Fx.RING, to3(u.pos, 0.08), Vector2.ONE * 11.0, Color("ffb054"), 0.9, 0.0, "flat")
				fx.light(at, Color("ffb060"), 10.0, 4.0, 0.9)
				overlay.banner("%s is down" % u.label, "good")
				camera.shake = 1.0
				_stop(0.22)
				_startle()
		"hero_die":
			fx.play(Fx.BEAM, to3(u.pos, 3.0), Vector2(1.2, 6.0), Color("c8d4ff"), 1.6, 0.0, "up")
			fx.play(Fx.RING, to3(u.pos, 0.08), Vector2.ONE * 4.0, Color("f43f5e"), 0.8, 0.0, "flat")
			_dust(u.pos, 6, 0.9, 0.9, Color("6a5a68"))
			overlay.banner("%s is gone" % u.label, "bad")
			camera.shake = 0.55
			_stop(0.12)
			_startle()
			Sound.play("death")
		"refuse":
			Sound.play("refuse")
		"panic":
			sparks.burst(at + Vector3(0, 0.8, 0), Color("a78bfa"), 6, 2.0, 0.5, 2.0)
			Sound.play("refuse")
		"heal":
			fx.play(Fx.SPARKLE, to3(u.pos, 1.2), Vector2(1.2, 2.4), Color("93e06a"), 0.9, 0.0, "up")
			fx.play(Fx.GLOW, at, Vector2.ONE * 2.4, Color("6fbf4a", 0.6), 0.6)
			overlay.number(at, "+", Color("93e06a"), 1.2)
		"burst":
			var r: float = float(e.get("radius", 1.3))
			fx.play(Fx.GLOW, to3(e["at"], 0.8), Vector2.ONE * r * 3.4, Color("ff7a2e", 0.8), 0.28)
			fx.play(Fx.RING, to3(e["at"], 0.08), Vector2.ONE * r * 2.4, Color("ff9a3d"), 0.34, 0.0, "flat")
			fx.play(Fx.SPARK, to3(e["at"], 0.9) + Vector3(0, 0, 0.3), Vector2.ONE * r * 2.2, Color("ff8a2a"), 0.20)
			for i: int in Quality.some(4):
				var out: float = randf_range(-1.0, 1.0)
				fx.play(Fx.SMOKE, to3(e["at"], 0.5) + Vector3(out * 0.8, 0, randf_range(-0.7, -0.1)), Vector2.ONE * randf_range(0.6, 1.0), Color("4a3a44"), randf_range(0.4, 0.7), 1.0,
					"face", 0.0, Vector3(out * 1.6, 1.4, 0), 0.6, 0.06)
			sparks.burst(to3(e["at"], 0.4), Color("ff9a3d"), Quality.some(16), 5.4, 0.5, 4.0, 1.2)
			sparks.burst(to3(e["at"], 0.4), Color("ffe2a0"), 8, 3.4, 0.35, 2.0)
			fx.light(to3(e["at"], 1.2), Color("ff8a3d"), 5.5, 2.4, 0.3)
			camera.shake = maxf(camera.shake, 0.28)
			Sound.play("burst")
		"shoot":
			if e["kind"] == "magic":
				fx.play(Fx.GLOW, at + to3(u.facing) * 0.5, Vector2.ONE * 1.6, Color("ff9a45"), 0.25)
			Sound.play("cast" if e["kind"] == "magic" else "shoot")
		"impact":
			var spot: Vector2 = e["at"]
			fx.play(Fx.CRACK, to3(spot, 0.055), Vector2.ONE * 5.4, Color("1c1413"), 3.2, 1.0, "flat")
			fx.play(Fx.RING, to3(spot, 0.09), Vector2.ONE * 8.0, Color("ffb060"), 0.42, 0.0, "flat")
			fx.play(Fx.SPARK, to3(spot, 0.5), Vector2.ONE * 3.4, Color("ff9b45"), 0.18)
			_speed_lines(to3(spot, 0.6))
			_dust(spot, 12, 1.1, 2.6)
			sparks.debris(to3(spot, 0.2), EARTH, Quality.some(22), 7.5, 2.2, 0.9)
			fx.light(to3(spot, 1.2), Color("ffb070"), 6.0, 1.8, 0.2)
			camera.shake = 0.95
			_stop(0.08)
			_startle()
			Sound.play("slam")
		"roar", "phase":
			for i: int in 3:
				fx.play(Fx.RING, to3(u.pos, 0.10), Vector2.ONE * (6.0 + i * 4.0), Color("f43f5e") if e["t"] == "roar" else Color("ff7a35"), 0.55, 0.0, "flat", 0.0, Vector3.ZERO, 0.0, i * 0.13)
			_speed_lines(to3(u.pos, 2.4), Color("ffd9d0"), 0.4, 0.55)
			camera.shake = 0.9
			_startle()
			if e["t"] == "phase":
				fx.play(Fx.GLOW, at, Vector2.ONE * 6.0, Color("ff5a3d", 0.7), 0.6)
				overlay.banner("%s has stopped being careful" % u.label, "bad")
			Sound.play("roar")
		"flare":
			_flares.append({"at": to3(e["at"]), "t": InterferenceController.FLARE_TIME})
			fx.play(Fx.RING, to3(e["at"], 0.08), Vector2.ONE * InterferenceController.FLARE_RADIUS * 2.2, Color("fbbf24"), 0.6, 0.0, "flat")
			fx.play(Fx.SPARK, to3(e["at"], 1.0), Vector2.ONE * 3.6, Color("ffe9a8"), 0.25)
			fx.light(to3(e["at"], 2.0), Color("fbbf24"), 9.0, 4.0, 1.2)
			sparks.burst(to3(e["at"], 0.3), Color("fbbf24"), 40, 6.5, 1.0, 5.0)
			Sound.play("flare")
		"arrow":
			var way: Vector2 = (e["to"] as Vector2) - e["from"]
			for i: int in 4:
				fx.play(Fx.RING, to3((e["from"] as Vector2) + way * (0.25 + 0.25 * i), 0.08), Vector2.ONE * (0.9 + 0.35 * i), Color("38bdf8"), 0.45, 0.0, "flat", 0.0, Vector3.ZERO, 0.0, i * 0.07)
		"awaken", "fusion":
			fx.play(Fx.BEAM, to3(u.pos, 3.2), Vector2(1.8, 6.4), Color("fbbf24"), 1.3, 0.0, "up")
			fx.play(Fx.SPARKLE, to3(u.pos, 1.9), Vector2(2.4, 3.8), Color("ffe08a"), 1.6, 0.0, "up")
			fx.play(Fx.RING, to3(u.pos, 0.08), Vector2.ONE * 6.0, Color("fbbf24"), 0.8, 0.0, "flat")
			fx.light(at, Color("fbbf24"), 8.0, 4.5, 1.2)
			_speed_lines(at, Color("fff0c0"), 0.4, 0.7)
			sparks.burst(at, Color("fbbf24"), Quality.some(40), 5.0, 1.1, 1.0)
			overlay.banner("%s: %s" % [u.label, e["name"]], "star")
			_stop(0.14)
			Sound.play("fusion")
		"shatter":
			sparks.debris(at + to3(u.facing) * 0.5, STEEL, 20, 6.0, 1.7)
			fx.play(Fx.SPARK, at + to3(u.facing) * 0.5, Vector2.ONE * 2.2, Color("e6f2ff"), 0.22)
			overlay.banner("%s's weapon shatters" % u.label, "bad")
			_stop(0.07)
			Sound.play("block")
		"spawn":
			if sim.time > 0.5:
				_dust(u.pos, 5, 0.9, 0.8)
		"ambush":
			overlay.banner("Behind them", "bad")
			camera.shake = 0.4
			_startle()
			Sound.play("ambush")
		"ambush_sprung":
			for id: int in e["uids"]:
				var a: CombatUnit = sim.unit(id)
				if a != null:
					fx.play(Fx.RING, to3(a.pos, 0.08), Vector2.ONE * 3.0, Color("38bdf8"), 0.5, 0.0, "flat")
		"overrun":
			overlay.banner("Reinforcements. Get them out", "bad")
		"portal":
			fx.play(Fx.RING, to3(e["at"], 0.08), Vector2.ONE * 6.0, Color("34d399"), 0.8, 0.0, "flat")
			fx.light(to3(e["at"], 1.5), Color("34d399"), 9.0, 4.0, 0.8)
			overlay.banner("Four seconds", "portal")
			Sound.play("portal")
		"escape":
			_fade[u.uid] = 0.0
			fx.play(Fx.SPARKLE, to3(u.pos, 1.3), Vector2(1.4, 2.6), Color("34d399"), 0.7, 0.0, "up")
			sparks.burst(at, Color("34d399"), 14, 3.0, 0.6, 0.0)
		"scavenge", "pickup":
			fx.play(Fx.SPARKLE, to3(u.pos, 1.0), Vector2(1.2, 2.0), Color("e6edf3"), 0.6, 0.0, "up")
		"shop":
			_drop_crate(e["at"])
		"barricade":
			_dust(e["at"], 8, 1.1, 1.3)
			camera.shake = maxf(camera.shake, 0.3)
		"structure_hit":
			var s: Dictionary = _structure(e["id"])
			if not s.is_empty():
				sparks.debris(to3(s["pos"], 0.8), WOOD if s["kind"] in ["barricade", "gate", "wagon"] else STEEL, 4, 3.4, 1.4, 0.4)
				Sound.play("block")
		"structure_down":
			var s: Dictionary = _structure(e["id"])
			if not s.is_empty():
				sparks.debris(to3(s["pos"], 0.6), WOOD, 26, 6.0, 3.0, 0.9)
				_dust(s["pos"], 10, 1.4, 1.8)
				camera.shake = 0.7
				_stop(0.08)
				Sound.play("slam")
		"hazard":
			if str(e["kind"]) == "fire":
				fx.play(Fx.GLOW, to3(e["at"], 0.6), Vector2.ONE * 2.6, Color("ff7a35"), 0.5)
			else:
				_dust(e["at"], 5, 1.4, 1.2, Color("8fa07a"))



# ------------------------------------------------------------------ camera

## Fits everyone who matters between the top bar and the squad cards, and no closer than faces need.
func _aim_camera(delta: float) -> void:
	var squad: Array[CombatUnit] = sim.living(0)
	if squad.is_empty():
		return
	if _set_distance > 0.0 and absf(camera.goal_distance - _set_distance) > 0.01:
		_zoom = clampf(_zoom * camera.goal_distance / _set_distance, 0.6, 1.7)       # the player pinched
	# Everything is measured across the view: x as it is, y downward as the 50 degree camera sees it, so that
	# somebody's head counts as much as their feet and the boss's horns stay out from under his own health bar.
	var tilt: float = sin(deg_to_rad(MasterCamera.PITCH))
	var boss: bool = sim.the_boss() != null
	var box: Rect2 = _on_view(squad[0], tilt)
	for u: CombatUnit in squad:
		box = box.merge(_on_view(u, tilt))
	var own: Rect2 = box
	for m: CombatUnit in sim.living(1):
		var away: float = INF
		for u: CombatUnit in squad:
			away = minf(away, m.pos.distance_to(u.pos))
		if away < 9.0 or m.boss:
			box = box.merge(_on_view(m, tilt))
		elif away < 16.0:
			box = box.expand(own.get_center() + (Vector2(m.pos.x, m.pos.y * tilt) - own.get_center()).normalized() * 7.0)
	if sim.living(1).is_empty():
		box = box.expand(own.get_center() + Vector2(5.0, 0.0))
	for t: Dictionary in sim.telegraphs:
		box = box.expand(Vector2((t["at"] as Vector2).x, (t["at"] as Vector2).y * tilt))
	var shape: Vector2 = get_viewport().get_visible_rect().size
	var half: float = tan(deg_to_rad(camera.fov / 2.0))
	var top: float = SCREEN_TOP_BOSS if boss else SCREEN_TOP
	var wide: float = (box.size.x / 2.0 + 1.3) / (half * shape.x / shape.y * 0.90)
	var deep: float = (box.size.y / 2.0 + 0.35) / (half * (SCREEN_BOTTOM - top) / 720.0)
	var distance: float = clampf(maxf(wide, deep), 20.0 if boss else 18.5, 29.0 if boss else 25.0) * _zoom
	var middle: float = (0.5 - (top + SCREEN_BOTTOM) / 2.0 / 720.0) * 2.0 * half * distance
	var p: Vector3 = Vector3(box.get_center().x, 0.0, (box.get_center().y + middle) / tilt) + pan_offset
	p.x = clampf(p.x, camera.limits.position.x, camera.limits.end.x)
	p.z = clampf(p.z, camera.limits.position.y, camera.limits.end.y)
	# Slow to change its mind: the frame should breathe with the fight, not chase it
	var k: float = 1.0 if delta <= 0.0 else 1.0 - exp(-delta * 1.6)
	camera.goal_focus = camera.goal_focus.lerp(p, 1.0 if delta <= 0.0 else 1.0 - exp(-delta * 3.2))
	camera.goal_distance = clampf(lerpf(camera.goal_distance, distance, k), camera.min_distance, camera.max_distance)
	_set_distance = camera.goal_distance


## The place somebody takes up in the picture, from the feet to the name over the head.
static func _on_view(u: CombatUnit, tilt: float) -> Rect2:
	var side: float = 1.7 if u.boss else 0.5
	var tall: float = TALL_BOSS if u.boss else TALL
	return Rect2(u.pos.x - side, u.pos.y * tilt - tall, side * 2.0, tall)


## How much of somebody is hidden behind the enemies in front, 0 to 1. Friends are nudged apart instead (_spread).
func _hidden_part(u: CombatUnit) -> float:
	var worst: float = 0.0
	for v: CombatUnit in sim.units:
		if v.team == u.team or not v.active() or v.pos.y <= u.pos.y + 0.01:
			continue
		var tall: float = 4.4 if v.boss else 1.5
		var side: float = 1.35 if v.boss else 0.42
		var up: float = clampf((tall - (v.pos.y - u.pos.y) * 0.77) / 1.8, 0.0, 1.0)
		var across: float = clampf((side + 0.40 - absf(v.pos.x - u.pos.x)) / 0.80, 0.0, 1.0)
		worst = maxf(worst, up * across)
	return worst


## 1 while the boss stands in front of one of the squad. He goes dim then, so that whoever is behind him stands out.
func _boss_hides() -> float:
	var b: CombatUnit = sim.the_boss()
	if b == null or not b.active():
		return 0.0
	for u: CombatUnit in sim.living(0):
		if b.pos.y > u.pos.y and b.pos.y - u.pos.y < 3.6 and absf(b.pos.x - u.pos.x) < 1.5:
			return 1.0
	return 0.0


## Two people one behind the other are drawn a little to either side of the line between them. Only the picture
## moves, never more than half a pace, and nobody notices it except that both faces can be seen.
func _spread(delta: float) -> void:
	var want: Dictionary = {}
	var all: Array[CombatUnit] = []
	for u: CombatUnit in sim.units:
		if u.active() and not u.boss:
			all.append(u)
			want[u.uid] = 0.0
	for i: int in all.size():
		for j: int in range(i + 1, all.size()):
			var a: CombatUnit = all[i]
			var b: CombatUnit = all[j]
			var dx: float = a.pos.x - b.pos.x
			var dz: float = absf(a.pos.y - b.pos.y)
			if absf(dx) >= 0.85 or dz >= 2.0 or a.windup >= 0.0 and b.windup >= 0.0 and a.team != b.team:
				continue
			var push: float = (0.85 - absf(dx)) * 0.5 * (1.0 - smoothstep(1.1, 2.0, dz))
			var side: float = signf(dx) if absf(dx) > 0.04 else (1.0 if a.uid < b.uid else -1.0)
			want[a.uid] += push * side
			want[b.uid] -= push * side
	for id: int in want:
		_aside[id] = move_toward(float(_aside.get(id, 0.0)), clampf(want[id], -0.45, 0.45), delta * 1.2)


func shown_position(uid: int) -> Vector3:
	return _shown.get(uid, Vector3.ZERO)


## Where the interface may draw each unit's plate (health bar, name above it) so that no two overlap:
## {uid: {"at": Vector2 middle of the bar in screen pixels, "anchor": Vector2 above the head, "moved": bool}}.
## Those nearest the camera keep their place and the ones behind move up, at most three lines.
func plates(size: Vector2 = Vector2(62, 22)) -> Dictionary:
	var out: Dictionary = {}
	var taken: Array[Rect2] = []
	var order: Array[CombatUnit] = []
	for u: CombatUnit in sim.units:
		if u.active() and not u.boss and (u.team == 0 or u.hp < u.max_hp):
			order.append(u)
	order.sort_custom(func(a: CombatUnit, b: CombatUnit) -> bool: return a.team < b.team or (a.team == b.team and a.pos.y > b.pos.y))
	for u: CombatUnit in order:
		var s: Vector2 = size if u.team == 0 else Vector2(30, 7)
		var head: Vector2 = camera.unproject_position(shown_position(u.uid) + Vector3(0, 3.35 if u.team == 0 else 2.55, 0))
		var r: Rect2 = Rect2(head.x - s.x / 2.0, head.y - s.y + 5.0, s.x, s.y)
		for tries: int in 4:
			var hit: bool = false
			for o: Rect2 in taken:
				if r.intersects(o):
					r.position.y = o.position.y - s.y - 1.0
					hit = true
			if not hit or head.y - r.position.y > s.y * 4.0:
				break
		taken.append(r)
		out[u.uid] = {"at": Vector2(head.x, r.end.y - 5.0), "anchor": head, "moved": absf(r.end.y - 5.0 - head.y) > 1.0}
	return out


# ------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if sim == null:
		return
	_age += delta
	if follow and sim.outcome == "":
		_aim_camera(delta)
	var pace: float = InterferenceController.SLOWMO_SCALE if sim.ctl.slowmo else 1.0
	_since_tick += delta
	# The haze starts behind the field at any zoom
	place.env.fog_depth_begin = camera.distance + 5.0
	place.env.fog_depth_end = camera.distance + 25.0
	place.set_flicker(1.0 + 0.07 * sin(_age * 9.0) + 0.05 * sin(_age * 23.0))
	if _scared >= 0.0 and _scared < 9.0:
		_scared += delta
		place.move_crows(_scared)
	place.set_focus(camera.focus, camera.distance)
	fx.begin(delta * pace)
	_ambient(delta * pace)
	if _hold > 0.0:
		_hold -= delta
	else:
		_draw_field(delta, pace)
	var shots: Array[Dictionary] = _draw_shots()
	sparks.draw(delta * pace if _hold <= 0.0 else 0.0, shots)
	_draw_drops(delta)
	fx.finish(delta * pace)


func _ambient(delta: float) -> void:
	for i: int in place.fires.size():
		var f: Dictionary = place.fires[i]
		var at: Vector3 = f["at"]
		if absf(at.x - camera.focus.x) > 19.0:
			continue
		var s: float = f["size"]
		var beat: float = 1.0 + 0.08 * sin(_age * 11.0 + i * 2.0)
		fx.hold(Fx.GLOW, at + Vector3(0, s * 0.5, 0.05), Vector2.ONE * s * 4.4 * beat, Color("ff8a3a", 0.42), 0.0)
		fx.hold(Fx.FLAME, at + Vector3(0, s * 0.72, 0.1), Vector2(s * 1.05, s * 1.75 * beat), Color("ff8126"), 0.0, 0.75, "up", 0.0, fmod(i * 0.37, 1.0))
	_breath += delta
	if _breath < 0.16:
		return
	_breath = 0.0
	if not place.fires.is_empty():
		var f: Dictionary = place.fires[randi() % place.fires.size()]
		if absf((f["at"] as Vector3).x - camera.focus.x) < 18.0:
			sparks.ember((f["at"] as Vector3) + Vector3(0, 0.4, 0))
	if randf() < 0.35 and not place.smoke_from.is_empty():
		var from: Vector3 = place.smoke_from[randi() % place.smoke_from.size()]
		fx.play(Fx.SMOKE, from, Vector2.ONE * randf_range(0.8, 1.3), Color("5b5660", 0.55), 2.6, 0.9, "face", 0.0, Vector3(0.35, 1.0, -0.1), 1.6)
	for u: CombatUnit in sim.units:
		if u.active() and u.state == "walk" and randf() < 0.30:
			fx.play(Fx.SMOKE, to3(u.pos, 0.14), Vector2.ONE * (0.45 if not u.boss else 1.0), Color("9a8468", 0.55), 0.45, 0.8, "face", 0.0, Vector3(-u.facing.x * 0.4, 0.3, 0), 0.6)


func _draw_field(delta: float, pace: float) -> void:
	var blend: float = clampf(_since_tick / STEP, 0.0, 1.0)
	marks.begin()
	people.begin()
	bosses.begin()
	_spread(delta)
	_boss_thin = move_toward(_boss_thin, _boss_hides(), delta * 3.0)
	for f: Dictionary in _flares.duplicate():
		f["t"] = float(f["t"]) - delta * pace
		var left: float = f["t"]
		if left <= 0.0:
			_flares.erase(f)
			continue
		var fade: float = minf(1.0, left)
		marks.disc(f["at"], InterferenceController.FLARE_RADIUS, Color("fbbf24", fade), 3)
		fx.hold(Fx.BEAM, (f["at"] as Vector3) + Vector3(0, 4.0, 0), Vector2(1.5, 8.0), Color("fbbf24", 0.75 * fade), 0.15, 0.0, "up")
		fx.hold(Fx.SPARKLE, (f["at"] as Vector3) + Vector3(0, 1.6, 0.2), Vector2(4.6, 3.2), Color("ffe08a", 0.8 * fade), fmod(_age * 0.35, 1.0), 0.0, "up", 0.0, 0.3)
		fx.hold(Fx.GLOW, (f["at"] as Vector3) + Vector3(0, 0.5, 0), Vector2.ONE * 5.0, Color("fbbf24", 0.35 * fade), 0.0)
	_gate_lamp.visible = sim.ctl.portal_left > 0.0
	if sim.ctl.portal_left > 0.0:
		var g: Vector3 = to3(sim.ctl.portal)
		_gate_lamp.position = g + Vector3(0, 1.6, 0.6)
		marks.disc(g, 1.35, Color("34d399"), 4)
		var open_for: float = InterferenceController.PORTAL_TIME - sim.ctl.portal_left
		fx.hold(Fx.DOOR, g + Vector3(0, 1.95, 0), Vector2(2.6, 3.9), Color("34d399"), clampf(open_for, 0.0, 1.0), 0.35, "up")
		fx.hold(Fx.GLOW, g + Vector3(0, 1.5, 0), Vector2.ONE * 7.0, Color("34d399", 0.45), 0.0)
		fx.hold(Fx.SPARKLE, g + Vector3(0, 2.0, 0.2), Vector2(3.4, 4.0), Color("a7f3d0"), fmod(_age * 0.6, 1.0), 0.0, "up", 0.0, 0.7)
	for t: Dictionary in sim.telegraphs:
		var fill: float = 1.0 - float(t["left"]) / float(t["total"])
		if t["shape"] == "circle":
			marks.disc(to3(t["at"]), t["radius"], Color("f43f5e"), 1, fill)
		else:
			marks.bar(to3(t["at"]), t["dir"], t["length"], t["width"], Color("f43f5e"), fill)
		var owner: CombatUnit = sim.unit(t["uid"])
		if owner != null:
			fx.hold(Fx.GLOW, to3(owner.pos, 2.4), Vector2.ONE * (2.0 + 2.6 * fill), Color("ff3d4f", 0.25 + 0.5 * fill), 0.0)
	for d: Dictionary in sim.drops:
		if not d["taken"]:
			_weapon_on_ground(to3(d["at"]), _look_of(d["hero"]), Color("fbbf24"))
	if "ground_weapons" in sim:
		for w: Dictionary in sim.get("ground_weapons"):
			_weapon_on_ground(to3(w["pos"]), "main_" + str(w["look"]), Color("c8d4e0"))
	if "structures" in sim:
		_draw_structures()
	for u: CombatUnit in sim.units:
		_draw_unit(u, blend, delta)
	marks.finish()
	people.finish()
	bosses.finish()


func _look_of(hero_id: String) -> String:
	for u: CombatUnit in sim.units:
		if u.hero != null and u.hero.hero_id == hero_id:
			return u.hero.visual["main"]
	return "main_sword"


func _weapon_on_ground(at: Vector3, layer: String, color: Color) -> void:
	marks.disc(at, 0.42, Color(color, 0.5), 5)
	var wink: float = fmod(_age * 0.55 + at.x * 0.37, 1.0)
	if wink < 0.22:                  # a glint now and then says "take me" without shouting
		fx.hold(Fx.SPARK, at + Vector3(0.12, 0.62, 0.1), Vector2.ONE * 0.6, color, wink / 0.22)
	var parts: Array[String] = [layer if layer.begins_with("main_") else "main_" + layer]
	people.add(parts, Palettes.row_for("goblin"), at + Vector3(0, -0.45, 0), "idle", 0.0, Vector2.RIGHT, 0.0, 0.0, 0.25)


func _draw_shots() -> Array[Dictionary]:
	var shots: Array[Dictionary] = []
	var blend: float = clampf(_since_tick / STEP, 0.0, 1.0)
	_bolt_lamp.visible = false
	for s: Dictionary in sim.shots:
		var target: CombatUnit = sim.unit(s["to"])
		if target == null:
			continue
		var v: Vector2 = (target.pos - (s["at"] as Vector2)).normalized()
		var at: Vector3 = to3((s["at"] as Vector2) + v * float(s["speed"]) * STEP * blend, CHEST + 0.1)
		var bolt: bool = s["kind"] == "bolt"
		shots.append({"at": at, "dir": to3(v), "bolt": bolt})
		var turn: float = screen_angle(v)
		var long: float = minf(1.9 if bolt else 1.6, (s["start"] as Vector2).distance_to(s["at"]))
		var behind: Vector3 = at - to3(v) * long * 0.5
		fx.hold(Fx.STREAK, behind, Vector2(long, 0.62 if bolt else 0.12), Color("ff7a2e") if bolt else Color("f3ead0", 0.75), 0.0, 0.0, "face", turn)
		if bolt:
			fx.hold(Fx.GLOW, at, Vector2.ONE * 1.9, Color("ff9a45", 0.85), 0.0)
			_bolt_lamp.visible = true
			_bolt_lamp.position = at + Vector3(0, 0.4, 0.3)
	return shots


func _draw_unit(u: CombatUnit, blend: float, delta: float) -> void:
	if u.gone:
		_fade[u.uid] = float(_fade.get(u.uid, 1.0)) + delta * 2.5
		if float(_fade[u.uid]) >= 1.0:
			return
	if u.dead and u.team == 1 and not u.boss and u.state_time > 2.2:
		return
	var p: Vector3 = to3(u.last_pos.lerp(u.pos, blend) if u.active() else u.pos) + Vector3(float(_aside.get(u.uid, 0.0)), 0, 0)
	_shown[u.uid] = p
	_flash[u.uid] = maxf(0.0, float(_flash.get(u.uid, 0.0)) - delta)
	_shove[u.uid] = (_shove.get(u.uid, Vector2.ZERO) as Vector2).move_toward(Vector2.ZERO, delta * 1.3)
	p += to3(_shove[u.uid])
	var white: float = (0.14 if u.boss else 0.38) if float(_flash[u.uid]) > 0.0 else 0.0
	var fade: float = float(_fade.get(u.uid, 0.0)) if u.gone else clampf((u.state_time - 1.2), 0.0, 1.0) if u.dead and u.team == 1 and not u.boss else 0.0
	if not u.dead:
		marks.shadow(p, 0.40 if not u.boss else 0.95)
		if u.team == 0:
			marks.disc(p, 0.56, Color("fbbf24", 0.75) if u.leader else Color("7dd3fc", 0.55), 5)
	var glow: float = 0.0
	if u.flare > 0.0:
		glow = 0.35
	if u.panic > 0.0:
		p.x += sin(Time.get_ticks_msec() * 0.06) * 0.04
	_swing_arc(u, p)
	var opts: Dictionary = {}
	var act: String = u.state
	var look: Vector2 = u.facing
	if act == "idle" and u.active() and sim.outcome == "" and not u.boss:
		act = "ready"                    # between blows people stay on guard, turned to whoever is closest
		var foe: CombatUnit = _closest_foe(u)
		if foe != null:
			look = (foe.pos - u.pos).normalized()
	if u.team == 0 and u.active():
		# In a crowd the squad stays readable: whoever is covered shows through, in the colour of the ring underfoot
		var part: float = _hidden_part(u)
		if part > (0.28 if _behind.has(u.uid) else 0.45):
			_behind[u.uid] = true
			opts["xray"] = LEAD if u.leader else TEAM
		else:
			_behind.erase(u.uid)
		if u.panic > 0.0:
			opts["outline"] = Color("b49bff")
		elif u.hp < u.max_hp * 0.25:
			opts["outline"] = Color("ff5d73").lerp(Color("7a1f30"), 0.5 + 0.5 * sin(_age * 8.0))
		if u.state in ["idle", "walk"]:
			if u.panic > 0.0:
				act = "panic" if (people.meta["states"] as Dictionary).has("panic") else act
				opts["mood"] = "shocked"
			elif u.hp < u.max_hp * 0.4:
				opts["mood"] = "worried"
	var t: float = u.state_time + (_since_tick if not u.dead else 0.0)
	if u.team == 0:
		people.add(ModularSpriteAssembler.hero_layers(u.hero.visual, u.hero.star_rank, u.hero.engraving_awake, u.hero.weapon_broken()),
			Palettes.hero_row(u.hero.visual), p, act, t, look, white, fade, glow, 1.0, opts)
	elif u.boss:
		var layers: Array[String] = ModularSpriteAssembler.chief_layers(u.guard > 0.0)
		bosses.add(layers, Palettes.row_for("chieftain"), p, u.state, t, u.facing, white, fade, 0.3 if u.enraged else 0.0, 1.0,
			{"tint": Color.WHITE.lerp(Color(0.52, 0.52, 0.74), _boss_thin)} if _boss_thin > 0.0 else {})
	else:
		var parts: Array[String] = []
		parts = ModularSpriteAssembler.monster_layers(MonsterFactory.row(u.kind)["layers"])
		people.add(parts, Palettes.row_for(u.kind), p, act, t, look, white, fade, 0.0)


func _closest_foe(u: CombatUnit) -> CombatUnit:
	var best: CombatUnit = null
	for o: CombatUnit in sim.living(1 - u.team):
		if best == null or o.pos.distance_squared_to(u.pos) < best.pos.distance_squared_to(u.pos):
			best = o
	return best


## The arc belongs to the last tenth of the wind-up, so steel and light arrive together.
func _swing_arc(u: CombatUnit, p: Vector3) -> void:
	if u.windup < 0.0 or not u.active():
		_swung.erase(u.uid)
		return
	if u.style != "melee" or u.windup > 0.10 or _swung.has(u.uid):
		return
	_swung[u.uid] = true
	var turn: float = screen_angle(u.facing)
	var color: Color = Color("4fb4ff") if u.team == 0 else Color("ff7a3a")
	if u.hero != null and not u.hero.fused_skills.is_empty():
		color = Color("ffc02e")
	elif u.enraged:
		color = Color("ff3d2e")
	var up: float = CHEST if not u.boss else 1.7
	if u.swing == "attack":
		fx.play(Fx.STREAK, p + Vector3(0, up, 0.1) + to3(u.facing) * (u.reach * 0.62), Vector2(u.reach * 1.15, 0.42), color, 0.16, 0.0, "face", turn)
	else:
		fx.play(Fx.ARC, p + Vector3(0, up, 0.1) + to3(u.facing) * 0.25, Vector2.ONE * (u.reach + 0.45) * (1.7 if not u.boss else 2.0), color, 0.20 if not u.boss else 0.28, 0.0, "face", turn)
		if u.facing.x < 0.0:
			fx.flip_last()


# ------------------------------------------------------------------ things that are built, dropped and broken

func _structure(id: Variant) -> Dictionary:
	if "structures" in sim:
		for s: Dictionary in sim.get("structures"):
			if str(s["id"]) == str(id):
				return s
	return {}


func _draw_structures() -> void:
	for s: Dictionary in sim.get("structures"):
		var id: String = str(s["id"])
		var alive: bool = float(s["hp"]) > 0.0
		if not _built.has(id):
			var kit: BlockKit = BlockKit.new()
			ArenaThings.build(kit, s["kind"], float(s["radius"]))
			var n: MeshInstance3D = kit.node()
			n.material_override = place.prop_material()
			add_child(n)
			_built[id] = n
		var node: MeshInstance3D = _built[id]
		node.visible = alive
		var worn: float = 1.0 - clampf(float(s["hp"]) / maxf(1.0, float(s["max_hp"])), 0.0, 1.0)
		node.position = to3(s["pos"])
		node.rotation.z = worn * 0.10 * sin(float(id.hash() % 7))
		if not alive:
			continue
		marks.shadow(node.position, float(s["radius"]) * 0.9)
		if s["kind"] == "crystal":
			fx.hold(Fx.GLOW, node.position + Vector3(0, 1.5, 0), Vector2.ONE * 4.0, Color("6fd3ff", 0.5), 0.0)
		if s["kind"] in ["crystal", "gate", "wagon", "altar", "bell"]:
			# How it is doing, as a ring that shortens
			marks.disc(node.position, float(s["radius"]) + 0.35, Color("34d399").lerp(Color("f43f5e"), worn), 3)
		if worn > 0.6 and randf() < 0.05:
			fx.play(Fx.SMOKE, node.position + Vector3(0, 1.0, 0), Vector2.ONE, Color("4a4444", 0.7), 1.4, 0.9, "face", 0.0, Vector3(0.2, 1.0, 0), 1.0)


## A crate from the combat shop comes down on a column of light.
func _drop_crate(at: Vector2) -> void:
	var kit: BlockKit = BlockKit.new()
	ArenaThings.build(kit, "crate", 0.45)
	var n: MeshInstance3D = kit.node()
	n.material_override = place.prop_material()
	n.position = to3(at, 9.0)
	add_child(n)
	_falling.append({"node": n, "at": at, "t": 0.0})
	fx.play(Fx.BEAM, to3(at, 4.5), Vector2(1.8, 9.0), Color("fbbf24"), 1.4, 0.0, "up")
	fx.play(Fx.RING, to3(at, 0.08), Vector2.ONE * 3.4, Color("fbbf24"), 0.6, 0.0, "flat")


func _draw_drops(delta: float) -> void:
	for f: Dictionary in _falling.duplicate():
		var before: float = f["t"]
		f["t"] = before + delta
		var t: float = f["t"]
		var n: MeshInstance3D = f["node"]
		n.position.y = maxf(0.0, 9.0 * (1.0 - pow(t / 0.45, 2.0)))
		if before < 0.45 and t >= 0.45:
			_dust(f["at"], 7, 0.9, 1.0)
			camera.shake = maxf(camera.shake, 0.35)
			Sound.play("block")
		if t > 1.1:
			sparks.debris(to3(f["at"], 0.4), WOOD, 14, 4.5, 2.0, 0.3)
			fx.play(Fx.SPARKLE, to3(f["at"], 1.0), Vector2(1.8, 2.4), Color("ffe08a"), 0.9, 0.0, "up")
			n.queue_free()
			_falling.erase(f)
