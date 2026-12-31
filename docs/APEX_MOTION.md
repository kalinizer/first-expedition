# Apex Motion

One body that keeps moving. Until now a clip was shown and the next one faded over it. Now a clip only says where the joints want to be, and the body gets there from wherever it is, as fast as its weight allows.

The aim, in the owner's words: "seamless and every movement has a reason and no sudden movements, it's all one big movement".

## What is where
| File | What it does |
|---|---|
| `render/motion/Motion.gd` | All of the movement. Knows nothing about fights |
| `render/hero/LiveFigures.gd`, `_live` | Reads the clip, hands it to Motion, puts the result on the skeleton |
| `render/arena/ArenaView.gd` | Tells the bodies why: who struck them and how hard, where the danger is, how out of breath they are |
| `render/motion/MotionView.gd` | Shows it. Start the game with `-- --motion` |
| `tests/FightReport.gd` | Measures a whole fight, with and without |
| `tests/MotionReport.gd` | Measures walking, running, turning, stopping on their own |
| `tests/FightFilm.gd`, `HomeFilm.gd`, `MotionFilm.gd` | Film the same thing with and without |
| `tests/cases/x_motion.gd` | Fails when any of this breaks |

`core/` was not touched. Fights come out the same, blow for blow, and saves know nothing of this.

`Motion.on = false` brings back the old way everywhere.

## How it works, in order
1. **Stream.** Every joint has a speed. It goes for its goal, and may change that speed only by so much a frame: 2 degrees for the trunk, 3 to 4 for arms, never more than 5.6. It brakes in time, so it does not overshoot.
2. **Stride.** Legs go as fast as the ground passes. A walk begins with the step that is nearest to how the legs already stand. Above walking speed, strides get longer as well as quicker, knees fold and lift, the arms come up and there is a moment in the air: a run, grown out of the walk.
3. **Feet.** A foot takes weight gradually, stays where it stands, and lets go when the leg cannot reach any more.
4. **Order.** Eyes and head first, then the chest, then the hips, then the feet.
5. **Weight.** The trunk leans into a start, against a stop and into a bend. Heavy weapons gather speed slowly, a dagger quickly.
6. **Blows.** A hit is a push into whatever movement is going on, the way it came and as hard as it was. The dead turn as they fall, so that they go down the way they were thrown.
7. **State.** Somebody out of breath hangs forward and heaves. Somebody badly hurt bends over it.

The fight keeps the clock. A swing starts 0.04 s early in the picture, so that the blade is there when the blow counts.

## Measured
MEASURED

## Found on the way
- **People walked backwards.** The walking clips of people, goblins and wolves run from the end to the beginning: the foot on the ground slid forward faster than the body. They are now played the right way round.
- **Every looping clip twitched** once a round, because its first drawing does not fit its last. On guard the left arm jumped 10 degrees in one frame, once a second.
- **The picture stood still at a hard blow** while the fight went on, and then jumped after it.
- **The first version of this was worse than the old way.** It looked better in small tests, but in a real fight joints jumped 16 to 18 times a second instead of 8 to 12. Only measuring a whole fight showed it.

## What it does not do
- No faces: the skeletons have no joints for them, and looks belong to somebody else on the team.
- No ragdolls. The dead fall with their clip, turned and softened.
- Nobody falls on their face: there is no clip for it.
- No motion matching. It needs hours of recorded movement, and there are about 20 short clips.
- A runner's toes still brush the ground as the leg swings through.
- Big moths still have a few jumps in their wings.
- Getting up goes over the knees, but nobody gets up in a fight, so only the code has seen it.
- **Never measured on a phone.** On a computer a body costs about twice what it did. On phones, whoever only stands about in a crowd of more than 14 is moved in every second picture.

## Where the ideas come from
No code was taken from any of these, and nothing new was added to the project.
- Carrying the speed of the old movement into the new one: [David Bollo, Inertialization, GDC 2018](https://gdcvault.com/play/1025165/Inertialization-High-Performance-Animation-Transitions). This was the first version here. A [2026 paper](https://arxiv.org/html/2602.21702) says that it can overshoot; limiting the acceleration instead was our own next step.
- Springs that do not overshoot: [theorangeduck.com](https://theorangeduck.com/page/inertialization-transition-cost).
- Few drawings and much done by rules: [David Rosen, An Indie Approach to Procedural Animation, GDC 2014](https://gdcvault.com/play/1020049/Animation-Bootcamp-An-Indie-Approach). Only the summary was read, not the talk.
- Strides as long as the speed asks for: [Pose Warping, Unreal Engine](https://dev.epicgames.com/documentation/en-us/unreal-engine/pose-warping-in-unreal-engine).
- Looked at and left out: [Learned Motion Matching](https://www.theorangeduck.com/page/learned-motion-matching) and [MotorNerve](https://schedule.gdconf.com/session/motornervea-character-animation-system-using-machine-learning-presented-by-tencent-games/903481), which learn from recorded movement we do not have, and the [Godot Motion Matching](https://godotengine.org/asset-library/asset/3822) add-on for the same reason.
