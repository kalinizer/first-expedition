# Procedural animation: falls, balance, springs, and what Godot 4.8 already has

Research B, 1 January 2027. Source ids (`B01` …) are in `refs_B.jsonl`. Nothing here was run in the game or on a phone. Numbers marked "calculated" come from putting the formulas in `Motion.gd` into a small script of my own.

Each claim is one of: **source** (somebody says so), **code** (I read it), **calculated**, or **mine** (my conclusion or starting value, to be tuned).

## 1. The springs depend on the frame rate (question 3, and a fault)

**Problem.** `_spring`, the `knock` lines and the `buckle` lines in `Motion.trunk` step a spring once per picture with the semi-implicit Euler rule. That rule is only accurate when the step is small compared with the spring. Ours is not small at phone rates.

**Calculated**, peak reaction to the same push:

| Picture rate | Trunk, hardest blow, as coded (push spreading included) | Head, v0 = 9.9, as coded | Head, same spring solved exactly |
|---|---|---|---|
| 60 | 11.6° | 16.9° | 21.6° |
| 30 | 8.0° | 12.2° | 21.2° |
| 20 | 3.9° | 7.1° | 21.2° |

So the same blow looks about 30 % weaker at 30 pictures a second and about 65 % weaker at 20. (The small differences left in the exact column come from looking for the peak only once a picture.)

**Code.** 20 is reachable: `LiveFigures.add` uses `delta = minf(b.unmoved, 0.05)`, and on a phone with more than 14 bodies whoever stands still (`idle`, `ready` …) is posed every second picture. That includes a fighter on guard who is being hit. At 30 pictures a second such a body has 0.067 s to make up and gets 0.05, so its time also runs a quarter slow.

**How the fix works** (B01). A damped spring has an exact answer for any step length. All four of ours swing past (under-damped), so one form is enough:

```gdscript
## A spring thrown and coming back, right for any length of step. [where, how fast].
static func _thrown(x: float, v: float, firm: float, drag: float, delta: float) -> Vector2:
	var y: float = drag * 0.5
	var w: float = sqrt(firm - y * y)
	var e: float = exp(-y * delta)
	var c: float = cos(w * delta)
	var s: float = sin(w * delta)
	return Vector2(e * (x * c + (v + y * x) / w * s), e * (v * c - (v * y + firm * x) / w * s))
```

- Use it for `knock` (per axis), `snap`, `flung` and `buckle`.
- The exact spring swings further than today's 60-picture one. Multiply the impulses by about 0.78 to keep the look that was tuned (calculated: 16.9 / 21.6 = 0.78 head, 13.4 / 17.9 = 0.75 trunk).
- `goes_in = m.push * minf(1.0, delta * 22.0)` → `m.push * (1.0 - exp(-22.0 * delta))`.
- **Cost:** one `exp`, `sin`, `cos` per spring, about 8 springs a body. Expected to be lost in the noise; measure it.
- **Limits:** needs `firm > drag²/4`. Says nothing about `stream`, which limits acceleration and should be checked separately at 20 and 30.
- **Measure:** a test in `tests/cases/x_motion.gd` that hits one body and records the peak head and trunk angle at delta 1/60, 1/30 and 1/20. They should agree within 5 %.

### What our springs are, in published terms

**Calculated** from the code:

| Spring | firm / drag | damping ratio | peak after | swings back | half-life of the envelope | half-life as B01 defines it |
|---|---|---|---|---|---|---|
| trunk `knock` | 210 / 17 | 0.59 | 80 ms | 10 % | 82 ms | 163 ms |
| arms `flung` | 150 / 16 | 0.65 | 93 ms | 7 % | 87 ms | 173 ms |
| head `snap` | 190 / 15 | 0.54 | 86 ms | 13 % | 92 ms | 185 ms |
| `buckle` | 130 / 15 | 0.66 | 99 ms | 6 % | 92 ms | 185 ms |

B01 gives the conversion (`damping = 4 ln 2 / halflife`) and recommends tuning by half-life and frequency instead of raw stiffness. A critically damped spring never overshoots; a reaction to a blow should overshoot a little, so under-damped is right for ours.

**I found no published table of stiffness and damping for head, arm and trunk.** Rosen's talk is reported to tune a spring by eye (B05). Our four are nearly the same speed (all peak in 80 to 100 ms), which may be why parts do not feel different in weight. **Mine:** try a slower arm (`firm` 90, same ratio) and judge on film.

## 2. Falls without a ragdoll (question 1)

Three ways to do it.

### a. Godot's ragdoll: `PhysicalBoneSimulator3D` with `PhysicalBone3D` (B08)
- **How:** a physics body and joint per bone; the docs tell you to delete small bones because each one costs. `physical_bones_start_simulation` takes a list of bones, so a part can be simulated alone.
- **For:** real contact with ground and walls.
- **Against, for us:** (code) every body is drawn leaned towards the camera by `_lean`, while `Motion` works in upright body space. A ragdoll simulates where its nodes are, so gravity would pull across the lean unless an upright proxy skeleton is simulated and copied over (mine, not tried). It also needs joint limits tuned for each kind of body, and hands over no key poses.
- **Cost on a phone:** I found **nothing published and measured** for five ragdolls on a phone. Forum and repository figures that turned up were desktop or unexplained, so I left them out.

### b. A stick figure of our own (Jakobsen, B03)
- **How:** about 16 points joined by sticks. Each picture a point moves on by what it moved last time plus gravity, then the sticks are pushed back to length a few times. Limb turns are worked out from the points. Hitman: Codename 47 did its corpses this way, with 1 to 10 passes, and they fell differently according to where they were hit. Twist round a limb is not simulated.
- **For:** cheap, our own code, works in body space, takes a push on one point, and `_cloth` already does the same mathematics for strings.
- **Against:** joint limits (knee, elbow, neck) are the fiddly part; without them it looks like a dropped puppet. Mine: tuning this is a bigger job than c.
- **Cost:** about 20 sticks × 4 passes × 5 bodies = 400 stick corrections a picture in GDScript. Unmeasured.

### c. A staggered collapse on the stream we have (recommended)
**Mine**, built from what is already there. Rosen's approach of very few poses with springs and code between them is the model (B04, B05).
- **Poses:** a crumple (knees gone, hips down) and a lie, for back, front and each side. The contract already lists the four falls.
- **Order:** sample the death clip at a different time for each group of joints, `time - delay`. Starting values: struck part first, then knees 0, hips 0.08 s, chest 0.16 s, head and arms 0.24 s. A blow to the head starts at the head (snap, then everything lets go); a leg blow starts at that knee.
- **Going limp:** while falling, lower `m.most` for arms, neck and head so that they trail and arrive late.
- **Weight:** the hips should speed up all the way down and stop dead. Calculated: a 0.75 m drop in free fall takes 0.39 s, which matches `LIES = 0.42` in `ArenaView`. A stiff 1.7 m body tipping over takes 0.5 to 1.2 s depending on the push, and arrives fastest. So: knees first and fast (crumple), then the trunk tips. Drive the root's height by an accumulating 9.8 m/s² rather than by `glide`, which brakes before it arrives.
- **Direction:** as now, turn towards the blow; choose back, front or side from the angle between blow and facing instead of clamping the turn to 1.5 rad.
- **Cost:** the same number of track samples as now. Effectively nothing.
- **Limits:** no contact with other bodies or furniture; limbs can pass into the ground unless clamped.
- **Change:** `LiveFigures._live` (per-group sample time, fall state), `Motion.stream` (limp factor), `moves.py` (poses), `ArenaView` (pass the part).
- **Measure:** film five deaths from five directions; time from blow to hips on the ground 0.35 to 0.5 s; hip vertical speed rising until contact; `FightReport` sudden moments not worse; no joint more than 2 cm under the floor.

**Would I ever use b or a?** b, if c still looks canned after filming, and only for the dead (no need to come back from it). a only if bodies must lie over obstacles.

## 3. When to step, and where (question 2)

**Problem.** A hard blow bends the trunk and the feet stay where they were, so the blow has no weight.

**How it works** (Pratt and others, B06). Treat the body as a weight at fixed height `z0` over a foot. The point on the ground where a step would bring it to rest is

`capture offset = speed × sqrt(z0 / g)`

ahead of the body's weight, in the direction it moves. If that point is inside the feet, no step. If outside, step so that the foot covers it. If it is further than the leg can reach, one step is not enough. The model ignores the swinging arms and trunk, which in reality let a person recover from more.

For a person, `z0` about 0.95 m gives **0.31 m for each 1 m/s** (calculated).

**Simple enough for us** (mine, every number a starting value):
1. A blow gives a pretend speed, `lerp(0.2, 1.2, hard)` m/s, along the blow. Rules are not touched; this is only an offset in the picture.
2. `off = speed * 0.31`. Below 0.10 m: lean only, as today.
3. Step with the foot that carries less (`f[6]`), on a side push the one on that side if it is free. Target: under the hip plus `off`, at most half a leg length (`0.5 * m.long`).
4. Start about 0.1 s after the blow (the fast automatic response of a person is about 100 ms, B07), take 0.25 s, lift the foot 5 cm (both mine; I found no step durations I could check).
5. The hips go with the step and come back over about 0.6 s, so the body ends where the fight has it. `LET_GO` brings the other foot after.
6. Speed over about 1.3 m/s and the part is a leg: do not step; buckle.

- **Change:** `Motion.struck` (keep the pretend speed), `Motion.feet` (a step state per foot: from, to, time).
- **Cost:** a few vector operations for the bodies that were just struck.
- **Limits:** a body may step into a neighbour, as they stand 40 cm apart. Clamp the target against neighbours or accept it.
- **Measure:** share of hard blows with a step; foot slide during it; body's distance from its rules position back under 5 cm within 0.8 s.

## 4. What Godot 4.8 has, against our own code (question 4)

All from the 4.8-stable class reference and engine source on GitHub. The documentation website refused automated reading.

| Need | Engine offers | Ours | Verdict |
|---|---|---|---|
| Foot | `TwoBoneIK3D` (B09) | `Motion.reach` | Keep ours |
| Second hand on a spear | `TwoBoneIK3D` | `Motion.grip` | Keep ours |
| Cloth, hair | `SpringBoneSimulator3D` (B10), `SoftBody3D` (B11) | `LiveFigures._cloth` | Keep ours |
| Head looking | `LookAtModifier3D` | `trunk` gaze | Keep ours |
| Joint speed limit | `LimitAngularVelocityModifier3D` | `stream` | Keep ours: it limits speed, we limit change of speed |

**`TwoBoneIK3D`, from its code:** needs a target node **and** a pole node or it does nothing; snaps straight when the target is out of reach (ours eases into straight); sets the upper and middle bone only, so the foot or hand angle is another job. As a `SkeletonModifier3D` it runs later in the frame and the skeleton puts the unmodified pose back after skinning, so our code reading bones in the same frame would not see its result (B09, B12). For 20 bodies it is also 40 to 60 extra nodes. It is probably faster per chain, being C++; nobody has measured it against ours here.

**`SpringBoneSimulator3D`, from its code:** inertia and drag are applied once per call with no regard to the step's length, and stiffness is scaled by `delta` rather than `delta²`. I conclude it sways differently at 30 and at 60 (not tested). It has sphere, capsule and plane colliders, no branched chains, and wants an unscaled skeleton; ours are scaled by `size` at the node.

**`SoftBody3D`:** Jolt recommended; physics interpolation does not touch it, so smoothness costs physics ticks (B11). Too dear and too uncontrolled for 20 small figures, and the lean problem applies (mine).

**One small thing in ours** (code): `_cloth` corrects drag exactly (`pow(drag, delta * 60)`) but stiffness only roughly (`stiff * delta * 60`). `1 - pow(1 - stiff, delta * 60)` is the exact form.

## 5. Ragdoll states, getting up, and what Overgrowth does (B13)

From the released game code (Apache 2.0), `Data/Scripts/aschar.as`:
- **Three ragdolls, one dial.** Falling, injured and limp differ mainly in how strongly joints pull towards an animation (`SetRagdollStrength`). Injured: writhes, strength fades, limp after 12 s. Falling: flails, curls up near surfaces, reaches out in front when the danger is in front.
- **Resting:** damping rises the longer the body moves slower than a threshold, then the ragdoll is frozen.
- **Getting up:** after at least 1 s and once slow enough. The torso's facing picks *from front* or *from back*, the body is turned to where the torso points, and the stored ragdoll pose is blended out. With no room to stand it does something else.
- **Flinch or knocked over** is decided first; only knocked-over uses the ragdoll.

**For us** (mine): a `limp` number from 0 to 1 that scales `m.most` is our version of the dial. Pick the get-up clip from which side is up; `stream` already blends from wherever the body lies. A somebody-struck-down-but-alive could stir with a fading limp value instead of lying like the dead. Nobody gets up in a fight today, so this is low priority.

## 6. Ground, obstacles, contact

Not researched to a standard I would cite beyond what we have. **Mine:** the floor's height is ours to ask, so no raycasts: add the height under each foot to its goal, lower the hips by the lower foot, tilt the foot to the slope. For falls, clamp joints to the floor height. A hand or a blade that should touch something is a target for `reach`, as `grip` does. Bereznyak's IK Rig talk (B14) is the place to look if this becomes work; only its description was read.

## Ranked by what it gives for what it costs

| # | Change | Gives | Costs |
|---|---|---|---|
| 1 | Exact springs | Blows read the same on a phone as on a computer | An hour, one test |
| 2 | Staggered collapse + gravity on the root | Deaths with weight and direction | Poses in `moves.py`, fall state |
| 3 | Capture-point step | Hard blows move feet | A step state in `feet` |
| 4 | Fall direction chooses back, front, side | People fall on their faces too | Clips already planned |
| 5 | Half-life/frequency tuning, slower arms | Parts differ in weight | Filming |
| 6 | Exact stiffness in `_cloth` | Same cloth at every rate | Two lines |
| 7 | `limp` dial and get-up by side | Useful when somebody gets up in view | Small |

## Leave alone
- **`reach`, `grip`, `_cloth`, `stream`.** The engine versions solve a simpler problem or solve it at a fixed rate.
- **Engine ragdolls and soft bodies,** until a fall over an obstacle is worth a proxy skeleton and a phone measurement.
- **Motion matching and anything learned:** already ruled out.
- **The rules.** Every step and fall above is an offset in the picture only.

## Not found or not checked
- A measured phone cost for ragdolls.
- A published table of spring values per body part.
- A transcript of Rosen's talk; what it says in detail comes from a third-party article.
- Nothing was run on a phone, so the frame-rate finding is from code and calculation. Check it by filming with `Engine.max_fps = 30`.
