class_name BossView extends Node3D
## What one sees of BossWays: where the boss lived, what lies about on the floors before, its first steps and its last ones, the prize on its
## belt, the spot that opens, the room it throws. Rules are not here.

const RED: Color = Color("f43f5e")
const GOLD: Color = Color("ffd45e")
const GREEN: Color = Color("7ee0a0")
const DROPS: float = 1.7                 # seconds it stays on its knee before it falls
const HIP: float = 0.30                  # of its height, where the belt is
const FALLS: float = 0.55                # and how much slower than others it does

var arena: ArenaView
var sim: CombatSimulator
var _things: Dictionary = {}             # key -> Node3D
var _prize: Node3D
var _prize_of: String = ""
var _fly: Array[Dictionary] = []         # {node, from, to, t, over}
var _dark: float = 0.0
var _lights: Dictionary = {}             # light -> its energy by day
var _ambient: float = -1.0


func _init(a: ArenaView) -> void:
	arena = a
	sim = a.sim


func him() -> CombatUnit:
	return BossWays.him(sim)


## The camera stays with it while it is looked at for the first time.
func entering() -> bool:
	return not sim.boss_way.has("sign") and him() != null and not him().dead and sim.time < BossWays.rule("enters") and sim.outcome == "" and UiKit.motion


func dying(u: CombatUnit) -> bool:
	return u.dead and u.boss and not sim.boss_way.has("sign") and u == him()


func draw(delta: float) -> void:
	if sim.boss_way.has("sign"):
		_left_behind(sim.boss_way["sign"], sim.boss_way["at"])
		return
	var b: CombatUnit = him()
	if b == null:
		return
	_room()
	_carried(b)
	_thrown(delta)
	_darker(b, delta)
	var q: Dictionary = sim.boss_way
	if b.dead or sim.outcome != "":
		return
	var at: Vector3 = arena._shown.get(b.uid, ArenaView.to3(b.pos))
	if float(q["open"]) > 0.0:
		arena.marks.disc(at, b.radius + 0.7, GOLD, 3)
		arena.fx.hold(Fx.GLOW, at + Vector3(0, 1.6, 0.4), Vector2.ONE * 2.2, Color(GOLD, 0.55), 0.0)
	elif float(q["rest"]) > 0.0:
		arena.marks.disc(at, b.radius + 0.5, GREEN, 3, clampf(float(q["rest"]) / BossWays.rule("kneels"), 0.0, 1.0))
		arena.marks.disc(at, BossWays.rule("clear"), Color(GREEN, 0.35), 3)
	if q["duel"] in ["asked", BossWays.ON]:
		var one: CombatUnit = sim.unit(int(q["one"]))
		if one != null:
			arena.marks.disc(arena._shown.get(one.uid, ArenaView.to3(one.pos)), 0.95, GOLD, 3)
			if q["duel"] == BossWays.ON:
				arena.marks.disc((at + (arena._shown.get(one.uid, at) as Vector3)) * 0.5, 3.6, Color(GOLD, 0.5), 3)
	if q["kind"] == "keeps":
		arena.marks.disc(ArenaView.to3(q["at"]), float(BossWays.row(sim)["near"]), Color(GOLD, 0.45), 3)
	if b.enraged and q["asks"] == "hunts":
		var prey: CombatUnit = sim.unit(int(q["who"]))
		if prey != null and prey.active():
			arena.marks.disc(arena._shown.get(prey.uid, ArenaView.to3(prey.pos)), 1.0, RED, 3)


# ------------------------------------------------------------------ things

func _thing(key: String, at: Vector2, yaw: float, build: Callable) -> Node3D:
	if not _things.has(key):
		var kit: ArenaKit = ArenaKit.new()
		build.call(kit)
		var n: MeshInstance3D = kit.node()
		n.material_override = arena.place.prop_material()
		add_child(n)
		n.position = ArenaView.to3(at)
		n.rotation.y = yaw
		_things[key] = n
	var node: Node3D = _things[key]
	node.visible = arena.place.unseen == null or arena.place.unseen.at(at) > 0.4
	return node


## Who lived there. Along the back, where nobody has to walk round it.
func _room() -> void:
	if _things.has("room"):
		return
	var kind: String = sim.boss_way["kind"]
	var at: Vector2 = Vector2(sim.bp.size.x - 4.2, 1.1)
	if kind == "keeps":
		at = sim.boss_way["at"]
	_thing("room", at, 0.0, func(k: ArenaKit) -> void: lives(k, kind))


static func lives(k: CitadelKit, kind: String) -> void:
	match kind:
		"loath":
			for i: int in 3:
				k.piece("planter", Vector3(-1.5 + i * 1.3, 0, 0), 0.0, Vector3.ONE)
			k.piece("bush", Vector3(2.3, 0, 0.1), 20.0)
			k.piece("bucket", Vector3(1.9, 0, 0.9), 0.0)
			k.piece("bench", Vector3(-2.9, 0, 0.2), 8.0)
		"wed":
			k.piece("table", Vector3.ZERO, 0.0)
			k.piece("stool", Vector3(-0.55, 0, 0.95), 0.0)
			k.piece("stool", Vector3(0.05, 0, 0.98), 15.0)
			k.piece("bed", Vector3(2.7, 0, 0.1), 90.0, Vector3(1.0, 1.0, 1.5))
		"keeps":
			k.piece("rug", Vector3.ZERO, 0.0, Vector3.ONE * 1.1)
			k.piece("bed", Vector3.ZERO, 90.0)
			k.piece("bedroll", Vector3(0.1, 0.42, 0), 90.0, Vector3(0.8, 1.5, 0.95))      # somebody under the blanket
			k.piece("candles", Vector3(0.2, 0, -1.3), 0.0)
			k.piece("stool", Vector3(-1.3, 0, 0.6), 0.0)
		"bait":
			for i: int in 4:
				k.piece("fallen_wall" if i % 2 == 0 else "rock_a", Vector3(-2.1 + i * 1.4, 0, 0.2 * (i % 2)), i * 40.0, Vector3.ONE * 0.8)
			k.piece("target", Vector3(0.2, 0, -0.5), 0.0)
		"sheds":
			for i: int in 4:
				k.piece("shield", Vector3(-1.8 + i * 1.1, 0.2, 0), 0.0, Vector3.ONE * (1.7 - i * 0.3))
			k.piece("dummy_armour", Vector3(2.7, 0, 0.1), -12.0, Vector3.ONE * 1.2)
		"bare":
			k.piece("weapon_rack", Vector3.ZERO, 0.0, Vector3.ONE * 1.2)
			k.piece("fallen_column", Vector3(2.5, 0, 0.3), 25.0, Vector3.ONE * 0.8)
			k.piece("barrel", Vector3(-1.9, 0, 0.2), 0.0)
		"mimic":
			k.piece("map_table", Vector3.ZERO, 0.0, Vector3.ONE * 1.1)
			for i: int in 5:
				k.piece("figure", Vector3(-0.5 + i * 0.25, 0.95, 0.1 * (i % 2)), 0.0, Vector3.ONE * 0.2)
			k.piece("stool", Vector3(-1.5, 0, 0.4), 0.0)
			k.piece("candles", Vector3(1.4, 0, 0.1), 0.0)
		"first":
			for i: int in 3:
				k.piece("stele", Vector3(-1.9 + i * 1.5, 0, 0), i * 6.0 - 6.0, Vector3.ONE * (1.0 - 0.12 * i))
			k.piece("cart", Vector3(3.0, 0, 0.5), 200.0, Vector3.ONE * 0.8)


## What it did to those who were here before.
func _left_behind(kind: String, at: Vector2) -> void:
	_thing("sign", at, 0.6, func(k: ArenaKit) -> void: traces(k, kind))


static func traces(k: CitadelKit, kind: String) -> void:
	match kind:
		"loath":
			k.piece("flowers", Vector3(0, 0, 0), 0.0)
			k.piece("bucket", Vector3(0.7, 0, 0.3), 0.0)
		"sheds":
			k.piece("shield", Vector3(0, 0.15, 0), 70.0, Vector3.ONE * 2.2)
		"bare":
			k.piece("fallen_wall", Vector3(0, 0, 0), 30.0, Vector3.ONE * 0.8)
			k.piece("fallen_column", Vector3(1.2, 0, 0.7), 80.0, Vector3.ONE * 0.6)
		"bait":
			k.piece("sword", Vector3(0, 0.1, 0), 0.0, Vector3.ONE * 1.3)
			k.piece("shield", Vector3(0.6, 0.0, 0.3), 30.0)
		"mimic":
			k.piece("rock_a", Vector3.ZERO, 0.0)
			k.piece("torch", Vector3(-0.8, 0, 0.3), 0.0)
			k.piece("torch", Vector3(0.8, 0, 0.3), 0.0)
		_:
			k.piece("cart", Vector3.ZERO, 150.0, Vector3.ONE * 0.8)
			k.piece("sack", Vector3(1.1, 0, 0.5), 40.0)
			k.piece("sword", Vector3(-1.0, 0.1, 0.4), 60.0, Vector3.ONE * 1.1)


## 133. What can be put up at home afterwards hangs on it the whole fight, and lies beside it when it is down.
func _carried(b: CombatUnit) -> void:
	if _prize == null:
		_prize_of = Garden.prize_of(sim.bp.floor_number)
		_prize = Node3D.new()
		add_child(_prize)
		if _prize_of == "":
			return
		var kit: CitadelKit = CitadelKit.new()
		GardenBuilder.prize(kit, Garden.table()["trophies"][_prize_of], 0.0)
		var n: MeshInstance3D = kit.node()
		n.material_override = arena.place.prop_material()
		n.scale = Vector3.ONE * 0.62
		_prize.add_child(n)
	if _prize_of == "":
		return
	var at: Vector3 = arena._shown.get(b.uid, ArenaView.to3(b.pos))
	var side: Vector2 = b.facing.orthogonal()
	if b.dead and b.state_time > DROPS + 0.5:
		var down: float = clampf((b.state_time - DROPS - 0.5) * 2.0, 0.0, 1.0)
		_prize.position = at + Vector3(side.x, 0, side.y) * lerpf(0.55, 1.7, down) + Vector3(0, lerpf(1.2, 0.05, down * down), 0.5 * down)
		if fmod(b.state_time, 0.8) < 0.03:
			arena.fx.play(Fx.GLOW, _prize.position + Vector3(0, 0.3, 0), Vector2.ONE * 1.4, Color(GOLD, 0.5), 0.6)
	else:
		var big: float = BossWays.size(sim, b)
		_prize.position = at + Vector3(side.x, 0, side.y) * b.radius * 0.75 + Vector3(b.facing.x, 0, b.facing.y) * 0.25 \
			+ Vector3(0, float(MonsterFactory.row(b.kind).get("tall", 4.4)) * HIP * big + sin(b.state_time * 5.0) * 0.03, 0.0)
	_prize.rotation.y = atan2(b.facing.x, b.facing.y)
	_prize.visible = not b.gone and (b.dead or not str(Garden.table()["trophies"][_prize_of].get("shape", "")) in ["scale", "antler", "crown"])      # those are part of it


# ------------------------------------------------------------------ what happens

func happens(e: Dictionary) -> void:
	match str(e["t"]):
		"boss_throws":
			var b: CombatUnit = sim.unit(int(e["uid"]))
			var kit: ArenaKit = ArenaKit.new()
			kit.piece(["table", "bench", "barrel", "stool"][sim.ticks % 4], Vector3(0, -0.4, 0))
			var n: MeshInstance3D = kit.node()
			n.material_override = arena.place.prop_material()
			add_child(n)
			_fly.append({"node": n, "from": ArenaView.to3(b.pos, 2.4), "to": ArenaView.to3(e["at"], 0.3), "t": 0.0, "over": float(e["left"])})
			Sound.play("whiff", 0.0, 0.7)
		"boss_flings":
			arena._dust(e["from"], 6, 1.0, 1.1)
			arena.camera.shake = maxf(arena.camera.shake, 0.3)
			Sound.play("thud", 2.0, 0.8)
		"boss_sheds":
			var b: CombatUnit = sim.unit(int(e["uid"]))
			arena.sparks.debris(ArenaView.to3(b.pos, 1.4), [Color("8f8a86"), Color("54504e")] as Array[Color], 22, 5.0, 3.0, 0.8)
			arena._dust(b.pos, 6, 1.0, 1.0)
			arena.camera.shake = maxf(arena.camera.shake, 0.35)
			Sound.play("part_break")
		"boss_open":
			arena.fx.play(Fx.RING, ArenaView.to3(sim.unit(int(e["uid"])).pos, 0.1), Vector2.ONE * 6.0, GOLD, 0.6, 0.0, "flat")
			Sound.play("chime")
		"boss_kneels":
			arena._dust(sim.unit(int(e["uid"])).pos, 8, 1.1, 1.3)
			arena.camera.shake = maxf(arena.camera.shake, 0.25)
			Sound.play("thud", 0.0, 0.6)
		"boss_hunts":
			arena.fx.play(Fx.RING, ArenaView.to3(e["at"], 0.1), Vector2.ONE * 4.0, RED, 0.6, 0.0, "flat")
			Sound.play("ambush")
		"boss_asks_duel":
			Sound.play("flare")


func _thrown(delta: float) -> void:
	for f: Dictionary in _fly.duplicate():
		f["t"] = float(f["t"]) + delta * (0.0 if GameState.paused else Engine.time_scale)
		var part: float = clampf(float(f["t"]) / float(f["over"]), 0.0, 1.0)
		var n: Node3D = f["node"]
		n.position = (f["from"] as Vector3).lerp(f["to"], part) + Vector3(0, sin(part * PI) * 3.4, 0)
		n.rotation = Vector3(part * 7.0, part * 4.0, 0)
		if part >= 1.0:
			arena.sparks.debris(f["to"], [Color("8a6844"), Color("5a4230")] as Array[Color], 20, 5.0, 2.6, 0.7)
			Sound.play("part_break", -4.0)
			n.queue_free()
			_fly.erase(f)


## It puts the lamps out: the day goes, and only what is near it can be seen well.
func _darker(b: CombatUnit, delta: float) -> void:
	var goal: float = 1.0 if BossWays.asking(sim, "dark") and sim.outcome == "" else 0.0
	if goal == _dark:
		return
	if _ambient < 0.0:
		_ambient = arena.place.env.ambient_light_energy
		for l: Node in arena.get_children():
			if l is DirectionalLight3D:
				_lights[l] = (l as DirectionalLight3D).light_energy
	_dark = move_toward(_dark, goal, delta * 1.4)
	arena.place.env.ambient_light_energy = _ambient * lerpf(1.0, 0.42, _dark)
	for l: DirectionalLight3D in _lights:
		l.light_energy = float(_lights[l]) * lerpf(1.0, 0.34, _dark)
