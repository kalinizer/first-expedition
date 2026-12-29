# HANDOFF: read this first

A Godot 4.8 game, written in typed GDScript. You are the Master behind a phone client: you summon people who cannot be replaced, house and
train them in a three-terrace settlement, and send five of them into a tower. You give orders, they decide whether to obey, and the dead stay
dead. The design is the owner's own document: `docs/DESIGN_DOCUMENT.md`. Prototype 0.1 (its Part XVI gate) is finished. We are improving it.

## Paused here (29 December 2026, by the owner)
The owner said "pause". Everything is saved as it stood; nothing was tested again after the pause. Start again only on their word.

**Continue from `w-manhwa`, not from `work`.** It holds `work` plus `w-screens`, `w-world`, `w-combat` and the new character art. Last test run: 765 checks
passed, 3 failed, all three about the character sheet (two of those tests have been changed since for the new sheet format, not run again; the third waits
for the art below). Each `x-*` branch starts from `w-manhwa` and should be merged into it.

| Branch | Holds | State |
|---|---|---|
| `w-manhwa` | Webtoon-style people as pixel art, 128 pixels tall, on one skeleton with 68 frames from the front and the back; the generator in `tools/art/`; the guide in `docs/ART_STYLE.md` | Works in the game with two outfits, two hairstyles, sword, staff, cleaver and one goblin |
| `x-cloth` | Tunic, vest, apron, rags, dress, leather | Finished |
| `x-armor` | Mail, plate, rank gear 2 to 6, capes, runes, wear and blood | Finished |
| `x-heads` | Thirteen more hairstyles with their own faces, six marks | Heads done; large portraits half done, uncommitted at the pause and saved as they were |
| `x-held` | Eleven weapons, four shields, the slash light | Drawn; last save also holds a packed sheet that should be packed again |
| `x-monsters` | Goblin family, the boss Moggash redrawn | Goblins done, boss half done (his sheet and `bake_boss.py` were in progress) |
| `x-base` | A base about twice as large, camera farther out | Half done, one unfinished save, never tested |
| `x-fight` | Fight camera farther back, wider surroundings, name tags off the faces, heavier blows | First pass committed |
| `x-wounds` | Wounds with cause and grade, sealed saves so death cannot be copied back, grief; screens for farewell and infirmary | Rules committed, the two screens half done. Also contains an early merge of `x-screens` |
| `x-screens` | Hero cards, title, people list, war table, settings | Several screens committed, five in progress at the pause |
| `x-systems` | `docs/GAPS.md` (document against code), talent, rivals, dispatch, fairy, named weapons | Three pieces committed |
| `w-anime`, `w-mon` | The first pixel anime style | **Turned down by the owner** as childish. Do not use |

Next, in order:
1. Merge the `x-*` branches into `w-manhwa` (likely conflicts: `core/GameSession.gd`, `ui/`, `assets/sprites.*`). Then `python3 tools/art/bake.py` packs the sheet;
   it needs `skia-python`, numpy and Pillow. Two things to fix in `bake.py` first: an empty frame should be stored at 0, 0, and a weapon that dips below the cell should be cut off.
2. Run the import and the suite, then the kill test and the balance soak.
3. Finish what is half done above, then a playable build with a video and old and new pictures.

What the owner asked for and does not have yet:
- **Depth of mechanics first**: "focus on mechanics and everything before we expand the floors", "focus on the depth gameplay and everything". The list is `docs/GAPS.md` on `x-systems`.
- Everyone in the approved style ("thats the style", keep improving it). Point 7 further down is out of date: Korean webtoon proportions as pixel art replaced anime.
- A bigger lobby (the base), and the camera a little farther out in fights and at the base.
- Injuries and permadeath that are visible and need real recovery.
- A list of what the document asks for: done, half done, not started.
- One reading of `kalinizer/moebius-first-expedition` for code worth reusing, and telling the owner what was taken. Only its file list has been looked at. Leave that repository unchanged.
- Still no new floors.

## What the owner has decided, in order
1. Build Prototype 0.1 from the document, using subagents. Done, on `main`.
2. "looks fine ig but keep on improve it according to the specs", then "improve everything".
3. **No floor work at all.** Floors 1 to 3 stay exactly as they are, as the place to try mechanics. No new floors.
4. **Sprites and UI come first**, mechanics beside them.
5. The next build must come with old and new pictures side by side, a playable zip and a short video.
6. The owner prefers this build over another agent's attempt (`moebius-first-expedition`). A piece of it may be reused if it is clearly better.
7. Sprites should look like anime: readable faces and eyes, distinct hair, clean lines, cel shading. This wins over the document's art rules.
   Original designs only, nothing traced from the novel, the webtoon or another artist. The style is shown to the owner on one hero and one
   enemy before every sprite is redone.

They want direct answers, criticism when it is deserved, tested claims only, and nothing that looks generically AI-made.
Where you disagree with the document, keep the document's rule and note it in `docs/DEPARTURES.md`.

## Branches
| Branch | State |
|---|---|
| `main` | Prototype 0.1, playable. 384 checks pass. Plus this file and the contract |
| `work` | Everything below merged together. The newest work is on `w-manhwa`, see "Paused here". See "State of `work`" |
| `s1-systems` | Done. Gifts, stone composition, workshop, ruins, terraces, sparring, rankings, morning and night events, home world. 510 checks pass |
| `s1-combat` | Half done. Setup with plan and mock side, places around a target, shop, barricades, ground weapons and boss parts started. 388 pass |
| `s1-sprites` | Art done to a first good state: 64 px people, new monsters, lighting on sprites, outline and see-through options. 384 pass |
| `s1-arena` | Mostly done: lighting, ground, effects, eight looks. Not merged with the new sprites. 384 pass |
| `s1-base` | Mostly done: three terraces, day and night, facilities in three states, ruins, crowd. 507 pass |
| `s1-uibase` | Screens built, tests unfinished. 572 pass, 4 fail |
| `s1-uifight` | Screens and sound built: tactics table, mock battle, shop tray, boss parts, music. 563 pass |

The `s1-*` branches are kept as history. Do not build on them.

## State of `work`
All seven parts are merged and the suite passes (643 checks). Split now, each on its own branch from `work`:
- `w-anime`: the anime sprites (`tools/sprites/`, `tools/gen_sprites.py`, `render/hero/`, `ui/parts/Portrait.gd`).
- `w-combat`: finishing the mechanics in fights (`core/combat/`, `tests/Overlap*.gd`, `tests/Soak.gd`, `tests/Bot.gd`).
- `w-screens`: every screen, the fight controls, icons, type and motion (`ui/`, `Main.gd`, `tools/gen_icons.py`).
- `w-world`: base and arena drawing, draw calls, frame cost (`render/` except `render/hero/`).

## Next steps, in order
1. Merge those four when they are green. 2. Old and new pictures side by side. 3. A playable build with a video.
4. Go through `docs/STAGE1_CONTRACT.md` again for whatever is still thin.

## Set up
- **Godot 4.8 stable**, standard version, from godotengine.org. No add-ons. `godot` must be on the PATH for the scripts.
- Open: `godot --path . --import` once, then `godot --path .`
- Check, in this order, after every change (exit code 0 needed, and any engine warning fails the suite):
  ```
  godot --headless --path . --import
  godot --headless --path . --script res://tests/HeadlessSuite.gd
  ```
- Pictures of the real client, driven by real touch events: `tools/dev/shot.sh plan.txt out_dir [WxH]`. `tests/Drive.gd` explains the plan
  lines. On Linux without a screen it needs `xvfb-run` and a software Vulkan driver (Mesa lavapipe).
- Balance: `tools/dev/soak.sh 7` plays 28 simulated accounts. `tests/kill_test.sh` kills the game mid-save and compares.
- Art is generated: `tools/gen_*.py` need Python 3, numpy and Pillow. Edit the scripts, not the PNG files.

## Where things live
- `core/`: the whole game with no scene. `GameSession` holds one account and every command. `GameState` (autoload) wraps it and saves after
  each command. `CombatSimulator` runs a fight in fixed 0.05 s steps.
- `data/*.json`: every number, name and line of event text. `data/names.json` holds the proper nouns.
- `render/`: draws what `core/` says. `ui/`: screens. A rule in either folder is a bug.
- `tests/cases/`: one file per area. `tests/fixtures/`: two saves written by 0.1, which must keep loading.
- `docs/STAGE1_CONTRACT.md`: the 22 gaps against the document, and the names all parts agreed on.

## Traps
- `assets/sprites.png` stores palette numbers, not colours. Never mark that sampler `source_color`.
- All chance in `core/` comes from `DeterministicStream`. Never use `randf()`, `randi()` or `hash()` there. A new kind of chance needs a new tag.
- Whatever changes a fight's outcome must be in `CombatSimulator.to_dict()`, `CombatUnit.FIELDS` or `HeroData.FIELDS`.
- A `--script` main script cannot name autoloads or classes that use them. Load a second script from it, as `tests/Drive.gd` does, or it hangs.
- Full-screen controls need `set_anchors_and_offsets_preset`, not `set_anchors_preset`.
- Upright sprites seen from 50 degrees look squashed. `fit_to_pitch` draws them taller. `docs/upright_compare.png` shows why.
- Morning events arrive through `decision`. Any code that passes time must be ready to answer one.

## Where the document contradicts itself
`GUIDE.md` has the table with what was chosen and which file changes it: beds, sprite tilt, clock, levy, refusal, dispatch.

## Not known
Never run on a phone, a tablet or a Mac. Frame rate unknown. Nobody has listened to the sounds. The names come from someone else's novel: a
public release needs its own names and premise.
