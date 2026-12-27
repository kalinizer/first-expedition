# Checking performance on a real phone or tablet

Nothing in this repository proves frame rate. The tests are headless and the pictures come from a software renderer.
Do this once on the weakest device you care about, and again after any change to `render/`.

## Set up
1. In Godot: Editor > Manage Export Templates, install 4.8. Then Project > Install Android Build Template is NOT needed for a plain debug APK.
2. Project > Export > Add > Android. Set a package name of your own. Leave the renderer as Mobile.
3. Turn on USB debugging, plug the device in, and press the Android button at the top right of the editor (one-click deploy).
4. Debugger panel > Monitors shows the device's own numbers while the game runs.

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
