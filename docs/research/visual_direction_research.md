# Visual direction research

Tags: [V] page read through a summarising tool, [S] search summary only, [C] checked in code at `a957128`, [A] internal art and UI audits of `c705d6a`.

## Sources

All accessed 2026-12-29.

- https://www.chapterbrief.net/blog/pick-me-up-infinite-gacha-review
- https://myanimelist.net/manga/154587/Pick_Me_Up/reviews
- https://developer.android.com/design/ui/mobile/guides/foundations/accessibility
- https://gameaccessibilityguidelines.com/full-list/
- https://gamedeveloper.com/design/level-design-postmortem-sixth-street-zenless-zone-zero-
- https://docs.godotengine.org/en/stable/classes/class_resourceimportertexture.html
- [S] https://tips.clip-studio.com/en-us/articles/10927 (rim light layering)
- Project: `docs/ART_STYLE.md`, `HANDOFF.md`, `render/`, `tools/art/`.

## Findings

Verified only.

**Source work and craft**
- Reviewers widely praise action and expressive faces; some call the art fairly standard. [V, MAL]
- One blog describes clean, diagram-like system screens alternating with softer emotional panels, and deliberately plain one-star designs. [V, ChapterBrief, one small site]
- No analysis of the title's linework, cloth, hair, palette or architecture was found, and the researcher did not view the artwork. Do not claim a "house style".
- A hub works as a menu: functions need distinct, findable spots and controlled travel time. [V, Zenless developer postmortem]
- Android asks 3:1 contrast for icons and non-text elements and 4.5:1 for text. [V] Colour should not be the only carrier of essential information. [V, Game Accessibility Guidelines]

**Owner decisions and the build [C]**
- The owner asked for anime-style sprites with readable faces, distinct hair, clean lines and cel shading; this overrides the design document's art rules (`HANDOFF.md`). Only original designs.
- Camera: fixed 50 degree pitch, 30 degree lens, distance from 13 to 160 (`MasterCamera.gd`, `ThreeTerraceCitadel.gd`).
- The lobby is three round walled wards rising away from the camera, two dead wards, a lantern plaza and a ward map. Past distance 70 a tap picks a ward, not a person.
- People are now lit by up to 28 lamps sent to `billboard_palette.gdshader`, which closes the art audit's "people by a fire are unlit" finding.

**Art audit [A], sprites unchanged in the two lobby commits since**
- Strong: ten outfits that differ by shape and material, goblins, weapons, rank capes seen from behind, warm and cool ramps.
- Weak: rank 2+ shoulder plates read as a ball held before the chest; faces share one construction; heads and bodies are near-identical as black silhouettes except a few hairstyles; rank 1 and 2 look alike; the chieftain has twice the pixel size and a different outline from the people; portraits are the world head enlarged.

## Relevant examples

**On-screen size, computed, not measured.** A figure is 128 art px at 56 px per metre, scaled by 1.18 in the lobby (`CitadelCrowd.gd`), with the shader's height stretch and camera pitch applied. On a screen 390 dp (1080 physical px) tall:

| View | Camera distance | Figure height | Screen px per art px |
|---|---|---|---|
| Closest | 13 | about 37% of screen | about 3 |
| Ward | 46 | about 40 dp (112 px) | about 0.9 |
| Carrying | 88 | about 21 dp | about 0.45 |
| Whole island | 154 | about 12 dp | about 0.26 |

So faces read only when zoomed in. At ward distance a person is a silhouette plus colour. This also assumes full 3D resolution; see the medium preset in `technical_research.md`.

## Design implications

- Split the work by size. **Portraits** carry eyes, expression, cloth folds and rim light. **World sprites** carry silhouette, one dominant colour, one accent, one signature shape.
- Plain low-rank people with individual marks (scars, mended cloth, a keepsake) let history accumulate and serve attachment. Plain must still mean distinguishable.
- Keep the two visual languages the build already leans toward: a textured, warm world for people and a flat, cool Master client over it. The gap between them expresses who sees whom as data.
- Value order: sky darkest and quiet, ground mid, walls one step apart, people and interactables strongest. A bright hexagon sky competes with small figures.
- Each ward needs one tall landmark of its own, since round walled wards look alike from above.

## Technical considerations

- The camera never rotates, so which walls can hide people is known when the ward is built. Low front arcs are cheaper than any occlusion shader. A wall of height h hides about 0.84h of ground behind it at screen centre (computed from the pitch).
- The sheet stores material numbers. It must stay lossless, nearest-filtered and never `source_color`.
- Full 56 px/m world tiles would cost about five times the texels for little gain at phone size. [A]

## Recommendations

Opinion.

1. **Draw real portraits** from the same vector heads at 3 to 4 times the size with full eyes (`tools/art/heads.py`, `bake.py`, `ui/parts/Portrait.gd`). Faces cannot be delivered by the world sprite at ward distance, and portraits are where attachment can see them.
2. **Separate heads by silhouette:** bigger hair masses, shorter necks, two or three face constructions per sex (`heads.py`, `sets/hair.py`).
3. **Seat the shoulder plates** and give rank 2 a shape distinct from rank 1 (`sets/armour.py`). Check it on the title screen.
4. **Judge every change at ward distance on the phone,** not in a 7x crop.
5. **Redraw the chieftain** on the new rig at 56 px/m, keeping the helm-and-cleaver design, after the above.
6. **Keep the sky value well under the island** and fade it at the rim (`citadel_lattice.gdshader`, `citadel_air.gdshader`; not inspected visually here).

## Potential risks

- Every new pose or head grows a sheet that is already over 4096 px.
- Portraits much richer than sprites can feel like different people. Keep hair shape, colours and marks identical.
- The visual judgements come from crops and screenshots on desktop, not a phone.
- Blue translucent system windows and gold star rows are genre commonplaces and make a game look generic.
