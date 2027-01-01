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

The movement does not touch the rules: with it on or off, fights come out the same, blow for blow, and saves know nothing of it. What injuries do in a fight is in the rules, and is described in `APEX_BODY.md`.

`Motion.on = false` brings back the old way everywhere.

## How it works, in order
1. **Stream.** Every joint has a speed. It goes for its goal, and may change that speed only by so much a frame: 2 degrees for the trunk, 3 to 4 for arms, never more than 5.6. It brakes in time, so it does not overshoot.
2. **Stride.** Legs go as fast as the ground passes. A walk begins with the step that is nearest to how the legs already stand. Above walking speed, strides get longer as well as quicker, knees fold and lift, the arms come up and there is a moment in the air: a run, grown out of the walk.
3. **Feet.** A foot takes weight gradually, stays where it stands, and lets go when the leg cannot reach any more.
4. **Order.** Eyes and head first, then the chest, then the hips, then the feet.
5. **Weight.** The trunk leans into a start, against a stop and into a bend. Heavy weapons gather speed slowly, a dagger quickly.
6. **Blows.** A hit is a push into whatever movement is going on, the way it came and as hard as it was. The dead turn as they fall, so that they go down the way they were thrown.
7. **State.** Somebody out of breath hangs forward and heaves. Somebody badly hurt bends over it.

The fight keeps the clock. A weapon goes back slowly, hangs there, and strikes in the last 0.17 s, so that the blade is there when the blow counts. People step into a blow as far as their weapon needs, and turn so that the blade, not the nose, points at whoever they strike. See `APEX_BODY.md` for blows that have a place.

## Measured
On a computer, 1 January 2027. The same fights for 25 seconds, with and without. "Sudden" is a joint changing its speed by more than a body could, counted for each fighter.

| Floor | Sudden, per second: before | after | Hardest 1 % of moments: before | after | Whole body jumping (99th percentile): before | after | Work per frame: before | after |
|---|---|---|---|---|---|---|---|---|
| 3 | 10.12 | 0.01 | 45.9 | 5.6 | 11.0 cm | 2.2 cm | 1.2 ms | 1.8 ms |
| 6 | 8.38 | 0.02 | 36.8 | 5.6 | 21.5 cm | 2.3 cm | 1.2 ms | 1.8 ms |
| 14 | 7.14 | 0.00 | 32.3 | 5.6 | 3.1 cm | 2.2 cm | 1.2 ms | 1.8 ms |
| 22 | 11.72 | 0.09 | 41.5 | 5.6 | 21.4 cm | 2.3 cm | 1.4 ms | 2.1 ms |

Degrees per frame, per frame, for the hardest moments. At the moment a blow lands the arm is 15 to 26 degrees from the drawing, added up over the whole arm; before it was 0. Bodies are as close to where the fight says they are as they were.

Feet, a man, sliding while on the ground:

| | before | after |
|---|---|---|
| Walking | 2.62 m/s | 0.19 m/s |
| Starting and stopping | 1.33 m/s | 0.16 m/s |
| Turning about | 2.92 m/s | 0.75 m/s |
| Running | 4.17 m/s | 4.59 m/s, but on the ground only 19 % of the time |

The whole test suite: 147 cases, 7,768 checks, none failed. An earlier run had one failure in `x_server` ("and the floor is not cleared"), which is luck, not a fault: the check cheats its way through a fight and expects the server's honest copy to lose it. The world of that check is random, and in 7 of 147 tries the honest squad really won. In all 147 the server kept the honest result.

## Found on the way
- **People walked backwards.** The walking clips of people, goblins and wolves run from the end to the beginning: the foot on the ground slid forward faster than the body. They are now played the right way round.
- **Every looping clip twitched** once a round, because its first drawing does not fit its last. On guard the left arm jumped 10 degrees in one frame, once a second.
- **The picture stood still at a hard blow** while the fight went on, and then jumped after it.
- **The first version of this was worse than the old way.** It looked better in small tests, but in a real fight joints jumped 16 to 18 times a second instead of 8 to 12. Only measuring a whole fight showed it.

## Afterwards, for build 23
What still looked wrong on film, and what was done:
- **Runners did the splits.** Strides grew up to 1.6 times and the back leg went up behind the body. They now stop at 1.34, the legs work in front of the hips, and the rest of the speed comes from quicker steps.
- **People at home strode like fighters.** The only walking clip is a walk into a fight. At home it is now played with steps 5 to 28 percent shorter, and people walk at 1.9 instead of 2.3 metres a second, and at most 2.6 when they hurry (5.5 before).
- **They started, stopped and turned at once.** The fights were smooth, the home was not. Measured over 360 body-seconds with everybody sent around: 1,084 sudden moments in build 22, 15 now.
- **On phones, whoever stood in a crowd moved over the ground in every second picture only.** The place now moves in every picture; the joints still take turns.
- **The dead bounced.** They hit the ground and rose 21 cm. Now it is 8.

## Feet and heavy blows, afterwards
- **A foot stands on its ball.** What was held in place was the ankle, so a fighter who turned on a planted foot dragged the toes round the heel. Now the ball stays and the heel goes round it. This is for standing and striking, and for bodies on two legs; in a walk the ankle is still held (0.18 m/s of sliding), and wolves have no such joint and were not measured.
- **No foot goes through the floor.** Between two poses the joints swung the back foot up to 13 cm into the ground, and the step that should have lifted it dragged it along. It is now held above the floor, and a foot in the air keeps up with the body, so it does not need a second little step when the blow lands.
- Sliding of standing feet in real fights, measured at the ball during blows, without and with all of this: Floor 3 0.73 and 0.37 m/s, Floor 6 0.99 and 0.46, Floor 14 0.37 and 0.12, Floor 22 0.71 and 0.24. What is left comes mostly from flurries.
- **Heavy blows came down a second too early.** The rules mark the ground for about a second and a half and then hurt whoever still stands there, but the swing was shown at the beginning of that, and then the monster stood idle. Now the weapon goes up, hangs there while the circle fills, and comes down when it hurts. Whoever is knocked out of it lets go of it. This is for blows by hand of elites and for the slams of bosses; whatever is thrown, leaps, breath and rain are as they were. It keeps in step in slow motion and while the fight is paused, and in a fight that is loaded halfway (`x_blows`).

## Turning on the spot
Whoever turns without going anywhere used to shuffle, with a piece of the walking clip mixed into the legs. That was from before feet could step by themselves, and dragged one foot about 50 cm over the ground. It is gone. They now lift one foot after the other and put it down where the turning body will be (turns of 40, 90 and 172 degrees drag 1, 5 and 13 cm), and when they have stood still for a third of a second, a foot that was left behind is brought up. Stopping from a walk was already done in real steps; stopping from a run still skids about 40 cm.

## Who strikes
Everybody's weapon is at the same place when it lands; who they are shows after that (`Carriage.STANDS`: `carry`, `falls`, `hangs`, `home`, used by `Motion.lingers`, `home` and `carries`). The reckless are spun round by their own blow and stay open, the proud stand there and let it be seen, the stoic bring the blade upright, the protective and the cautious are soon behind their guard, and the timid shrink back behind it at once. Two of a kind differ a little by their `dna`. A sheet of it: `tests/BlowSheet.gd -- tempers`. It is only shown: a reckless fighter is no easier to hit for it.

## Uneven ground
On floors with hills (`Country.high`) each foot asks how high the ground under it is, and the hips sink so that the lower leg can reach (`render/motion/Slopes.gd`, after `Motion.feet`). Standing on 20 degrees the worse ball was 8.9 cm off the ground and is 2.5 now; walking 13.9 and 2.3. Level ground gives exactly the pose it gave before. Whoever falls or kneels lets go of it over a few frames. The sole does not tilt with the slope, and the dead lie along the slope. Test: `x_slopes`.

## A parry
In the rules a shield can stop a heavy blow for everybody behind it (`CombatSimulator._meets`), and it used to look like nothing at all. Now the shield goes up in the last half second (`render/motion/Guard.gd`: the arm is bent towards the blow on top of whatever the clip does, held to the same brake as the legs). `ArenaView._meets_at` looks through the last drawings of the blow for the latest in which the blade, 45 cm in front of the shield's owner, is not yet below 80 % of their height: there the shield goes, and there the blow ends. Then it runs backwards, the attacker is thrown back and reels. A second attacker's blade stops too, and the shield answers the nearer blow first. Measured without the tilt the camera gives the bodies: the shield is 4 cm from the blade when it lands and the blade stays 15 cm from the spine (1 cm without a parry). Against a raider the shield is 18 cm away, against a frosttusk and a second attacker 34. The struck arm changes its speed by 8 degrees in that one frame, over the limit of 6 that holds everywhere else: it is steel on a shield. Chiefs cannot be parried, and ordinary blocks are as they were. Test: `x_parry`.

## What it does not do
- No faces: the skeletons have no joints for them, and looks belong to somebody else on the team.
- No ragdolls. The dead fall with their clip, turned and softened.
- No motion matching. It needs hours of recorded movement, and there are about 20 short clips.
- A runner's toes still brush the ground as the leg swings through.
- Big moths still have a few jumps in their wings.
- Getting up goes over the knees, but nobody gets up in a fight, so only the code has seen it.
- **Never measured on a phone.** On a Mac (M2, release build, 1280 x 720, `medium`, floors 3, 14 and 22, `tests/DeviceRun.tscn` with `motion=1` and `motion=0` in turn) it costs 0.5 ms of script a picture, 3.2 against 2.7; the goal was 0.3. Fights keep a steady 60 pictures a second with it and without, none over 33 ms in 20 seconds. That says nothing about phones. On phones, whoever only stands about in a crowd of more than 14 is moved in every second picture.

## Where the ideas come from
No code was taken from any of these, and nothing new was added to the project.
- Carrying the speed of the old movement into the new one: [David Bollo, Inertialization, GDC 2018](https://gdcvault.com/play/1025165/Inertialization-High-Performance-Animation-Transitions). This was the first version here. A [2026 paper](https://arxiv.org/html/2602.21702) says that it can overshoot; limiting the acceleration instead was our own next step.
- Springs that do not overshoot: [theorangeduck.com](https://theorangeduck.com/page/inertialization-transition-cost).
- Few drawings and much done by rules: [David Rosen, An Indie Approach to Procedural Animation, GDC 2014](https://gdcvault.com/play/1020049/Animation-Bootcamp-An-Indie-Approach). Only the summary was read, not the talk.
- Strides as long as the speed asks for: [Pose Warping, Unreal Engine](https://dev.epicgames.com/documentation/en-us/unreal-engine/pose-warping-in-unreal-engine).
- Looked at and left out: [Learned Motion Matching](https://www.theorangeduck.com/page/learned-motion-matching) and [MotorNerve](https://schedule.gdconf.com/session/motornervea-character-animation-system-using-machine-learning-presented-by-tencent-games/903481), which learn from recorded movement we do not have, and the [Godot Motion Matching](https://godotengine.org/asset-library/asset/3822) add-on for the same reason.
