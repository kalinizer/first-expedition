# Independent challenge (letter G)

Looked at what the other letters are less likely to spend time on: contact, readability at this camera, phone cost, and the fashionable systems that do not fit. Every source below was opened. Nothing here was measured in the game.

## Where the present design is wrong

The success numbers in `APEX_MOTION.md` measure smoothness. They do not measure whether a blow looks like a blow. Sudden joint changes fell from about 7–12 a second to nearly none. At the same time the brief records that, when a blow counts, the weapon sits 120 to 130 cm from the body it hits, and a dagger is allowed to strike from 1.7 m. Those two facts can both be true: a body can move without jerks and still miss.

Arithmetic from the camera in the brief. A person is 90 to 250 pixels tall. Take a body of 1.7 m.

- At 90 px, 1 cm is about 0.53 px. A 125 cm miss is about 66 px. That is most of the figure’s height, sitting in empty air.
- At 250 px, 1 cm is about 1.47 px. The same miss is about 184 px.

A 20 degree lag on an arm and weapon of about 0.8 m moves the tip by about 0.8 × 0.35 ≈ 28 cm. The measured 15 to 26 degrees of arm lag at contact (`APEX_MOTION.md`) is real, and it is not the 125 cm gap. Starting the swing 0.04 s early is 2.4 frames at 60 pictures a second. It cannot close a metre of space.

The acceleration limits make the lag worse, and they are the wrong tool for a strike. In `Motion.gd`, a light joint may change speed by 4.2 degrees per frame per frame at 60 Hz, which is 15 120 deg/s². From rest, covering 90 degrees at that cap takes √(180 / 15 120) ≈ 0.11 s. The fight ticks twenty times a second, so a tick is 0.05 s. A joint that must arrive on the tick cannot spend 0.11 s catching a clip that itself starts late. The trunk is slower still: 2.0 degrees per frame per frame, 90 degrees in about 0.16 s. Smoothness was bought by letting the drawing arrive after the rules.

Unreal’s motion-warping page states the contact problem in one sentence of practice: without warping, a character who is not already standing in the authored place plays the clip and does not touch the target. Distance matching is the same idea for time: play the pose that belongs to the remaining distance, not the pose that belongs to the clock. Neither of those needs recorded movement. Both need a target the rules already know.

Holding every joint to a human acceleration cap is also a dead end for the contact frame. Street Fighter’s art director, as reported by Cook and Becker, says the figures are small because the camera is pulled back, so shapes are deformed until the action reads. Dan Fornace writes that a key pose must read with colour and detail removed, and that 3D motion must be judged from the game camera. A 90-pixel body cannot show a 4-degree wrist correction. It can show a blade that never arrives, and a body that never changes shape when it is hit.

The 22 hand-written clips are not the first problem. A library that large can still miss if the root, the timing and the contact pose are not forced onto the target. Full motion matching is already ruled out, correctly: it wants a database of recorded frames. Learned motion matching wants the same data, plus a neural runtime this project does not have. Adding more swing clips without a contact constraint will multiply drawings of the same miss.

No ragdolls is not, by itself, a dead end. At this camera a limp collapse is a few dozen pixels of tumbling. What is a dead end is one fall clip for every death, which `APEX_BODY.md` already names. A simulated ragdoll is still a poor default here: physics is not the same on every machine, the picture must not change the fight, and twenty ragdolls on a phone have never been measured. Authored falls, chosen by the direction of the blow, are the cheaper way to stop every corpse looking the same.

Always updating every joint of every body is the other dead end, and it is already half-admitted. On phones, idle bodies in a crowd of more than 14 already take turns. Godot’s own 3D performance page says to lower the animation rate for distant or occluded meshes. A Godot issue on skeleton cost records a Xiaomi Mi 10T Pro at 28 fps with the reporter’s skeleton test, and a maintainer’s advice to spread updates across frames. Call of Duty Mobile, as written up by Samsung, lowers animation update rate as one of its thermal levers. Unity’s profiling page says a 60 fps mobile target with about 35% idle time leaves about 10.83 ms of work, and that many mobile games therefore sit at 30 fps. This project has never measured Apex Motion on a phone. The 0.3 ms budget is a computer number. Spending it on more joints, more IK, or physics, before a phone run, is guessing.

## Techniques worth a day

### 1. Warp the picture onto the blow the rules already chose

**Problem.** The weapon is 120 to 130 cm from the body when the blow counts.

**How it works.** Unreal’s motion warping scales or skews root motion inside a time window so the body arrives at a named target when the window ends. Distance matching picks the animation pose from remaining distance rather than from time. Neither system decides the hit. They only move the drawing.

**Why it would work here.** The rules already know who, when, and, in the body draft, which part. The picture may show that and may not change it. A warp of the drawn root, or of the stride into the blow, can put the body where the clip was written to strike, while the simulation positions stay as they are. The brief already says a step into the blow is being built; the missing piece is a hard contact constraint, not another clip.

**A day.** In `render/motion/Motion.gd` and the caller in `LiveFigures.gd`, on a counted blow, move the drawn body over the wind-up so that at the tick the weapon tip is within a few centimetres of the struck part. Do not write anything back to `core/`. Film the same seeds with and without.

**Cost.** A few dozen lines. Well under 0.3 ms if it is a lerp of one root, not a search.

**Trade-off.** The drawn body can drift from the rules’ feet. Cap the warp (for example 40 cm) and let a long miss stay a miss rather than a slide. Measure: median weapon-to-part distance at the tick, and feet sliding from `FightReport`.

**What to measure.** Weapon-to-part distance at the counted tick, before and after. If the median stays above about 20 cm, the clip itself is authored for the wrong range and warping the root is not enough.

### 2. Put the weapon on the part with two-bone IK, after the clip

**Problem.** Aiming the arm by lowering it (`Motion.aim`) cannot close a 125 cm gap, and a dagger, a spear and a high cut do not share one reach.

**How it works.** Godot 4.8 ships `TwoBoneIK3D`: a deterministic two-circle solver that places an end bone on a target, with a pole for the elbow. It runs as a `SkeletonModifier3D` after animation. The project already solves legs this way in `Motion.reach`.

**Why it would work here.** Contact is a point, not a mood. Once the root is near enough, the weapon arm can be asked to put the tip on the struck part for the contact frames only. Cap the return after contact with the existing stream; do not let the IK run as a puppet on every frame.

**A day.** After `stream()`, for the contact window only, set a target at the struck part and run the existing two-bone solve on the weapon arm. Leave the clip in charge before and after.

**Cost.** One two-bone solve per striking body. Cheap next to 60 streamed joints. Still unmeasured on a phone.

**Trade-off.** IK on every frame looks like a puppet. IK only at contact, then a limited return, keeps the clip’s arc. Measure tip error and whether `FightReport` suddenness rises.

### 3. Author and hold silhouettes; stop treating smoothness as the goal

**Problem.** At 90 to 250 px, and with 7 to 20 bodies, a smooth miss is still a miss, and a smooth hit with no change of shape does not read.

**How it works.** Fornace: check the pose with colour removed; exaggerate; in 3D, judge from the game camera. Street Fighter, as reported: exaggerate until the action reads at fighting-game size; turn the body a few degrees toward the camera so the front reads. Teamfight Tactics’ own write-up of its first weeks: League’s animations were too fast for a zoomed-out 9v9, so they slowed them, and they cut visual noise so a crowded fight could be read.

**Why it would work here.** Nobody steers a fighter. The player is watching, from far above, whether a named person was hit and where. That is closer to an autobattler or a tactics board than to a third-person action game. The present stream chases the clip as fast as weight allows, which smears the only frames that matter.

**A day.** Pick three blows. In `tools/figures/moves.py`, push the anticipation and the contact pose until they read in a 90 px thumbnail from the fight camera. In `Motion.gd`, on the contact tick, let the weapon arm reach the clip (raise the cap for that arm for those frames) and hold the contact pose for 2 to 4 pictures. Do not freeze the whole fight: a crowd that stops on every blow stalls, and TFT already found that a zoomed-out many-body fight needs slower, clearer motion rather than more speed.

**Cost.** Authoring time. Almost no runtime cost. Holding a pose is cheaper than streaming toward it.

**Trade-off.** Held poses fight the “one big movement” aim. Keep the hold to the contact frames only. Measure: can a person, looking at a 90 px still of the contact frame, name the attacker, the target, and the struck part? If not, more smoothness will not help.

### 4. Spend joints and update rate by what the camera can see

**Problem.** About 60 joints, 7 to 20 bodies, 1.8 ms on a computer, never measured on a phone, 0.3 ms spare.

**How it works.** Godot: animation and skinning are expensive; lower the rate or pause what the player will not notice. Godot GPU notes: mobile tile GPUs pay extra for skinning, and distant characters should use a cheaper LOD. Call of Duty Mobile, as written up by Samsung, treats animation update rate as a thermal lever.

**Why it would work here.** The camera does not move in for a face. Fingers, jaw and small twist bones are below a pixel at 90 px. The project already turns idle joints in a crowd. The missing policy is: fighters in a counted blow update every picture; everyone else may update every second picture; bones the camera cannot resolve stay at rest.

**A day.** In `LiveFigures.gd`, keep the existing mobile stagger, and add a rule that a body in a wind-up or a reaction updates every picture. Count bones that move less than a pixel at the far camera and stop writing them. Run the same fight on a phone if one is available; otherwise count `Motion.stream` time on the computer and do not claim a phone result.

**Cost.** Negative cost if idle work drops. The 0.3 ms budget is then free for contact IK.

**Trade-off.** Staggered joints already caused a visible fault once: bodies moved over the ground only every second picture. Keep travel every picture. Stagger only bones.

### 5. Drive the swing by remaining distance, not only by the clock

**Problem.** One swing clip, stretched to the wind-up, cannot fit every starting distance. The brief says a second blow starts where the first one did.

**How it works.** Unreal’s distance-matching page: a curve on the clip maps pose to distance from a target; playback follows that distance. The project already drives walk phase from the ground in `Motion.stride`. The same idea belongs on the step into a blow.

**Why it would work here.** The rules know the gap. A clip can be sampled by how far the weapon still has to travel, so a close blow does not play a long lunge, and a blow from 1.7 m does not play a short cut in place.

**A day.** For one dagger clip, mark the distance from weapon tip to a dummy at each key pose. In the picture, set clip time from the remaining gap. Compare tip error against time-stretched playback.

**Cost.** One curve per blow clip, authored once. Runtime is a lookup.

**Trade-off.** Needs the clip’s own reach measured. Hand-written clips may have uneven spacing; the curve will show that in a day, which is useful.

### 6. Filter only when a clip actually jumps

**Problem.** The always-on acceleration stream hides pops and also delays strikes. A 2026 paper on the Half Pound Filter says inertialization can over-smooth valid fast motion and can overshoot, and proposes filtering only when velocity, acceleration or jerk leave a band.

**How it works.** The filter is a speed-adaptive low-pass. It turns on when a clip change breaks a derivative limit, and turns off when the pose has caught up. In the paper’s LaFAN1 join test, inertialization with an automatic trigger had the lowest error of the methods they tabulated; the useful idea for us is the trigger, not a new filter religion.

**Why it would work here.** Loop pops were already found (a 10 degree arm jump once a second). Those need a filter. A strike does not. `Motion.stream` currently treats every frame as a chase.

**A day.** In `stream()`, if the clip did not change and no joint’s wanted speed jumped past the old suddenness threshold, copy the clip. Keep the stream for clip changes, hits and starts. Re-run `FightReport` and the weapon-distance measure.

**Cost.** Less work on quiet frames. Risk: the old pops return if the trigger is too shy.

**Trade-off.** Two paths to tune. Worth it only if contact error falls and suddenness stays near the present floor.

## What would be a waste

**Full motion matching, learned motion matching, MotorNerve.** All of them need recorded movement. `APEX_MOTION.md` already left learned matching out for that reason. This project has about 22 short clips written by hand. A network cannot invent the missing hours.

**MaskedMimic and the 2023–2025 physics-control papers** (diffusion planners, hybrid latents, and the rest of that line). MaskedMimic trains a physics controller from motion-capture tracking, then inpaints from partial goals. It needs mocap, a simulator, and a neural runtime. The brief rules out a neural runtime and compute shaders. Twenty learned humanoids on a phone is not a one-day trial; it is a different project. The papers are real. They do not fit.

**Hybrid “add physics to a motion prior” systems.** They assume a learned kinematic model. None exists here, and a physics solve for 20 bodies is still a phone unknown.

**Euphoria-style active ragdolls for everyone.** Wikipedia: NaturalMotion’s Euphoria synthesised reactions from a full body simulation, and licensing to third parties ended in 2017. Twenty simulated fighters, with deterministic fights, on a phone, is the wrong bet even if a substitute existed.

**Facial animation, cloth, smear meshes, cinematic hit-stop of the whole screen.** No face joints. Cloth is invisible at 90 px. A full-screen freeze desynchronises a fight the player does not control and makes a crowd hitch. Holds of 2 to 4 frames on the pair are enough if the pose reads.

**More always-on procedural layers** (breath, lean, springs, carriage) before contact is fixed. They spend the 0.3 ms and the eye’s attention on motion the camera cannot grade.

**Vertex-animation crowds and impostors.** Those pay off at hundreds or thousands of bodies. This fight has 7 to 20, each of whom the player may care about. Baking them to cards would save work the phone may not need and would lose the person.

## Ranked by what it gives for what it costs

1. **Contact warp plus tip IK on the counted blow.** Fixes the 125 cm miss. A day. Almost no budget. Measure weapon-to-part distance.
2. **Readable contact poses, held for a few frames, judged at 90 px.** Fixes “I cannot see who hit whom.” Authoring, not runtime. Measure with stills, not with suddenness.
3. **Update rate and bone LOD, fighters first.** Buys back phone time before anything else is added. Measure on a phone; the computer 1.8 ms is not that measure.
4. **Distance-matched step-in for blows.** Makes one clip fit many gaps. A day per weapon family.
5. **Trigger the smoother only on real discontinuities.** Recovers strike timing without giving the old pops a free pass. Do this after contact is honest.

Leave alone: neural controllers, full ragdoll crowds, motion matching without a mocap library, and any further smoothing whose only proof is a lower suddenness count while the weapon still hangs in the air.
