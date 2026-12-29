# Progress on the pasted briefs (audit, base v0.3, combat v0.3)

Working notes, so that the work can go on in a new sitting. Local commits only. Nothing is pushed or published without a yes.

## FIRST: the trailer (owner, 30 December 2026: "make the trailer now", in Godot or Blender, sounds made new or good free ones, everything approved)
- Script: `docs/trailer/TEASER.md` (22 shots, 60 s). Build it as a finished-looking animatic in Blender 5.3 (`blender`, EEVEE, two-tone shading, ink outline), people from the CC0 body toolkit (`BLENDER_USER_RESOURCES=../devtools/mpfb/user`), 1280x536 inside 1280x720, 24 fps, cut with ffmpeg. No AI pictures, voice or music. Only 6 GB of disk is free.
- Code goes to `../runs/film/`, frames to `../runs/film/out/`. The finished film goes to the owner with SendUserFile. Never commit the frames or the film (public repo) without asking.
- The base work below continues after it.

## Done
- **Tower follows the world**: `core/tower/TowerWorld.gd`, `data/tower_worlds.json`, test `x_tower_world`. Whole suite passed with it.

## In progress: base plans (generator version 2)
- `core/world/HomePlan.gd` + `data/base_archetypes.json`: six ways to lie, outlines, heights 2.5 to 5.5 m a step, buildings turned up to 35 degrees, corridors of 2 m, eight open plots, `faults()` as the validator. About half of all tries are good, 40 ms each, 40 tries before a fallback.
- `HomeMaker.VERSION` is 2. Accounts saved as `own:1:` keep their ground (`HomeMaker.row(root, 1)`), and so do the first settlement and 0.1 saves.
- `ThreeTerraceCitadel` lays a plan out: `FLOOR`, `OUTLINE`, `LINKS`, `_moves`, `moved()`, `turned()`. Buildings are modelled where the first settlement has them and carried by `CitadelKit.carried()`.
- Seen in the real client on nine seeds. **Not tested yet.**

### Next for it
1. `tests/cases/x_dimensions.gd` still expects version 1 rows (`rings`, `places`, constant heights): point the old checks at `own:1:` and add `x_base_plan` for 500 seeds in a row over all lands and endings, no faults, all six archetypes, distinct silhouettes.
2. Accounts with a plan start with NO spot for workshop, altar, quarters, arena, tactics, gifts. `CitadelState.spots_for/side_of_spot/partner`, `GameSession.upgrade_facility` and `BuildOverlay` still think in pairs: until they use `plot_needs`, a building bought there stands nowhere.
3. The camera's first view of the larger lower ward, night, and a phone-sized window.

## Then, in this order
- Ward states (LOCKED_RUIN, RESTORING, UNLOCKED), restoration costs, migration, ruin look, card, morning lines.
- Choosing plots with badges, `data/adjacency.json`.
- Combat: part targeting, intercept 1.8 m, quivers 18/12 and 2.2 s, footing, chains; then formation change for 15 energy, ground telegraphs.
- Sprites: four facings, 88 frames, hitstop, ramp shader.
- Audit: two traits, mentorship, gems, 5/6/7-star perks, house rules, nemesis, mutiny, arcs, hometowns; verdict on each in ROADMAP and DEPARTURES.
- Full suite, bot climbs, look, update GAME_OVERVIEW, HANDOFF, ROADMAP, DEPARTURES.

## Decided story, to be built later
- Somebody lives high up in the Tower (owner, 30 December 2026). First shown at the end of the teaser, `docs/trailer/TEASER.md`: an old hand and the fifth spoon, three notches in the handle, from the handcart on Floor 1. Not in the game yet, and who it is stays open. Never one of the player's dead.
