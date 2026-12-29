# What people look like

Portraits only. The figures in the field follow `docs/ART_STYLE.md`.

- **Head first.** Heads carry the design: large clear eyes, fine nose, a jaw that narrows. These proportions are baked into everybody (`STYLE` in `tools/people/build_parts.py`), so a new face cannot leave the style.
- **Two tones and a line.** One light from the upper left, one shadow edge, ink round the shape. Small bumps on cheeks and jaw cast no shadow (`PersonParts._calmed`). The shadow under the jaw is painted.
- **Hair is broad flat locks that end in fine points.** The shape comes first; strands only show at the ends and as thin lines along the lock. Light falls on the whole head of hair, with one soft ring of shine, not on every lock by itself. No two locks the same length.
- **Plate is domed and has edges**: a rolled rim, rivets, bands that overlap down the arm. Steel is mid grey with a dark horizon in it, not white.
- **Women have their own middle** for jaw, chin and neck, softer and narrower, and use less of the range (`PersonLook._bones`).
- **Moods live in brows, lids and mouth corners**, and must read at the size of a card, about 130 pixels wide.
- **The living are in colour. The dead are pencil on paper.** Nothing else in the game uses paper.
- **Marks tell what happened:** scars, burns, bandage, eye patch, age.
- Not wanted: glossy skin, lens effects, perfect symmetry, everybody young, everybody pretty.
