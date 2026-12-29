# How people are drawn

The owner approved this look ("thats the style", keep improving it): Korean webtoon proportions as detailed pixel art. Adults, never big-headed.
It replaces the small sprites the design document describes; see docs/DEPARTURES.md.

## Proportions
A grown man is 1010 drawing units, 128 game pixels, seven and a quarter heads. Skull 400 head units high, eye line at half height, nose base at .72,
mouth at .83, the face turned 35 degrees. Shoulders two and a half to three head widths. Long legs: the hip is above the middle. Hands reach mid thigh.
Women: rig.WOMAN, narrower shoulders, smaller jaw, still adult. Goblins: rig.GOBLIN, 70% of the height, hunched, arms to the knees, big head, ears and jaw.

## From drawing to pixels
tools/art/ paints each figure flat and large with skia, then every pixel takes the colour that fills most of its cell. Nothing is scaled down or blurred.
- pen.py shapes and lines. mats.py the 48 materials. rig.py the skeleton: `pose(state, frame, back, build)`. pix.py pixels, clean-up, outline.
- parts.py shared pieces: limb, arm, leg, foot, hand, bracer, cloth, skirt, belt, scarf, pauldron, panel, tone.
- bodies.py the two reference outfits (coat, robe). heads.py faces, hair locks, stamps. held.py weapons and shields. monsters.py goblins.
- cast.py the list of parts. sets/*.py the wardrobe, one file per family, each with `register(cast)`. bake.py packs the sheet. compose.py shows a person.

## Rules
1. Colour only from `M.<ramp>[0..4]`. Step 2 is the colour itself, 1 its shadow, 0 outline and deepest shadow, 3 lit, 4 glint. The game swaps ramps, so never
   rely on what a ramp looks like by default: cloth = main garment, under = second garment, accent = lining, scarf, sash, lea = leather, steel, gold, glow, skin, hair.
2. Light comes from the upper left. Shadows are hard-edged shapes, large and few: one big shadow shape per form, then a small lit patch. No dithering, no gradients.
3. Think in clusters. One game pixel is 8 units: anything thinner than 8 units disappears or flickers. Buttons, buckles and trims are at least 9 to 12 units.
4. The far arm and leg sit one step darker (`far=True`).
5. Outline is automatic: the darkest step of whatever it borders, open where the light falls. Lines inside a figure are for overlaps only.
6. Cloth hangs from where it is held. Folds start at belt, shoulder or elbow and widen downward; no even pleats. Hems are ragged or cut at an angle.
7. Silhouette first. Fill the figure black: hair, shoulders, garment length and weapon must still tell people apart. Long coats are the exception; most
   outfits end at the hip or mid thigh and show legs and boots. Nothing closed and ankle-long: at fight size it reads as a gown.
8. Faces at figure size are set by hand (stamps in heads.py): lash line two pixels heavy, one bright iris pixel, serious brow, small mouth. Never round eyes.
9. Every part is drawn for the front and for the back (`s.back`), in all 68 frames. Check at least ready, idle, walk, the cut (weapon_swing 2, 4), chop 3,
   cast 4, hit, death 4, and both views.
10. Original designs only. Nothing recognisable from Pick Me Up or any other series, nothing traced or downloaded.

## Looking at it
    cd tools/art
    python3 compose.py /tmp/x.png body_tunic head_crop hair_crop main_axe off_round      # a person from any parts, 12 poses, twice the size
    python3 bake.py                     # redraws what is missing from the cache (a full redraw with "*" takes minutes), frames as listed in data/sprite_frames.json, then packs assets/sprites.png and .json
    python3 bake.py 'body_tunic*'       # redraws those parts
The cache does not notice changed code: name the parts you changed, or delete their files in tools/art/.cache.

## In the game
One byte a pixel: 0 empty, else material + 1. Palettes.gd gives each person 48 colours in three strips of 16. ModularSpriteAssembler draws the whole crowd in
one draw call. A part missing from the sheet is skipped; cast.BORROW lends another part's pictures until its own exist.
56 pixels to a metre (the small art had 28).
