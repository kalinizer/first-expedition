# Making more, without starting from scratch

**A new person:** nothing to do. Every summoned recruit has a face.

**A particular person:** run the project from Godot, open anybody's page, Person, Tool: change their face. Players do not have this button. Design, Copy DNA, paste it as `dna` in `characters/<ID>/identity.json`.

**A new hairstyle, beard or outfit**
1. Add one `add("name", [...])` in `tools/people/hair.py`, or an outfit in `clothes.py`. Locks are described by where they start and end on the skull, so they fit every head. A lock is a flat strip that ends blunt; the shader (`parted` in `person.gdshaderinc`) cuts it into strands. Surfaces must face out, or a part is painted as if seen from behind.
2. Hair: add the name at the end of `Dna.PICKS["hair"]`, and its figure in `Dna.SPRITE`. Beards: end of `PICKS["beard"]`.
3. Rebuild, about 35 s: `python3 tools/people/build_parts.py`
4. Import, then run `x_dna`. It builds every hairstyle and fails if a part is missing.

**A new slider:** one line in `Dna.GENES` (at the end), one in the table in `PersonLook._bones`, and its two shapes in `PAIRS` in `build_parts.py`. The designer shows it by itself.

**A new mood:** one line in `PersonLook.MOODS`.

**Needed to rebuild** (not to play): Python 3 with numpy, and the base head and shapes from the MPFB 2 add-on for Blender. Point `MPFB_DATA` at its `data` folder. Blender itself is not used.
