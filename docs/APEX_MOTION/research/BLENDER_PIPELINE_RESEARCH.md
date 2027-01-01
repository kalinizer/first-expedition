# Blender pipeline research (E)

Checked 2027-01-01. Nothing was downloaded. Blender and Godot were not run, so no claim here is tested in the game.
"Read" means I read the page or source file. "Conclusion" means it is my inference. Sources are in `refs_E.jsonl` (ids like E01).

## Five findings that should change the pipeline, in order

1. **Every clip is very likely read one frame (33 ms) early.** Our GLBs start at t = 1/30 s (checked in man, woman, goblin, hob, chief and wolf). Godot fills the time from 0 with the first value (E18, `trimming=false`). So `k.start` is 0, while `moves.py:224` writes spans as `(st0-1)/30`.
2. **Godot removes animation keys on import, and our settings do not turn that off.** `optimizer/enabled` is true by default and `_subresources={}` (E19, E20). The error it adds is unmeasured.
3. **Nothing checks the frames between drawings.** Second hand and feet are solved only at the drawings, then bones interpolate one by one. A check script over every 30 fps sample would show how far they drift (conclusion from `moves.py`; not measured).
4. **CMU is the only large free library of recorded movement I found that clearly allows a commercial game with a public repository** (E01, E02). It has almost no weapon work: 3 swordplay takes, no spear or shield by name (E04).
5. **Retargeting needs no paid add-on and fits the existing export list.** A baked clip can be fed into `keyed` in `moves.py` as one entry per frame. The work is in feet, hands, timing and root, not in the transfer.

## 1. Movement libraries

The project's own rule (`docs/licenses.md`) is "CC0, public domain or our own work". A CC BY library would be legal but breaks that rule unless the owner changes it.

| Library | Licence, the sentence | Use for us | Raw files in public repo | Format, size, skeleton | Sword / spear / shield / fall / get-up / limp |
|---|---|---|---|---|---|
| CMU (E01-E04) | "The motion capture data may be copied, modified, or redistributed without permission." Home page: "You may include this data in commercially-sold products, but you may not resell this data directly, even in converted form." | **Yes** | Yes (not resold) | ASF/AMC 120 Hz; BVH by cgspeed, about 1.6 GB in 17 zips. Finger data is to be ignored | 3 swordplay / none / none / some, mostly acrobatic / yes / yes ("hurt right leg", "Walk Wounded Leg") |
| Quaternius UAL 1 and 2 (E05, E06) | "(CC0 License)" | **Yes** | Yes | FBX, GLB, Blend. Free zips 15 and 17 MB. Own humanoid rig. Hand-keyed, not recorded (E06 FAQ: "handmade") | sword yes / not seen / not confirmed / "Fall" yes / not confirmed / not confirmed |
| KayKit Character Animations (E07) | "Free for personal and commercial use, no attribution required. (CC0 Licensed)" | **Yes** | Yes | FBX, glTF, 14 MB free. Own rigs | one and two handed melee, blocking / not named / not named / death / not confirmed / not named |
| Mesh2Motion (E08) | "The art assets (3d models, rigs, animations) are all licensed under CC0." | **Yes** | Yes | GLB in its repository, size not checked | not checked |
| 100STYLE (E09, E10) | Zenodo licence field: `cc-by-4.0` | **Yes with credit** (breaks our rule) | Yes with credit | BVH 1.47 GB; one actor, locomotion in 100 styles | none (locomotion only; styles named ShieldedLeft/Right, content not checked) / no / no / **LimpLeft, LimpRight, DragLeftLeg, DragRightLeg** |
| ACCAD (E11) | "licensed under a Creative Commons Attribution 3.0 Unported License" | **Yes with credit** (breaks our rule) | Yes with credit | BVH, C3D; size not stated | not checked |
| LAFAN1 (E12) | CC BY-NC-ND 4.0: "produce and reproduce, but not Share, Adapted Material for NonCommercial purposes only." | **No** | No for us | BVH, 30 fps, 144 MB, 4.6 h | has fall and get up, push and stumble, fight; none usable |
| Bandai Namco 1 and 2 (E13) | "CC BY-NC 4.0" | **No** | No for us | BVH, repository about 309 MB | n/a |
| SFU (E14) | "The data cannot be used for commercial products or resale, unfortunately." | **No** | No | BVH, FBX, C3D | n/a |
| Mixamo (E15, E16, E17) | FAQ: "royalty free for personal, commercial, and non-profit projects". Adobe General Terms 3.6: a "non-sublicensable" and "non-transferable license to use the Content Files to create your end use" | In a shipped game yes; **for this repository no** (conclusion) | No (conclusion). A public forum question on exactly this got no official answer in the visible replies. The Mixamo Additional Terms PDF I could not read | FBX, per clip, needs an Adobe account | has much; not checked clip by clip |
| Truebones (E21) | "Re-Distribution or ReSale of Truebones in .FBX, .BVH or i-Motion formats is strictly prohibited" and "Please provide credit" | In the game yes; **public repo no** | No | FBX, BVH. A third-party catalogue says the free ZOO is now paid; not verified | not checked |
| Rokoko free library (E22) | No licence text found for the library. Product page offers "100 free mocap assets" after sign-up; the site's Terms of Service do not mention the library | **Unclear** | Unclear: treat as no | FBX etc. through Rokoko Studio, needs an account | not checked |

Left out because I could not open an official page: HDM05 (the server refused), AMASS and others of its kind (not looked at).

Points to weigh:
- The two CMU sentences differ in tone. The FAQ is unrestricted; the home page forbids direct resale. A free public repository is not resale (conclusion). Keep CMU files in their own folder with CMU's wording and credit line, and do not put our own licence over them.
- `mocap.cs.cmu.edu` did not answer today. The quotes are from web.archive.org snapshots.
- A smaller alternative to committing any source file: keep BVH outside the repository and commit only the baked GLB. That helps with size. It does **not** cure an NC or a no-redistribution licence, because the baked clip is still that material.

**Recommendation.** Take CMU for get-ups, wounded walks and a few falls, and Quaternius/KayKit CC0 as a source of poses and timing for weapons. Keep the weapon clips our own. Ask the owner before downloading: CMU is the 1.6 GB case, but only a few zips are needed (directories 76-80, 111 and 139 fall in the 94, 107 and 87 MB zips). I do not know whether CMU's get-ups look right for armoured people at our size; that needs looking.

## 2. From BVH/FBX to the MPFB skeleton, headless

**Problem.** Source and target differ in bone names, rest pose, proportions and frame rate.

**Method** (standard rest-relative transfer; conclusion, write it and test it):
1. Set `S.render.fps=30` **first**, then `bpy.ops.import_anim.bvh(filepath=..., use_fps_scale=True, global_scale=...)`. `use_fps_scale` is False by default, so a 120 Hz CMU take would otherwise play four times too slow (E23).
2. A hand-written map of about 22 bones (pelvis, 3 spine, neck, head, clavicles, arms, legs, feet, toes). Skip fingers; keep our grip curl.
3. Per bone, per frame, in armature space: `D = R_src(f) · R_src_rest⁻¹`, then `R_tgt(f) = D · C · R_tgt_rest`. `C` is a once-computed rotation that lines the target's rest direction up with the source's (T pose against A pose). Solve parents before children.
4. Pelvis position: source pelvis motion times (our leg length / source leg length).
5. Read `(rotation_quaternion, location)` per bone into the `ps` list of `moves.py:215-224`. No constraints, no bake operator, no add-on.

If constraints are preferred, Blender has `bpy_extras.anim_utils.bake_action` (E24). Older retargeting scripts found online use `action.fcurves`, which **Blender 5.0 removed** (E25); we run 5.3.

Godot can also retarget on import (BoneMap, Rest Fixer, E26). I would not use it: our weapon, shield and nock bones are computed in Blender.

**What breaks and the repair**

| Breaks | Why here | Repair | Measure |
|---|---|---|---|
| Wrist and forearm pinch | Our `man.glb` has no twist bones | Split the hand's twist about the forearm axis, give half to `lowerarm` | Twist angle per frame, limit below |
| Feet slide or sink | Leg proportions differ, goblin especially | Mark planted frames, two-bone IK with the existing `two()` in `kit.py`, blend in and out. Kovar et al. describe the full version, including knee popping (E27) | Skate and penetration below |
| Second hand leaves the shaft | Transfer copies angles, not contact | After transfer, IK the off hand to the shaft line, as `strike()` already does | Distance to shaft line |
| Clavicle and shoulder look wrong | Rest directions differ | Fix `C` per bone; damp clavicle to half | Look at it |
| Blow lands at the wrong time | `LANDS = 4/12` s and 7/12 s length are fixed by the game | Time-warp: source contact frame goes to frame 10, ends to 0 and 17.5 | Tip speed peaks at frame 10 |
| Figure travels | The rules own the position | Remove horizontal pelvis motion (subtract a smoothed XY path), keep height. Store the path in `<kind>.json` only if a step into the blow should follow it | End pose stays within the footprint |
| Noise, drifting fingers | Raw takes | Cut short spans; drop finger tracks | Jump check |

**Cost.** One script, about a day of tries (a guess). Nothing at run time. Recorded clips add keys: 30 per second per bone against a few per drawing now.
**Limit.** A retargeted clip will not match our drawn key-pose style by itself. Reducing it to 6-16 picked drawings and passing those through the existing path keeps the style and may be the better first trial. It also loses most of the recorded weight, so compare both.

Rigify: leave it. It adds controls for posing by hand, and we pose with numbers (conclusion).

## 3. Checks that find a bad clip without looking

I found formulas and thresholds, not a ready script for our rig. Proposed file: `tools/figures/check_clips.py`, reading the exported GLB or sampling `S.frame_set` before export, every frame at 30 fps, all kinds.

| Check | Formula | Flag | Source |
|---|---|---|---|
| Through the floor / floating | lowest body vertex below or above ground | more than 5 mm; floating not for falls or raised feet | PhysDiff (E28) |
| Sliding | `s = Σ v·(2 − 2^(h/H))` over frames with foot height `h ≤ H` = 2.5 cm, `v` = horizontal foot speed | calibrate per state | E29 |
| Knee, elbow | angle between the two bone vectors | adult means, ages 20-44: knee flexion 138° (M) 142° (F), elbow 145° / 150°; backwards past about 5°. Add a margin of 10° (my choice) | CDC (E30) |
| Forearm twist | swing-twist of hand about forearm axis | pronation about 77-82°, supination 85-91° | CDC (E30) |
| Jumps | angle between successive samples per bone, and its change | above 1.5 × the largest in clips already accepted (my choice) | conclusion |
| Off the shaft | distance from `fist("l")` to the line through `fist("r")` along the blade | more than 2 cm (my choice) | conclusion |
| Loop seam | pose **and velocity** at end against start | velocity step above the clip's usual step | conclusion |
| Weapon reach | tip position at frame 10 against the 120-130 cm measured | per weapon | brief |
| Clip start | first GLB key time | not 0.0 | finding 1 |

Limits: strikes are fast on purpose, so thresholds must be per state. Goblin arms and stoop need their own. Passing all of them does not make a clip look good.

## 4. Godot import

Read from the 4.8-stable source.

**One frame early (E18, E19).** The importer resamples at `animation/fps=30` from time 0. Before a track's first key it returns that key's value. `LiveFigures.gd:312-314` then finds `k.start = 0`. `_clip_time` adds the span start `(st0-1)/30`, which is the time of Blender frame `st0-1`. Effect: a movement starts with a blend out of the previous one (the gap between movements is about 4 frames), and stops one frame before its last pose. At `LANDS` the figure is one frame short of the contact drawing.
- Fix, one of: `spans[st]=[st0/FPS, ...]` in `moves.py:224` and `beasts.py:415`; or pass `export_anim_slide_to_zero=True` to the exporter (E31; I have not checked it works with `ACTIVE_ACTIONS`).
- Measure: headless, set the skeleton to `_clip_time(k, act, LANDS)` and compare bone rotations with the Blender pose of drawing 4. Before the fix they should match one frame later than that time.

**Optimizer (E19, E20).** Defaults: on, velocity error 0.01, angular error 0.01, precision 3 (0.001). It removes keys it judges redundant. Compression is off by default, good. `remove_immutable_tracks=true` only drops tracks equal to the rest value.
- Measure: sample every track of the imported clip at n/30 against the GLB values; report the largest angle. If it is above about 0.5°, turn the optimizer off on the AnimationPlayer in the Advanced import dialog. Memory cost of doing so is small for 22 s of keys (conclusion).
- Mesh vertex compression (`force_disable_compression=false`) I did not check.

**Half frames (our own export).** 12 fps drawings on a 30 fps timeline put every odd drawing on x.5, and `export_force_sampling` samples whole frames. So drawings 1, 3, 5, 7 of the attacks are never stored exactly; walk (11 fps) misses 11 of its 13 keys, hit (9) 2, limp (8) 6. Drawing 4, the blow, is exact. Fix: `FPS=60` in `moves.py` solves 12 and 10 fps only. The loss is small where curves are smooth; check the wind-up drawings before spending on it.

## Ranked by gain for cost

1. Fix the one-frame offset. Two lines.
2. `check_clips.py`, starting with clip start, off-shaft, penetration and skate. Half a day (guess).
3. Measure the optimizer; switch off if it matters.
4. A trial retarget of one CMU get-up and one wounded walk (needs the owner's yes to download two zips).
5. Forearm twist split, once recorded wrists come in.

**Leave alone:** a movement database or motion matching (we have 22 states and no controller; `docs/APEX_MOTION.md` already says no), Rigify, Godot retargeting, LAFAN1, Bandai Namco and SFU, and weapon clips replaced by free recordings (there is no usable spear or shield set).
