# Art bible

What the game looks like and why. How to draw and bake a figure is in `../ART_STYLE.md`; the interface is in `UI_SYSTEM.md`; the evidence is in `../research/`.
**Decided** means the owner chose it or the build already does it. **Target** means it is wanted and not finished.

## 1. Direction
Two worlds that never mix. The **citadel and the Tower** are warm, worn, textured and full of people. The **Master's client** is flat, cool and exact. The distance
between them is the story: someone alive, seen through a tool that lists them.

- Broad influence: Korean fantasy manhwa. Adult proportions, sharp hair, layered travelling clothes, serious faces.
- Original designs only. Nothing traced, no panel used as reference for a pose or costume, nothing recognisable from Pick Me Up or another series.
- Attachment and loss come first. When two choices look equally good, take the one that makes a person easier to recognise or harder to forget.

## 2. Pixels
| Thing | Density | Outline |
|---|---|---|
| People and goblins | 56 px a metre, a grown man is 128 px | darkest step of the ramp it borders, open where light falls |
| World: buildings and ground | photographed surfaces, 200 px a metre on buildings, see `../visual-style.md` | none; edges come from bevels and light |
| Portraits | painted, not pixels: 512 x 576, drawn once per person and mood | pencil under oil |
| Chieftain | 28 px a metre. **Target:** redraw at 56, keep the helm and cleaver | full black. **Target:** as people |

The world was pixels at 25 a metre until 30 December 2026. Matching 56 would cost about five times the texels, and at ward distance a figure pixel is already smaller than a screen pixel.
Think in clusters: anything thinner than one game pixel (8 drawing units) flickers. No dithering, no smooth gradients inside a figure, no single stray pixels.

## 3. Proportions
A man is seven and a quarter heads; women have narrower shoulders and a smaller jaw and are as adult. Hip above the middle, hands to mid thigh. Goblins are
70% of the height, hunched, long arms, big head. Nobody is drawn big-headed, at any size.

## 4. Faces and heads
- Turned 35 degrees. Eye line at half the skull, nose base .72, mouth .83.
- Small: two-pixel lash line, one bright iris pixel, brow, short mouth. Large: the portrait is painted from the same person's genes (`docs/research/engine_direction.md`).
- Faces come from numbers, so no two are the same. Head, brow, eye shape, jaw and nose differ, not only hair. Irises vary; blue is not the default.
- Eight expressions: neutral, happy, angry, sad, afraid, exhausted, hurt, determined. The face shows a true state from the rules, never a random mood.
- The portrait and the sprite are the same person: same hair shape, colours, scars and clothes.
- **The living are painted in oil over pencil on a dark ground. The dead are only the pencil, on paper.** Never mix the two.

## 5. Hair
Hair carries recognition at a distance, so it must break the skull's outline in front and behind. Draw three to five large locks with one shadow and one lit
band, not strands. Test: fill two heads black and tell them apart.

## 6. Clothes and armour
- Built in layers: undershirt, main garment, belt, one accent (scarf, sash or lining), boots. One dominant colour, one accent.
- A recruit wears what they were summoned in. Low rank is plain and mended, never identical.
- Cloth hangs from where it is held; folds start at belt, shoulder or elbow. Hems ragged or cut at an angle. Nothing closed to the ankle: it reads as a gown.
- Rank is a silhouette before it is a colour: each rank's shoulder plate has its own shape and sits on the shoulder in every pose.
- Metal is worn. The bright step is for an edge, not a face.

## 7. Colour
A figure uses 48 materials in ramps of five: outline, shadow, colour, lit, glint. Shadows lean to blue and violet, lights to yellow. The game swaps whole ramps,
so a drawing never relies on what a ramp looks like by default.

World: earth and timber in the lower ward, slate in the middle, pale stone in the keep. Firelight is orange, magic is cyan, the altar violet.
Order of value: sky darkest and quietest, ground in the middle, walls one step apart, people and what can be touched strongest.
Star colours are fixed (grey, grey, blue, violet, gold, orange, rose, white) and mean rank everywhere; no other use of them on a person.

## 8. Light
Upper left on figures, hard-edged shadow shapes, large and few. In the world one sun or moon plus lamps; up to 28 lamps light stone and people alike, so
someone at a fire looks warm. No blanket bloom: from high quality up a little glow round what shines. Glow belongs to fire, sigils and spells, and nothing else.

## 9. Places
- The lobby: round walled wards on a floating rock, each higher than the last, two more in ruins. One landmark each, since rings look alike from above.
- What is built, ruined or empty must be visible without a label.
- Every lantern on the plaza is one of the dead. Do not use lanterns of that shape for decoration.
- Tower floors: long low shadows and clutter at the edges; the ground under a fight stays calm so dark clothes read against it.

## 10. Movement
Idle 5 fps, walk 11, strikes 12, death 10. A strike is anticipation, one smear frame, then a held end pose. Squash and bounce are not used on people.
Weight comes from the hip and the lead foot. **Target:** sit, kneel and work poses, now idle figures sunk into the ground; a hand-set walk.

## 11. Effects
One shape an event: crescent for a cut, spark for a hit, ring for an order. A body flashes at most once in a quarter second, however many strike it.
At most seven numbers fly at once, hits on one body add up, and a number never covers a face or a name. Death gets a still frame and a framed notice, not an explosion.

## 12. Icons
- **Things in the world** (gold, bread, a sword) are pixel art, lit from the upper left, shown at whole scales.
- **Things the client does** (close, build, summon) are line signs in one weight and one colour.
- Never both for the same idea. An icon without a word needs an accessible name and must be one everybody knows.

## 13. Before a drawing goes in
1. Black silhouette, next to the three most similar.
2. At ward distance on a phone-sized picture, not only in a large crop.
3. Front and back; ready, idle, walk, cut, hit and death.
4. On its card and on Floor 1's ground.
5. Would somebody who knows the genre name another series when they see it? Then change it.
