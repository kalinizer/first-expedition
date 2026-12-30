class_name Undergrowth extends RefCounted
## Grass, flowers and small stones on the wards: thick at the edges, thin where people walk, none on paving.
## One MultiMesh each, so all of it costs two draw calls. How much of it is drawn is a matter of Quality ("nature").


const LAWNS: Array[String] = ["grass", "meadow", "forest", "field_green", "field_gold", "moss_wall"]      # floors that grow by themselves


## wards: per ward the points of its floor, what GroundMesh knows of them, and what the floor is made of. clear: x, z, radius of the lantern place.
static func sow(host: Node3D, wards: Array[Array], clear: Vector3) -> void:
	var rng: DeterministicStream = DeterministicStream.new(int(ThreeTerraceCitadel.variant["scatter"]) + 41)
	var grass: Array[Transform3D] = []
	var bloom: Array[Transform3D] = []
	for ward: Array in wards:
		var points: PackedVector3Array = ward[0]
		var known: PackedColorArray = ward[1]
		var lawn: bool = ward[2] in LAWNS
		for i: int in points.size():
			var c: Color = known[i]
			var chance: float = rng.randf01()
			var ring: float = float(i / GroundMesh.ROUND) / GroundMesh.RINGS       # the points lie closer in the middle
			var green: float = 0.55 if lawn else c.g
			var want: float = (maxf(green, c.g) * 1.5 + 0.09) * (1.0 - smoothstep(0.05, 0.4, c.r)) * (1.0 - smoothstep(0.5, 0.85, c.b)) * (0.3 + 0.7 * ring)
			if chance > want or ring > 0.985:
				continue
			var p: Vector3 = points[i] + Vector3(rng.range_f(-0.35, 0.35), 0.0, rng.range_f(-0.35, 0.35))
			if Vector2(p.x - clear.x, p.z - clear.y).length() < clear.z:
				continue
			var big: float = rng.range_f(0.75, 1.35)
			var at: Transform3D = Transform3D(Basis(Vector3.UP, rng.range_f(0, TAU)).scaled(Vector3(big, big * rng.range_f(0.7, 1.15), big)), p)
			if chance < want * 0.12 and green > 0.3:
				bloom.append(at)
			else:
				grass.append(at)
	var row: Dictionary = Land.row()
	many(host, "grass_tuft", grass, {"grass_blade": row["blade"]}, rng)
	many(host, "flowers", bloom, {"petal": row["bloom"]}, rng)


## One piece a great many times. The order is shuffled, so that a lower quality thins it out evenly.
static func many(host: Node3D, piece: String, where: Array[Transform3D], dye: Dictionary, rng: DeterministicStream, shadow: bool = false, skin: ShaderMaterial = null) -> void:
	if where.is_empty():
		return
	var k: CitadelKit = CitadelKit.new()
	k.piece(piece, Vector3.ZERO, 0.0, Vector3.ONE, dye)
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var once: MeshInstance3D = k.node()
	mm.mesh = once.mesh
	once.free()
	mm.instance_count = where.size()
	var order: Array = rng.shuffled(range(where.size()))
	for i: int in where.size():
		mm.set_instance_transform(i, where[order[i]])
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = CitadelKit.citadel_material() if skin == null else skin
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(n)
	if shadow:
		n.set_meta("casts", true)
	Quality.follow(n, "nature")
