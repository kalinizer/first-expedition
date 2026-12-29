# Art sample: one hero, one goblin, in the reference style

## Verdict
**This is not 1:1 with the reference, and I do not think code-placed pixels will get there.** It reaches "readable, consistent indie pixel
sprite": the proportions, big eyes, oversized hair and sleeves, tinted outlines, hard shadows and signature props are there. The drawing
quality of the reference is not. A human pixel artist working by hand (Aseprite or similar) is what would close the gap. More rounds of
code would polish it, but the weak points below are drawing skill (gesture, anatomy, how shapes curve), which code does not supply.

The comparison with the reference, `side_by_side.png`, is not in the repository: the reference is somebody else's work. `tools/art_sample/compare.py` makes it.

## What is here
- Hero, a gravedigger: ash mane, teal coat, amber scarf and eyes, spade. 106 x 113 px in idle (with spade), 37 colours over all frames.
- Goblin, a hook-man: oversized rust hood, long ears, yellow eyes, reaping hook. 102 x 66 px in idle, 33 colours.
- Frames: idle 4, walk 6, attack 6, hurt 3, death 5. GIFs and 4x strips per animation, plus `*_sheet.png` and `*.json` (timings).
- Original designs. Nothing was traced or sampled from the reference; I only measured its pixel block (4 px) and character height.
- Source: `tools/art_sample/` (`python3 build.py`, then `python3 compare.py`). Faces and hands are literal pixel grids. Hair, cloth,
  limbs and props are hand-set vertex coordinates rasterised at 1x, posed per frame.

## Where it falls short
| | Reference | Sample |
|---|---|---|
| Gesture | Raised knee, twisted torso, a clear line of action | Side-on lunge; idle, walk and attack share one view angle and feel stiff |
| Anatomy | Thighs, calves and hips have volume and foreshortening | Legs are tapered tubes, often hidden behind coat and prop |
| Shading | Several tones per form, small shapes that explain the surface | Mostly flat colour plus one shadow shape; large areas are empty |
| Hair | Curved clumps that overlap each other | Fan of straight spikes; reads like cut paper |
| Outlines | Thickness and colour vary with the form | Uniform 1 px everywhere |
| One dominant colour | Red carries both characters | Goblin: yes (rust). Hero: weaker, the white mane competes with the teal |
| Animation | (still image, cannot compare) | Parts move but cloth and hair barely deform; walk legs read poorly |

Weakest frames: hero lying dead (reads as a pile), hurt (arm crosses the body), walk. Strongest: faces, the goblin, the attack wind-up and cut.

## In the real client
`fight_*.png` are the actual game at 1280x720 and 640x360. One hero (Unara) and all goblins use the sample; the other four heroes keep the
current art, so both styles are in one frame. Captured with `tests/ArtSample.gd` + `tests/ArtSampleCrowd.gd` through `runs/art_shots.sh`,
on a private copy of the project. `assets/` and game code are unchanged.

What the pictures show:
- **720p, 1 screen px per art px:** works; about the size of the current heroes. Faces read, but the "chunky" look is mostly lost,
  because nothing is enlarged.
- **720p, 2x (`2x_too_big`):** chunky, but the figures swallow the formation. Unusable with this camera.
- **640x360:** at 1x the sprites are twice as big relative to the field and crowd each other. Kept in proportion to the field
  (`half_scale_broken`) the pixels are thrown away and faces turn to noise.

## Decisions needed before any full redraw
1. **Pixel scale and camera.** The current arena has a perspective camera with changing zoom. This style wants a fixed whole-number scale.
   Either the camera changes, or the art is drawn at the size it is shown and loses the chunky blocks. I would fix this first.
2. **The crowd shader stretches sprites about 1.47x in height.** That breaks pixel art. The sample avoids it by facing the camera squarely.
3. **Render scale.** Quality below High draws 3D at 0.7 or 0.85 with bilinear upscaling, which would blur these (read in `Quality.gd`; not
   captured).
4. **Colour grade.** `Ink.dress` greys and darkens the whole picture, so colours in game differ from the sheets.
5. **Paper-dolls.** The game builds people from swappable heads, bodies and weapons. These are two single baked figures. In this style every
   variant has to be redrawn for every frame, or heroes must stop being mix-and-match. This is probably the largest cost.

## Not done or not verified
- No back view; the sample shows the front when a unit walks away.
- No rank gear, outline, see-through, mood or cast-shadow support in the test crowd (it draws a plain oval shadow).
- Name plates still sit at the old head heights and can cover her face.
- In game I saw idle, walk, attack and goblin death. The hero did not die, and I captured no frame I can confirm as hurt; those two are
  checked only as sheets and GIFs. Animation in motion was not watched in the client, only stills.
- Nothing measured on performance. The test crowd uses one draw per sprite, so it says nothing about the real cost.

## If you want to go on
I would hire or ask a pixel artist for **one** character (idle and attack) from these designs or their own, put it in through the same test
script, and compare. If that is out of budget, the honest choice is between this level and keeping the current art. I would not redraw the
whole cast at this level: it changes the style without being clearly better at fight size.
