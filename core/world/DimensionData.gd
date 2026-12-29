class_name DimensionData extends RefCounted
## Where somebody comes from. In accounts from before one seed was one world this is a whole dying world.
## In every newer account it is a town of the account's own world, and land, whole and speech are filled in.

var dimension_id: int
var world_name: String
var culture: String
var magic_system: String
var catastrophe_type: String
var catastrophe_text: String
## In-world hours until this world (or town) is gone.
var collapse_clock_ticks: int
var naming_phonemes: PackedStringArray
var palette_lut_seed: int
var land: String = ""            # "the Orrin Coast"
var whole: String = ""           # the world the town is in
var number: int = 0              # and the number the client files that world under
var speech: Dictionary = {}      # name sounds, colouring and dyes, in the shape of a culture of worlds.json
var jobs: Array = []             # trades people here have more often
var arms: Array = []             # weapons this world is known for
var ways: Array = []             # habits this world raises more often


## The world itself, whichever kind of account this is.
func of_world() -> String:
	return whole if whole != "" else world_name


## For a line on a screen.
func where() -> String:
	return "%s, %s" % [world_name, land] if whole != "" else "%s, Dimension %d" % [world_name, dimension_id]
