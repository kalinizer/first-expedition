# Art sample, fifth try: twice the pixels, six moods

Open `moods.png`, `before_after.png` and `screen_sizes.png`. Source: `tools/art_sample/v2/hero_faces.py`, on the pose of `hero_stance.py`. Not used by the game.

- The figure is drawn at 2 pixels per unit (328x372 canvas). The face is about 30 pixels wide instead of 15; eyes, brows and mouths are set by hand per mood.
- Moods: calm, warm, smirk, furious, afraid, grieving. A mood is six small entries in `MOODS`; the body does not change yet.

## Where the pixels are really seen (mock-ups, not the game running)
- 1440 lines and up: every pixel. 1080 lines: moods readable, softer. 720 lines: half the pixels are lost; only the general mood is left.
- `ArenaView.gd` lets the player pinch in to 0.55 of the distance, about 1.8 times larger, which would bring most of it back at 720.
- `Quality.gd` can draw 3D below full size; that would soften the faces again.

## Costs and limits
- Four times the pixels per frame, so four times the texture memory for the same number of frames. Not measured.
- Less chunky than the first reference. The two aims pull against each other.
- Every mood keeps the same confident stance; fear and grief need their own body language to be believed.
