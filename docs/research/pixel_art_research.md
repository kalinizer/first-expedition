# Pixel art research

Tags: [V] page read through a summarising tool, [S] search summary only, [C] checked in code at `a957128`, [A] internal art audit of `c705d6a`.

## Sources

All accessed 2026-12-29.

- "The Pixel Art Tutorial", started by cure, Pixel Joint forum: https://pixeljoint.com/forum/forum_posts.asp?TID=11299
- Derek Yu, pixel art tutorial: https://www.derekyu.com/makegames/pixelart.html
- Pixel Parmesan, anti-aliasing fundamentals: https://pixelparmesan.com/anti-aliasing-fundamentals-for-pixel-artists
- Pedro Medeiros (saint11), tutorial index: https://saint11.art/blog/pixel-art-tutorials/
- [S] Medium "Pixel Grimoire" article on clusters (the site refused the fetch): https://medium.com/pixel-grimoire/how-to-start-making-pixel-art-2-bcd705cb04d7
- https://docs.godotengine.org/en/stable/classes/class_basematerial3d.html
- Project: `docs/ART_STYLE.md`, `tools/art/`, `render/shaders/`.

## Findings

Verified only.

**Clusters**
- A cluster is a patch of same-coloured pixels; its edge shapes its neighbours. A lone pixel usually reads as noise, with exceptions such as a specular glint or an eye on a tiny sprite. [V, Pixel Joint]
- Squinted at, a sprite should still show a few large light and dark clusters. [V, Yu]

**Jaggies and anti-aliasing**
- Jaggies are stray pixels or uneven segment lengths that break a line; even the progression of lengths first. [V, Pixel Joint, Yu]
- Manual anti-aliasing places in-between colours at steps, longer runs for longer segments. Too much blurs. [V, all three]
- Do not anti-alias the outer edge when the background is unknown. [V, Yu] Pixel Parmesan agrees it usually stays inside the sprite.
- On small sprites anti-aliasing can read as noise. [V, Pixel Parmesan]

**Banding**
- Pixel edges that line up side by side expose the grid. Named forms: an outline hugging its fill, thick staircase runs, bands one pixel apart, aligned 45 degree rows. [V, Pixel Joint]
- Yu describes banding as thick uniform colour bands that draw the eye to their edges, and suggests dithering. That is a broader description than Pixel Joint's alignment rule, and this project's style forbids dithering.

**Outlines and light**
- Pillow shading (rings following the shape, not the light) flattens forms. [V, Pixel Joint]
- Selective outlining: the sources disagree. Yu recommends it, lighter or absent where light falls. Pixel Joint treats anti-aliasing an outline into the background as bad practice unless the background is predictable, and distinguishes it from shading an outline by light direction. This project does the second.

**This project [C]**
- `tools/art/pix.py` paints at 6x, takes the majority material per pixel, removes pixels with no matching neighbour (`clean`), then outlines in the darkest step of the bordering ramp, open on the upper left (`edge`).
- `mats.py`: five steps per ramp, shadows toward blue and violet, lights toward yellow.
- `ART_STYLE.md` asks for hard large shadows, no dithering, no gradients, silhouette first, hand-set face stamps.

### Not verified: search summaries only

- The Medium article is reported to advise as few clusters as possible and no one-pixel clusters. [S]
- saint11's index page named an outlines tutorial only by image file name; no statement from him on clusters or banding was verified.

## Relevant examples

- `clean()` removes an orphan only when **no** neighbour shares its colour, diagonals included, so diagonal single-pixel chains survive. That is often right for hair strands and lashes, and it is where noise would come from.
- Majority-vote downsampling prevents blurred intermediate colours, but it cannot choose segment lengths, so curved outlines of hair and capes are the likely place for jaggies.
- Flat ramps drawn as concentric shapes can produce banding against the automatic outline, especially on narrow limbs.

## Design implications

- The pipeline already enforces several rules by construction: limited palette, clusters, light-aware outline. The remaining quality comes from the vector shapes and hand-set stamps, so fix drawings before adding filters.
- Anti-aliasing should stay internal and optional, if used at all: figures stand on varied ground and lamp light.
- A rule worth adding to review: inside an outline, shadow edges should cross it at an angle and not run parallel one pixel in.
- Below one screen pixel per art pixel (the ward view), clusters of one or two art pixels vanish or shimmer. Design identity features at 4 art px or larger.

## Technical considerations

- The shader averages four samples when a sprite is smaller than the screen grid (`billboard_palette.gdshader`), which keeps faces from turning to grit but softens one-pixel detail.
- The sheet must remain lossless and nearest-sampled; its numbers are not colours, so mipmaps of the raw values would be meaningless.
- Palette swapping changes ramp contrast, so check silhouettes and faces with the darkest and lightest palettes, not only the default.

## Recommendations

Opinion.

1. **Add a lint to `tools/art/bake.py`** that reports, per part, orphan-like diagonal pixels and long runs parallel to the outline. Report only; a person decides.
2. **Add a contact sheet of black silhouettes and one of ward-distance downscales** to `compose.py`, and review both before any rebake.
3. **Keep no-dither.** At fractional scale on a phone, dithering would shimmer. I prefer hard shapes for that reason; a static portrait at integer scale could take light dithering, and I doubt it is needed.
4. **Fix faces at the source stamps** in `heads.py`: vary brow, eye shape and mouth.
5. **Keep the outline open on the lit side,** and test it against the brightest ward floor.

## Potential risks

- The tutorials address hand-placed sprites at smaller sizes than 128 px figures; some advice may matter less here.
- Automated cleanup can erase deliberate single pixels such as eye glints.
- A lint can push art toward uniformity.
- Sheet checks were not rerun for this document; visual judgements are the audit's.
