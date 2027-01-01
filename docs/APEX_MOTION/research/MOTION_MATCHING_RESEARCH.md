# Motion matching and neighbours: what is worth taking

Research sub-agent A, 1 January 2027. Source ids (A01…) are in `refs_A.jsonl`.

**How to read this.** *Sourced* = a page or paper I opened says it. *Code* = I read it in our files. *Calculated* = my own small Python model of the rules in `Motion.gd` (one joint or one foot, 60 frames a second); it is not a run of the game. *My conclusion* = everything else. I ran no game, Blender or test. The working tree was being edited while I read it.

## The four questions

### 1. How small can a motion database be and still be worth searching?

Sourced:

| Case | Data | Source |
|---|---|---|
| For Honor, navigation | 5 to 10 minutes of a person running around | A02 (GDC overview text) |
| Learned Motion Matching, user study | 23,382 frames at 30 Hz (about 13 min), 27 features; search data 2.4 MB, poses 21 MB | A01, tables 2 and 3 |
| Same paper, chair | 22,398 frames at 60 Hz (about 6 min) | A01 |
| Same paper, keyframed | about 1 minute (3,581 frames), **then expanded automatically to about 700,000 frames** | A01 |

I found no published evaluation of a database of a few tens of short hand-keyed clips. Small demos exist (a tutorial uses walk in four directions plus idle), but showing that it runs does not show that it beats a state machine, so I left it out of the sources.

My conclusion: our library is about 22 clips of 6 to 12 drawings, roughly 200 poses. Searching that is free. It is also nearly empty: for most queries there is only one sensible answer, so a search returns what the state name already tells us. **Do not build frame-by-frame motion matching.** The search is worth having only where there are several candidates for the same intent at one moment: which blow, which fall, which start foot. That is the `Blows.choose` in `APEX_BODY.md`, and I agree with it. It becomes useful at about three or more drawings per intent; with one it is dead code.

For the cost in `Blows.choose`, do not add "pose difference" and "speed difference" with two hand-tuned weights. A06 derives one feature that stands for how much a decaying transition would displace the body: `2·pos/y + vel/y²`, with `y` the damping from the blend half-life. Its author says they have not tested it much. It assumes a spring inertializer, not our `stream`, so treat it as a good first guess. Measure: how often the chosen blow differs from the fixed one, and arm path length during the wind-up.

### 2. Inertialization against `Motion.stream`

**What `stream` does** (code, per joint):

```
w    = goal rotation since last frame / dt          (clamped to 24 rad/s)
e    = rotation from shown to goal  −  w·dt
want = w + ê · min(K|e|, sqrt(1.3·a·|e|))           K = 22
v   += (want − v), length limited to a·dt
shown = turn(v·dt) · shown
```

It is a tracker: velocity feed-forward, plus a braking curve far from the goal, plus a first-order pull near it. The two meet at `|e| = 1.3a/K²`: 19° for the trunk, 31° for arms, 41° for hands (calculated). Below that it is in effect a low-pass with a time constant near 45 ms; above it, an acceleration-limited approach.

**What inertialization does** (A03, A04): at the moment of a switch it stores the offset between what is shown and the new clip, and that offset's velocity. It then plays the new clip plus the offset, and decays the offset to zero by a polynomial over a chosen time (the original, per A04) or by a spring (A04). For a polynomial with start position `x0`, start velocity `v0`, ending at rest at time `T`, the zero-initial-acceleration version (my derivation, `v0 = 0`) is `x(s) = x0·(1 − 10s³ + 15s⁴ − 6s⁵)`, `s = t/T`, with peak acceleration `5.77·x0/T²`. I did not verify how the original picks its initial acceleration.

| | `stream` (now) | Inertialization |
|---|---|---|
| Arrival time | Depends on distance; nobody can ask for one | Exact: offset is zero at `T` |
| Acceleration | Hard cap per joint, always | No cap; rises with `x0/T²` |
| Goal clip moving | Chased, so accelerating goals are lagged and rounded | Played exactly once the offset has gone |
| Overshoot | None in my step tests; 1.5° on one very fast sweep | Possible when `v0` points away (A04, for the spring form) |
| Needs | Nothing; no notion of a transition | A detected switch in every place a clip changes |
| Memory per joint | shown, velocity, last goal | offset, offset velocity, time |
| Cost after the switch | Same every frame | Near zero once decayed |
| Blows pushed in from outside, feet overwritten by IK | Absorbed naturally | Each needs its own handling |

Calculated, step to a still goal, time until within 2°:

| Turn | Arm (3.2°/f²) `stream` | Zero-start quintic finishing in the same time peaks at |
|---|---|---|
| 30° | 0.13 s | 2.7°/f² |
| 90° | 0.20 s | 3.6°/f² |
| 150° | 0.25 s | 3.9°/f² |

So for ordinary changes of clip, `stream` is about as fast as a polynomial blend could be at a similar peak, and it is bounded where the blend is not. **Swapping it out would gain little and cost the guarantee behind your "sudden moments" number.** The one thing it cannot do is be on time.

Calculated, the goal sweeps smoothly and stops; how far behind is the arm at the moment it should arrive:

| Sweep | in 0.10 s | 0.20 s | 0.33 s |
|---|---|---|---|
| 60° | −1.5° (slightly past) | 0° | 0° |
| 120° | **25°** (hand: 14°) | 0° | 0° |

The wind-up is `interval × 0.26` (code), about 0.39 s at an interval of 1.5 s, the fastest monster rows I saw, and the touching drawing is the last quarter or so of it, about 0.1 s. That is the failing cell, and it fits the 15 to 26° "at the moment a blow lands" in `APEX_MOTION.md`.

Two fixes:

- **A. Lead (one constant).** Give the arm's goal from slightly ahead in *real* time. Calculated for 120°/0.1 s: 0 frames ahead → 25° short, 1 frame → 6° short, 2 frames → 7° past. About 1.3 frames (0.02 s). `LiveFigures.AHEAD` was 0.04 s in the last commit and is 0.0 in the working tree; 0.04 is 2.4 frames, which the model says is about 10° past (more at 3 frames), so neither value is right. Note that `t += AHEAD` adds to *drawing* time, which is stretched over the wind-up; the lead wanted here is in real seconds.
- **B. Deadline blend, strike only.** For the arm and chest joints, from `contact − T` switch to an offset from the contact goal that reaches zero at contact, then hand `shown` and `speed` back to `stream`. Exact, but it breaks the 5.6°/f² cap for those frames (a real strike should), and `FightReport` would have to exclude or expect them.

Try A first. Take B only if the weapon tip is still off. Dead blending (A05) solves a different problem (not having the old clip's velocity at a switch) and has no use here.

### 3. A step into a blow: 0 to 1 m, touching at a fixed time

**What is there now** (code): `ArenaView._step_in` moves the body at constant speed so that it arrives when the wind-up ends. The attack clip is not a gait, so `Motion.feet` treats both feet as standing. A foot more than 0.24 m (`LET_GO`) from where the body needs it is "let go", and then its offset decays, **horizontally, with no lift** (`off.y = 0`).

Calculated from those rules, one foot, body moving at constant speed:

| Step | Duration | Foot travels along the ground | Foot behind at the blow |
|---|---|---|---|
| 0.4 m | 0.34 s | 0.28 m | 0.13 m |
| 1.0 m | 0.34 s | 0.82 m | 0.21 m |
| 1.0 m | 0.85 s | 0.84 m | 0.16 m |

So the likely picture is both feet gliding together. A person is 90 to 250 px, so 1 cm is about 0.5 to 1.4 px, and 0.8 m is 40 to 110 px. Please check this on film before anything else; my model ignores the height of the clip's feet and the softening of the leg joints.

**How others spread the distance** (sourced):

- Unreal **Motion Warping** (A11) reshapes the clip's root motion inside a marked window; its own example window runs from near the start to the moment the strike lands. The page says nothing about feet.
- Unreal **Distance Matching** (A09) picks the frame by distance covered, not by time. The play rate is clamped by default to 0.75–1.25, and stride warping is meant to make up the rest.
- Unreal **Stride Warping** (A10): `StrideScale = LocomotionSpeed / RootMotionSpeed`, applied to the spacing of foot positions, with the pelvis pulled down so legs can reach, and clamps.
- Johansen (A08): predict each next footprint, keep updating it until the foot strikes, and hold the foot there while it stands. This is the closest to what we need.
- Kovar et al. (A07): decide where a planted foot must be, move the root so it can reach, solve the legs, fade the corrections in and out; a little leg stretch is preferable to a snap.

I found **no source that describes this exact case** (a hand-keyed melee lunge of variable length with a fixed contact time). The following is my design, put together from the above.

1. `d = short`, `T` = time left in the wind-up.
2. `d < 0.15 m`: no step. Hips and chest go forward over planted feet.
3. `0.15 ≤ d ≤ 0.6 m`: one step with the front foot, by `d` plus the clip's own offset. The back foot stays; the hips move about `0.6·d`, the lean covers some of the rest.
4. `d > 0.6 m`: two steps, back foot closing up first, then front foot. With `T < 0.45 s`, use one long step and let the back foot follow after the blow.
5. The swinging foot goes from its old place to the predicted one with `smoothstep` along the ground and `h·sin(π·u)` in height (5 to 12 cm). The other is fixed in the world.
6. The last foot lands 0.05 to 0.1 s **before** contact, so the blow is delivered off a planted foot.
7. The body's progress along `d` follows the steps (slow while both feet are down, fast during the swing), in place of the constant-speed `lerp`. It must still end at `d`.
8. Stepping out (`BACK_OUT`) uses the same planner, one foot after the other.

Files: the plan (where, when, which foot) in `ArenaView._step_in`, handed over in `opts`; the foot path in `Motion.feet` as an override of the `down` / let-go logic. `core/` is untouched. Risks: the target moves (replan until the foot is at 70% of its swing, then freeze); a blow is cancelled (finish the step that is in the air, then return).

Measure: horizontal speed of any foot lower than 3 cm during `weapon_swing`/`attack`; total ground travel of each foot per blow; distance from weapon tip to the aimed part at the contact tick. `FightReport` has the first in part.

Do **not** stretch the whole clip's play rate to cover distance: the contact time is fixed by the rules. Distance sets step length and step count; time sets speed.

### 4. Starts, stops and turns on the spot, seen from far, with few clips

I found no source about a fixed far camera specifically. The sources are about close cameras; the ranking by what survives at 90 to 250 px is my judgement.

- **Start:** a lean into the acceleration, then the first foot catches the body (A15). We have both (`m.pull` lean, `first_step`). Keep. At this size the lean reads more than anything in the legs.
- **Stop:** Johansen (A08) needs no stop clip: each leg's cycle is "parked" when it reaches its stance moment, while the other carries on until it reaches its own. Ours (code): the act changes to a standing one and the feet are pulled under the let-go rules. Add: when the gait ends, let the foot in the air finish one real step to its standing place, then move the other if it is more than about 0.15 m out. A lean back against the stop is already there.
- **Turn on the spot:** head, chest, hips in that order (have it). A13 warns that rotating too eagerly makes characters spin unrealistically on the spot. Unreal's Lyra keeps the lower body with a counter-offset and only then plays a turn animation (A12). Ours blends the legs up to 60% towards the walk clip while `spin` is high (code). At this distance I would rather keep both feet fixed until the hips are some 45° off them, then lift one foot at a time with a visible arc, using the same planner as in question 3. The threshold is a starting value to tune, not a sourced number.
- What probably does not survive the distance (my judgement): heel–toe roll, finger changes, small breathing. What does: which foot is in the air, the line of the weapon, the lean, a held pose before and after a blow.

## Techniques, briefly

| Technique | Problem it solves | Data and method | Cost and limits | For us |
|---|---|---|---|---|
| Motion matching (A02) | Hand-built transition graphs | Every few frames, nearest frame by foot positions and velocities, hip velocity and future path; blend to it | Memory grows with data (A01); needs minutes of coverage | No, except event-time choice (`Blows.gd`) |
| Learned motion matching (A01) | That memory | Three networks replace the database | Training and a neural runtime; 155–340 µs total in the paper's table | No: no runtime, no data |
| Inertialization (A03, A04) | Cost and quality of cross-fades | Offset decayed after a switch | Table above | Strike deadline only |
| Dead blending (A05) | Inertialization needing the source velocity | Extrapolate the old motion, cross-fade | Can damp the new clip | No |
| Distance matching (A09) | Starts, stops, landings sliding | A distance curve per clip picks the frame | Needs root motion in clips; ours have none | Idea only: drive the lunge's drawing by progress of the step |
| Stride warping (A10) | Speed not matching the stride | Scale foot spacing, adjust pelvis | Legs look stretched when pushed | Already our own version in `Motion.stride` |
| Motion warping (A11) | Clip must end on a target | Reshape root motion in a window | Says nothing of feet | The window idea: end at contact |
| Footprint planning (A07, A08) | Sliding feet | Predict plant, hold it, IK | Own code | **Yes** |

## Open-source code (GitHub, looked at 1 January 2027)

| Repository | Licence | Language | Last push | Note |
|---|---|---|---|---|
| orangeduck/Motion-Matching (A14) | MIT code; the motion data is CC BY-NC-ND 4.0 | C++ | February 2025 | Best thing to read |
| GuilhermeGSousa/godot-motion-matching | MIT | C++ (GDExtension) | November 2026 | Godot 4.4 per README; C++ is ruled out for us |
| Remi123/MotionMatching | MIT | C++ | August 2024 | README says "Don't use. Not ready" |
| JLPM22/MotionMatching | MIT | C# (Unity) | April 2026 | Reference only |

Use none of them. Read `orangeduck` for the foot locking (also described in A13).

## Ranked by gain for cost

1. **Planted-foot steps for the step into and out of a blow** (question 3). Largest visible fault; moderate code.
2. **Lead the strike by about 0.02 s** (question 2, fix A). One constant; then measure the weapon tip at contact.
3. **Finish the step on stopping**, reusing item 1.
4. **Turn on the spot with one real step at a time**, reusing item 1.
5. **`Blows.choose` at the start of a wind-up**, once there are two or more drawings per weapon.
6. Deadline blend on the arm, only if item 2 is not enough.

## Leave alone

- **`stream` as the one blender.** Bounded, transition-free, absorbs pushes and IK. No proven better replacement for our case.
- **No per-frame motion matching or learned motion matching.** No data, no runtime, and about 200 poses.
- **The eyes, chest, hips order and the lean.** They are what reads from far.
- **No plugin.** They need C++ or data we do not have.
- **Clip time tied to the rules.** Never let distance change when the blow lands.

## Not checked

- Bollo's talk and Rosen's GDC 2014 talk: only the text on the Vault page. No video was watched.
- The calculated numbers use one joint or one foot. They need the real `FightReport` to confirm them.
- Nothing measured on a phone.
