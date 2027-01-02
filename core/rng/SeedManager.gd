extends Node
## Autoload. Holds the account's root seed and splits it into independent streams.

const STREAMS: Dictionary = {
	"HOME_WORLD": 0, "MULTIVERSE_ATLAS": 1, "HERO": 2, "TOWER": 3, "RELIC": 4, "RIVALS": 5, "CODEX": 6,
	# Prototype additions. Each needs a stream of its own so that it can never shift the seven above.
	"RAID": 7, "PROMOTION": 8, "SYNTHESIS": 9, "FORGE": 10, "LOBBY": 11, "DUEL": 12,
	"GIFT": 13, "COMPOSE": 14, "DIG": 15, "EVENT": 16, "SHOP": 17, "MOCK": 18,
	"CRAFT": 19, "DIG_USE": 20, "EVENT_CHOICE": 21, "PLANS": 22, "STORY": 23, "NATURE": 24, "DIMENSION": 25, "MINDS": 26, "CUT": 27, "LOOK": 28, "FACE": 29, "MISSION": 30, "RECALL": 31, "RANK": 32, "TRACE": 33, "ENGRAVE": 37, "ONE_WORLD": 38, "MASTER": 34, "SIDE_DOOR": 35, "NIGHT": 39, "TALK": 36, "TOWER_LOOK": 40, "TOWER_AIR": 41, "WARD": 42, "KIN": 43, "ELITE": 44, "BEFORE": 45, "LIFE": 46, "REMEMBER": 47, "REPUTE": 48, "FAIRY": 49, "COMPANY": 50, "VILLAGE": 65, "SEASON": 60, "SAGA": 66, "ANNALS": 67, "ERRAND": 68, "MOVE": 69, "ACCOUNT": 70, "MAP": 71, "PLACE": 72, "FORM": 73, "RUMOUR": 74, "CACHE": 75, "GROUND": 76, "PAIR": 77, "PARLEY": 78, "WISH": 80, "TAKEN": 81, "SURPRISE": 79, "MESH": 86, "LOST": 87, "WEATHER": 88, "WATCH": 89, "RIFT": 90, "COURSE": 91, "SALIN": 92, "SALIN_TOLD": 93, "THEFT": 94, "FATE": 95, "TOLDBOSS": 96, "OATH": 97,
	"WHY": 99, "BODY": 98,                                # by blow, from the fight's own seed: where on the body it lands. See Anatomy
	"WEARING": 100,                            # by face seed: the clothes somebody of StarLook is born to
	"VOW": 82,                                # by day: whether somebody swears something that morning, see Vows
	"WAYBACK": 83,                            # by trip: whether the way home is a way of its own, and why. See WayBack
	"ECHO": 84,                               # by day: whether a beaten boss stands there again, where, and which gap it has left open. See Echo
	"TESTROOM": 85,                           # by day: which side room opens and where; and one throw for each that is tried. See TestRooms
	"LID": 110,
	"TIC": 111,                                # by person: the habits they have at home, and who takes one up. See Mannerisms
	"YEAR": 113,                               # by day: what is said when a season begins. See Year
	"OUTLAND": 112,                            # by hour: what somebody says about new land. See Outland
	"HEARTH": 115,                             # by hour: evenings at the fire, the watch, the snow. See Hearth
	"REGARD": 116,                             # by hour: what they say and draw of the Master. See Regard
	"WEEK": 117,                               # by hour: carts, the long supper, the day of rest. See Week
	"BESTIARY": 118,                           # by hour: who draws a new kind of enemy. See Bestiary
	"WEEKLY": 119,                             # by week, from a root of its own: the floor that is the same for all. See Weekly
	"BOSSWAY": 124, "TRODDEN": 125,                            # by floor: what its boss is like, who says what of it. See BossWays
	"TRIP": 126,                               # by use: how somebody asks to turn back. See Trip
	"PEOPLE": 127,                             # by floor, 0 for the world itself: who built it. See Peoples
	"TWIST": 122,                              # by floor: what is wrong with it beside who lives there. See Twists
	"GOING": 121,                              # by hero: where they go through the last door. See GoingHome
	"SCENE": 128,                              # by hour: small moments at home. See Scenes
	"ODDITY": 131,                             # by fight: what is not right in the Tower. See Oddities
	"THEIRS": 130,                             # by fight: whose things one of them wears. See Theirs
	"FINDS": 129,                              # by floor won: what was in a pocket. See Finds
	"WORKS": 120,                              # by hour: small works, and old stories at the fire. See SmallWorks, Earlier
	"SELVES": 123,                               # by person and day: small things between people. See data/selves.json
	"LOSS": 114,                               # by person, place or dead: what loss leaves behind. See data/loss.json
}

var root_seed: int = 0


func set_root(value: int) -> void:
	root_seed = value


func get_stream(tag: String, index: int = 0) -> DeterministicStream:
	assert(STREAMS.has(tag), "Unknown stream: " + tag)
	return DeterministicStream.derive(root_seed, tag, index)


## Players type words as seeds, so any text works. Plain numbers are used as they are.
func seed_from_text(text: String) -> int:
	var t: String = text.strip_edges()
	return t.to_int() if t.is_valid_int() else DeterministicStream.hash_text(t)


func fresh_seed() -> int:
	return Crypto.new().generate_random_bytes(8).decode_s64(0)
