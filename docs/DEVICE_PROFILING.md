# Checking performance on a real phone or tablet

Nothing in this repository proves frame rate. The tests are headless and the pictures come from a software renderer.
Do this once on the weakest device you care about, and again after any change to `render/`.

## Set up
1. In Godot: Editor > Manage Export Templates, install 4.8. Then Project > Install Android Build Template is NOT needed for a plain debug APK.
2. Project > Export > Add > Android. Set a package name of your own. Leave the renderer as Mobile.
3. Turn on USB debugging, plug the device in, and press the Android button at the top right of the editor (one-click deploy).
4. Debugger panel > Monitors shows the device's own numbers while the game runs.

### From the command line
`tools/dev/tablet.sh build`, `install`, then `run medium,high base,f3,f19 20`. It uses the preset "Android test", an app of its own beside the real one, so nobody's save is touched.
Godot 4.8 wants these for it: export templates, a Java 17, and from the Android SDK `platform-tools`, `build-tools/36.1.0`, `platforms/android-36` and `cmdline-tools/latest`. Their places go into the editor settings.
Xiaomi devices also want Developer options > Install via USB, and a tap on the screen for every install.

## What to measure
| Where | How to get there | Write down |
|---|---|---|
| Base, 8 heroes, zoomed out | fill the beds, wait a minute | FPS, Process time, Draw calls, Video memory |
| Floor 2 during the ambush | the busiest ordinary fight | same, plus the lowest FPS seen |
| Floor 3 after half health | boss, adds, sparks, telegraphs | same |
| Floor 3 while aiming | hold an arrow for two seconds | same |
| 15 minutes of play | patrol again and again | battery %, how warm it feels, FPS at the end |

Budget: 16.6 ms a frame for 60 FPS. Heat matters more than the first minute: many phones slow down after ten.

## If it is too slow, in this order
1. `Main.gd`: lower the 3D resolution only: `get_viewport().scaling_3d_scale = 0.75`. Interface text stays sharp.
2. `ThreeTerraceCitadel.gd` and `ArenaSet.gd`: turn off `sun.shadow_enabled`. Sprites already use cheap blob shadows.
3. Remove the point lights in `_build_lights()` one at a time.
4. If draw calls are the problem, look at the interface first: the world is under 10, the panels are most of the rest.

## iOS
Needs a Mac with Xcode and an Apple ID. Export > iOS, open the project in Xcode, run on the device, then use
Instruments > Game Performance for frame time and heat.

## Measured after the visual overhaul, 30 December 2026
Radeon RX 470, 1600×900, seed 4812, everything built, 14 people, one window at a time. **This table is a computer; the tablet is further down.** "Card" is the time on the graphics card. The interface is not counted in the calls.

| Level | Card, first terrace | Card, whole home | Calls (picture + shadow), whole home | Triangles, whole home | Textures | All video memory |
|---|---|---|---|---|---|---|
| low | 3.3 ms | 2.8 ms | 22 + 0 | 493,000 | 138 MB | 283 MB |
| medium | 4.8 ms | 3.9 ms | 22 + 7 | 892,000 | 161 MB | 305 MB |
| high | 7.6 ms | 7.0 ms | 22 + 7 | 1,886,000 | 211 MB | 392 MB |
| ultra | 9.8 ms | 10.1 ms | 22 + 9 | 2,516,000 | 304 MB | 485 MB |

- 60 pictures a second (16.7 ms): met on this card at every level.
- 30 draw calls: met up to high at home (29). Ultra has 31. Fights had 14 to 27.
- 24 MB of textures: **not met, by far.** It was 207 MB at high before this work. The number includes the figures, the interface and what the picture is drawn into, shadows among them.
- Proposed instead, not adopted: phone (medium) 160 MB of textures and 900,000 triangles; desktop (high) 220 MB and 2,000,000. To be decided once a phone has been measured.

## Measured on a tablet, 30 December 2026
Xiaomi 25097RP43G, Adreno 825, 3200x2136, 120 Hz, level medium, the preset "Android test". `tests/DeviceRun.gd` plays by itself. One device: nothing here says how a weaker phone does.

| Where | Before | After | Card | Textures | All video memory |
|---|---|---|---|---|---|
| Home | 28 fps | 60 | 14.4 ms | 268 MB | 449 MB |
| Floor 3 | 30 | 60 | not in the last run | | |
| Floor 19 | 28 | 60 | 12.8 ms | 248 MB | 392 MB |
| Floors 12, 13, 14, 16, 18, 20 | not measured | 60 each | 12.4 to 12.9 ms | 248 to 271 MB | 394 to 434 MB |

- **About ten minutes without a pause, 65 seconds a place:** 59.6 to 60.0 fps everywhere, 32 to 34 degrees at the battery, no thermal warning, 33 to 31% battery while on the cable. It was unplugged before the last two places. Fifteen minutes and more have not been run.
- Frames over 33 ms: 0 to 4 in a minute of fighting, 12 in a minute at home; the worst was 74 ms, when an hour strikes. It was 450.
- What helped most: Android's frame pacing library off (`project.godot`). Then a cap on the lines of the 3D picture (`Quality.LINES`), `Pace.gd`, clothes and portraits made beside the game, and no more than 60 pictures a second.
- On Adreno 8xx a picture drawn in 2D over the whole screen comes out with torn bands at the edges of the chip's tiles. Smoothed 2D edges cure it (`Quality.tears`). They cost about 80 MB on this screen, and are only used on those chips.
- 24 MB of textures is still not met. The number counts what the picture is drawn into, which on a screen this size is a large part of it.

