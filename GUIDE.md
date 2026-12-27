# The First Expedition: how to open it, play it, and overrule me

Prototype 0.1 of your design document: one settlement, eight beds, three floors, one boss, and nobody comes back twice.

## Open it

You need **Godot 4.8 stable**, the standard version (not .NET). It is free from godotengine.org.

1. Unzip `first-expedition.zip` somewhere permanent.
2. Open Godot, press **Import**, choose `project.godot` in the unzipped folder, then **Import & Edit**.
   The first import takes a few seconds.
3. Press **F5** (on a Mac, **Cmd+B**), or the play button at the top right.

It runs the same on your MacBook and the CachyOS PC. No add-ons, no plugins, nothing else to install.
For the MacBook, take the macOS arm64 download.

To try it with touch on the Xiaomi Pad, either export it from Godot (`docs/DEVICE_PROFILING.md` has the steps), or install Godot's own
Android editor from the same download page and import the project there. I have not tried either.

## Your first ten minutes

1. **Register** with any word as the seed. The same word always gives the same people and the same floors.
2. **Summoning Plaza**: summon five. That is what 5,000 gold is for.
3. Hold someone, then drop them on the **Training Yard**, **Smithy** or **Mess Hall**.
4. **Tower Expedition**, Floor 1. Two of your first five are old enemies and will not stand together.
   Press **Duel** beside the name to settle it.
5. During a fight:
   - **Drag** from your people to where you want them. Time slows while you aim. It costs energy.
   - **Tap the ground** for a flare. It ends panic and hardens whoever stands in it.
   - **Evacuate** (press twice) opens a door for four seconds. Whoever is not through it is gone.
6. **Keep 80 energy in reserve on Floor 3** if you want to be able to leave. Orders and leaving compete for the same bar.
7. Afterwards there is always a report, and usually one decision.
8. **Wait until dawn** passes the night. Two or three days of drills and patrols before Floor 3 make the difference.

On a computer: the left button is your finger, the wheel zooms, the right button pans.
On a touchscreen: two fingers pan and pinch. One finger never moves the camera.

**The Chieftain:** a red circle or bar is about to hurt. Drag people out of it. The gate shield soaks hits from the front, so send
someone round the back, or break it. Below half health it roars, and frightened people freeze. That is what the flare is for.

## What I decided where the document disagrees with itself

| Topic | The document says | I used | To change it |
|---|---|---|---|
| Beds | 8 in the gate, 20 in Part II and Node 3 | 8. A ninth person sleeps on the floor, everyone suffers, and summoning stops until you make room | `housing_cap` in `data/facilities.json` |
| Sprite tilt | 0 in Part V, 22 degrees in Node 8 | 0, with a correction (see below) | `backward_tilt_rad` in the billboard shader |
| Time | 1 real hour = 3 in-world hours, but Node 7 says 1 minute = 1 hour | 1:3, plus a **Wait until dawn** button | `RATE` in `core/time/DilationClock.gd` |
| Floors | "Floors 1 to 20" in a title, 1 to 3 in the steps | 1 to 3. The file keeps its name | `data/floors_1_20.json` |
| Psychology | three axes or five attributes | Five stored. Fear and obedience are worked out when needed | `core/hero/Psyche.gd` |
| Levy | needs exactly 0 gold | Fewer than three able fighters and less gold than one summon. With 1 gold you would be just as stuck | `levy_available()` in `core/GameSession.gd` |
| Refusal | Node 6: fear above loyalty refuses. Part IV: loyal people obey while afraid | Both hold: high loyalty is what keeps loyalty above fear | `judge_order()` in `core/hero/Psyche.gd` |
| "4.8 LTS" | also "no LTS" | Godot has no LTS. 4.8 stable did come out on December 10, 2026 | |
| Dispatch contract | one a week, and one every 3 days | 3 days. Switched off anyway | `core/endgame/TraineeDispatch.gd` |

**Numbers I changed to fit three floors:**
- Skill fusions need fewer repetitions. The document's figure sits beside mine in `data/skills.json` as `design_count`.
- Synthesis gives half the listed 35 to 60%. At full strength one sacrifice beat eight levels.
- Facilities are already built. Their full-game prices are not charged.

## Two mistakes in the document's shader

1. It marks the sprite sheet `source_color`. That sheet stores palette numbers, not colours, so the engine would convert them and every
   colour would be wrong. I removed the hint.
2. Upright sprites seen from 50 degrees above are squashed to 64% of their height. I kept them upright, as the gate says, and draw them
   taller by nearly the inverse. `docs/upright_compare.png` shows both.

I also gave the whole crowd one colour texture instead of one per person, because separate ones would break the single draw call.

## What is in, and what is not

**In:** everything the gate lists, plus saves that survive a forced shutdown, offline catch-up, weapon wear and shattering, engravings,
skill fusion, dying homeworlds, the self-aware recruit, sound effects, and the emergency levy.

**Left out on purpose, because the gate does not ask for it:** Floors 4 to 100, stone fusion, gifts, the combat shop, pre-battle drawing,
excavation, scavenged weapons, rankings. The later features have switched-off entry points in `core/endgame/`.

**Art:** kenney.nl, itch.io and quaternius.com were blocked from the machine I built on, so I used none of the packs in Part XIII.
Characters, tiles, icons and sounds are generated by the scripts in `tools/`, which you can edit. Fonts are Barlow and JetBrains Mono,
both under the SIL Open Font License; the licence files are in `assets/fonts/`.

## What I tested

TESTRESULTS

**Not tested:** any phone or tablet, frame rate on real hardware, a Mac, and how the sounds actually sound. I could not listen to them.

## Run the checks yourself

```
godot --headless --path . --import
godot --headless --path . --script res://tests/HeadlessSuite.gd
godot --headless --path . --script res://tests/Soak.gd -- 10 Standard
```

## Before you ever publish it

*Pick Me Up*, Moebius, Townia, Iselle and the rest belong to the novel's authors. Every such name is in `data/names.json`.
A public release needs your own names, and your own premise too, because swapping words does not make the story yours.
