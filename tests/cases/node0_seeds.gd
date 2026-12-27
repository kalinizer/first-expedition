extends TestCase


func title() -> String:
	return "Node 0: seeds and streams"


func run() -> void:
	var r: DeterministicStream = DeterministicStream.new(1234567)
	var got: Array[int] = []
	for i: int in 5:
		got.append(r.next_u64())
	# The fourth and fifth published values are above 2^63, so they read as negative here
	same(got, [6457827717110365317, 3203168211198807973, -8629252141511181193, 4593380528125082431, -2037821214251327795] as Array[int],
		"SplitMix64 matches the published vectors for seed 1234567")
	same(DeterministicStream.hash_text("a"), -5808556873153909620, "text hash is the published 64-bit FNV-1a")

	var before: PackedByteArray = _heroes(99, 1000, false)
	var after: PackedByteArray = _heroes(99, 1000, true)
	check(before == after, "1,000 heroes are byte-identical however much the Tower stream is used")
	check(before != _heroes(100, 1000, false), "another seed gives other people")

	var firsts: Dictionary = {}
	for tag: String in SeedManager.STREAMS:
		for i: int in 50:
			firsts[DeterministicStream.derive(7, tag, i).next_u64()] = true
	same(firsts.size(), SeedManager.STREAMS.size() * 50, "every stream and index starts somewhere different")

	var a: DeterministicStream = DeterministicStream.derive(5, "RAID", 3)
	for i: int in 100:
		a.randf01()
	var b: DeterministicStream = DeterministicStream.new(a.state)
	same(b.next_u64(), a.next_u64(), "a stream resumes from its saved state")

	var low: bool = true
	var seen: Dictionary = {}
	for i: int in 20000:
		var f: float = r.randf01()
		low = low and f >= 0.0 and f < 1.0
		seen[r.range_i(3, 7)] = true
	check(low and seen.size() == 5 and seen.has(3) and seen.has(7), "ranges stay inside their limits and reach both ends")

	# Frozen on purpose. If one of these moves, every existing save and shared seed changes with it.
	same(DeterministicStream.derive(4812, "HERO", 1).next_u64(), GOLDEN_STREAM, "golden: stream derivation has not changed")
	same(SeedManager.seed_from_text("townia"), GOLDEN_WORD, "golden: a word gives the same seed")
	same(SeedManager.seed_from_text(" 4812 "), 4812, "a number is used as it is")
	finished = true


func _heroes(root: int, n: int, noise: bool) -> PackedByteArray:
	var atlas: Array[DimensionData] = MultiverseGenerator.generate(root)
	var taken: Dictionary = {}
	var out: Array[Dictionary] = []
	for i: int in range(1, n + 1):
		if noise:
			var t: DeterministicStream = DeterministicStream.derive(root, "TOWER", i)
			for k: int in i % 7:
				t.next_u64()
			if i % 100 == 0:
				TowerGenerator.blueprint(root, 1 + i % 3, "Standard")
		out.append(MoebiusSummoner.summon(root, "Standard", "normal", i, atlas, taken).to_dict())
	return var_to_bytes(out)


const GOLDEN_STREAM: int = -827074818618520115
const GOLDEN_WORD: int = 6368021783963678879
