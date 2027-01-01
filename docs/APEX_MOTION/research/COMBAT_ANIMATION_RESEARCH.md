# Combat animation: what other games do, and what we should take

Research letter C, 1 January 2027. Sources are in `refs_C.jsonl`, cited here as [C01] and so on.

Each claim is one of three kinds: **Confirmed** (a developer or official page says it), **Reported** (a wiki, community test or outside writer), **Conclusion** (mine, untested). No video was watched. Nothing here was tried in the game.

## What our code does today (read from the files, not filmed)

| Thing | Fact | Where |
|---|---|---|
| Swing clip | **8 drawings** at 12 a second (the task said 12 drawings). Contact is index 4, at 4/12 s | `data/sprite_frames.json`, `LiveFigures.LANDS` |
| Wind-up | `interval * 0.26`: dagger 0.30 s, sword 0.42 s, spear 0.49 s, axe 0.61 s, hammer 0.68 s, before dexterity | `CombatSimulator._swing`, `data/heroes.json` |
| Time warp | Linear: the drawings before contact are stretched evenly over the wind-up | `ArenaView.swing_time` |
| Right cut against chop | At the coil, right hand at (-.28, .14, 1.74) against (-.14, .02, 1.82). At contact (-.10, -.80, 1.16) against (-.08, -.72, 1.06). **Both are a cut from above** | `moves.py` `SW`, `CH` |
| Hit-stop | Exists: 50 ms, 90 ms on a critical hit, for both. On `hurt` (our people struck) **only the victim** stops. On `block` 60 ms and 50 ms | `ArenaView._react`, `_bite` |
| Blocked blow | The attacker gets a push into `arm_r`, but the clip goes on into its follow-through | `ArenaView._react` "block", `_anim_time` |
| Personality | 7 tempers change stance only (lean, side, turn, chin, arm, width, step, height) | `Carriage.STANDS` |

---

## For Honor

**Confirmed**
- Clips are chosen by motion matching from long motion capture. They are grouped with tags (heavy attack, stance, range) and by **outcome: block, miss, parry, hit wall**. A knight and a samurai with similar move sets share no animations. The game logic is a state machine, and animators mark the moment the sword connects; the system retimes to it. The speaker advises not time-scaling a clip by more than 10 % faster or 20 % slower. [C07]
- Published strike times, patch 2.08 (2019), input to hit: light openers 400 to 500 ms, finishers 500 ms, side heavy finishers 900 ms. [C08] Later patches changed these.
- Most attacks that are blocked put the attacker into recovery and end the chain. "Enhanced" attacks are the exception. [C09]

**Conclusion**
- The useful idea is that **blocked, missed and hit are different endings of one attack**. We have one ending.
- Motion matching itself is out: it needs hours of capture.

**For us**
- *Problem:* a stopped blade finishes its arc through the shield.
- *How:* when the `block` event names our attacker, stop running the clip forward. Run it backwards from contact to about drawing 3 over 0.2 to 0.25 s, then leave for guard. A drawn recoil clip (already in the APEX_BODY contract) can replace this later.
- *File:* `ArenaView.gd` (`_react`, `_anim_time`). No new clip, no cost.
- *Measure:* in `FightReport`, how far the weapon tip travels past the blocker's shield in the 0.25 s after a block. Target: none.

## Tekken and fighting games

### Hit-stop
**Confirmed** (Sakurai, Smash Bros.; the translation is a fan's) [C01]
- Attacker and victim freeze for the same time. More damage, longer stop. Single moves can be tuned away from that.
- He keeps it **shorter than he would like because of free-for-alls**: while two stand frozen a third can act. We have 7 to 20 bodies.
- The victim shakes: large at first, dying out. Sideways for someone on the ground, so feet do not sink. **The farther the camera, the larger the shake** has to be to show at all.
- The attacker's weapon keeps creeping very slowly during the stop.
- The victim takes 4 frames to go from the first flinch into the pain pose while frozen.

**Reported**
- Smash Ultimate: frames = (damage × 0.65 + 6) × move factors, ×0.67 when shielded, both sides, capped at 30. [C10]
- Guilty Gear Strive: 11, 12, 13, 14, 15 frames of hit-stop by attack level 0 to 4 (60 a second), so 183 to 250 ms. [C11]

**Conclusion**
- Ours (3 to 5 frames) is at the low end. Do not copy fighting-game length: those are two bodies, close up. Try `stop = lerp(0.05, 0.13, hard)`, ×0.7 when blocked, 0.15 s on a kill, and only for the two involved.
- Give `hurt` the attacker's stop too (`by` is on the event since the latest commit).
- Add a sideways shake of 2 to 4 cm to the victim, dying out. At our size a person is about 50 to 140 pixels a metre, so that is 1 to 6 pixels.
- `held` freezes the clip's clock, but `Motion` goes on moving the joints toward the frozen goal. Whether the stop is visible at all is unverified. Measure joint speed of both bodies during the stop before tuning it.

### Being hit, stagger and knockdown
**Confirmed** (Ishiguro, early Tekken and Soulcalibur motion director, CEDEC 2026) [C03]
- A reaction runs **in the opposite order to an attack**. An attack starts in weight and hips and ends in the limb. A hit starts at the struck part; hips and legs follow late. Hands and feet lag behind a trunk that was jerked. If hands or hips move first, it looks like a dodge and the blow looks weak.
- A stagger is the body trying to get its centre of mass back over its feet.
- He grades awareness (100 %, 50 %, 0 %). At 0 % the first step cannot carry the weight and the knees give way.
- Spinning launches are to be used sparingly, or every hit looks the same.

**For us:** `Motion.struck` already pushes the part. Add: delay the pelvis and legs about 3 to 5 frames behind the struck part, and choose the fall by a number from how hard the blow was (buckle where they stand, or step and fall, or be thrown). File `Motion.gd`, later the fall clips in `moves.py`. Measure: the frame at which head, chest and pelvis first move after a blow; they must come in that order.

### Anticipation and follow-through
**Confirmed** (Tekken 8 animation director, CEDEC+KYUSHU 2024) [C06]
- Captured fighters hide their intent, so animators **add** readable anticipation and follow-through by hand. Captured punches looked too plain and were nearly remade.
- Each character has an animator in charge, which is part of why they move differently.

### Chains, weight and character
**Confirmed** (Ishiguro and the martial artist Sato, CEDEC 2026) [C04] [C05]
- A chain looks jerky when each blow starts and stops on its own and inertia is ignored. Each movement should already be the preparation of the next.
- **Impact poses of different characters are mostly alike; the follow-through is where character shows.**
- A long or heavy weapon reads as light when only the arms move. Bring its weight in close to the body first, then swing it from the legs and spine.
- The strike reads as heavy when it lands **while the body is still falling into it**, not after the step is over.
- More forward lean and a knee far past the ankle look cramped, not strong. Put the foot farther forward instead.
- Very fast moves are hard to follow and leave less impression.
- Hand first and body after reads as a master. Hand held back to the last reads as a brawler. [C05]
- A two-handed sideways cut carried so far that one hand leaves the grip reads as big and still believable. [C05]

## Devil May Cry

**Confirmed** (director Itsuno in an interview; no frame numbers) [C12]
- Hit-stop means showing certain drawings longer, so a hard hit feels heavy even when the attack is only a few frames.
- The response must fit the character. He describes one fighter's swings as reckless because of what that person feels.

No animator's breakdown of its timing was found. **For us:** nothing beyond hit-stop by weight and a temper that shows in the swing.

## Sekiro

**Confirmed:** the developers speak of the clash of swords as the heart of a duel. [C13] That is all I could confirm about animation.

No developer source on how the deflection is animated, and no frame numbers I could open and trust. I do not describe what it looks like.

**Conclusion (general, not from Sekiro):** a clash reads with no new clip if both weapons reverse out of the contact point, both bodies take the stop, and the spark sits where the steel met. We have the spark and the stop; the reversal is missing.

## God of War (2018)

**Confirmed** (lead combat designer Sheth, GDC 2019, slides and speaker notes) [C02]
- Varied and large enemy reactions are one of four pillars.
- Attacks specify a range, speed and stop distance so that the attacker **arrives at a set moment in the animation** (a simple motion warp). It is limited more for targets to the side, because a large slide looks wrong.
- With a close camera they had to **reduce** how far attacks and reactions travel.
- The victim is turned at the start of its reaction so that it is thrown to where the camera can see it.

**Confirmed** (design director McDonald): a short pause with the axe stuck in the enemy. [C14]

**Reported** (a designer at another studio): the target snaps to its hit pose and both hold on that first frame; big arcs, strong follow-through. [C15]

**For us:** our `_step_in` is the same idea as their arrival. Keep it. The turned victim does not apply: our camera sees everything.

## Sifu

**Confirmed** [C16]
- Attacks are **keyframed from video reference**, not captured; capture is used for takedowns. Reason given: timing demands.
- The style (pak mei) was too fast to read, so the animators slowed and clarified it while keeping its character.

**Conclusion:** readable beats accurate. Our hand-written poses are the right tool. No hit-reaction timing is published there.

## Wuthering Waves

Nothing I could open says how its blows are animated. No technique is claimed. It should not steer any decision.

## Zenless Zone Zero

**Confirmed** (a developer video, as reported in a Japanese article): about 90 % of motion is keyed by hand, over 300 motions for one three-person unit. [C17]

Nothing on timing or hit feel that I could open. **For us:** nothing. The scale is not ours.

## Two things from outside the list

- **Overwatch** [C18]: a light staff was made to bounce off the ground and not stay there, because a light weapon does. A staff held along the view direction had no silhouette, so it was moved to the side.
- **Dark Souls 3** (a player's analysis, not FromSoftware) [C19]: anticipation, signal, end pose, return. He puts the visible time before a hit at 340 ms at least. That figure is for a player who must react, which ours never do; the reader of our picture still has to see it.

---

## Answers

### 1. Timing by weight

**No developer I found publishes a split into anticipation, contact hold, follow-through and recovery by weapon weight.** What exists: For Honor's total strike times [C08], hit-stop by attack level [C10] [C11], and one outside analysis [C19]. The table below is my proposal, fitted to our rules.

| Phase, ms | Light (dagger) | Middle (sword) | Heavy (axe, hammer) | Drawings |
|---|---|---|---|---|
| Guard to coil | 110 | 150 | 220 | 0 to 2 |
| Coil, drifting slightly further back | 110 | 180 | 330 | 2 to 3 |
| Strike, coil to contact | 80 | 90 | 100 | 3 to 4 |
| **Wind-up, set by the rules** | **300** | **420** | **650** | |
| Hit-stop (picture only) | 50 | 80 | 120 | 4 |
| Follow-through, held | 120 | 200 | 300 | 5 to 6 |
| Back to guard | 250 | 400 | 500 | 7 onward |

The point is that **the strike takes nearly the same short time for every weapon; weight is in the load, the hold and the end**. Today a hammer's strike is stretched to about 170 ms, which is a slow-motion blow.

- *How:* make `swing_time` piecewise instead of linear. No rule changes.
- *Files:* `ArenaView.swing_time`, `SWUNG`, `LANDS`.
- *Risk:* `Motion` limits how fast a joint may change speed (APEX_MOTION.md), and at contact the arm is already 15 to 26 degrees off the drawing. A sharp strike may simply be rounded off. The limit for the weapon arm probably has to rise during the strike only.
- *Measure:* weapon-tip speed over the swing (the peak should sit in the last 100 ms), arm error at contact (not worse than now), sudden moments (state the before and after).

### 2. Six blows told apart from far and above

No source gives these poses. **All of this is my design**, in the numbers `moves.py` uses: metres, facing -y, **-x is the right side**, z up; negative `turn` turns the chest to the right. It needs checking for arm reach and clipping.

The camera looks down at 50 degrees and the fighter may face any way, so blows must differ in **the path of the tip over the ground** and in **body height**, not only in screen outline.

| Blow | Tip path seen from above | Height | Chest |
|---|---|---|---|
| Right cut | arc, right to left | level, shoulder to chest | turns left, about 85 degrees |
| Backhand | arc, left to right | level | turns right |
| Low cut | arc, right to left | knee; body drops | leans deep |
| Thrust | straight line out | chest | side-on, long |
| Chop | short line, over head to front | very high, then low | square, no turn |
| Pole sweep | half circle, two hands | waist, body low | turns the most |

Poses as `hand_r / hand_l / blade / lean, turn / feet (left; right)`.

**Right cut**
- Coil: (-.55,.12,1.35) / (.18,-.38,1.20) / (-.55,.80,.20) / 0, -40 / (.17,-.30); (-.20,.30)
- Contact: (-.10,-.72,1.20) / (.36,.05,1.05) / (.15,-.99,0) / 12, 5 / (.18,-.50); (-.17,.40)
- Through: (.42,-.30,1.10) / (.30,.15,1.00) / (.85,.50,-.05) / 14, 45 / as contact

**Backhand from the left**
- Coil: (.34,-.18,1.32) / (.30,.10,1.00) / (.75,.65,.15) / 2, 40 / (.18,.28); (-.14,-.30)
- Contact: (-.12,-.72,1.22) / (.34,.08,1.05) / (-.15,-.99,0) / 12, 0 / (.18,.34); (-.14,-.48)
- Through: (-.62,-.05,1.28) / (.25,-.30,1.10) / (-.85,.50,.10) / 8, -40 / as contact

**Low cut**
- Coil (hips -.22): (-.48,.10,.78) / (.24,-.40,1.00) / (-.60,.70,-.35) / 16, -35 / (.20,-.34); (-.22,.32)
- Contact (hips -.30): (-.10,-.70,.58) / (.38,.05,.95) / (.25,-.92,-.30) / 34, 10 / (.20,-.54); (-.20,.42)
- Through: (.35,-.35,.62) / (.34,.18,.95) / (.90,.30,-.20) / 30, 40 / as contact

**Thrust**
- Coil: (-.30,.16,1.08) / (.14,-.55,1.22) / (.02,-1,.03) / 4, -45 / (.16,-.10); (-.16,.28). The empty hand points at the target.
- Contact: (-.06,-.84,1.24) / (.34,.22,1.05) / (0,-1,0) / 22, 30 / (.18,.40); (-.14,-.62)
- Through: hold contact 150 ms, then pull straight back along the same line.

**Overhead chop**
- Coil: (-.14,.06,1.84) / two hands, or empty hand forward / (0,.75,.35) / -12, -6 / (.17,-.32); (-.17,.28). The blade hangs behind the head.
- Contact: (-.08,-.70,1.08) / - / (0,-1,-.12) / 30, 6 / (.17,-.50); (-.17,.40)
- Through (hips -.28): (-.06,-.56,.68) / - / (0,-.70,-.70) / 40, 6 / as contact

**Pole sweep** (`two=2`)
- Coil: (-.45,.10,1.05) / on the shaft / (-.95,.30,0) / 8, -40 / (.22,-.30); (-.24,.34)
- Contact: (-.20,-.30,1.00) / on the shaft / (0,-1,-.05) / 16, 0 / (.22,-.46); (-.22,.38)
- Through: (.12,-.20,1.00) / on the shaft / (.95,.28,0) / 16, 45 / as contact

Cost: six blocks of numbers in `moves.py` and a bigger build. The first change to make is the **right cut**, because today it reads as a chop.
Measure: render each blow from the game camera, facing 8 ways, as black silhouettes, and have someone who did not make them name the blow. Also record the tip's ground path for each and check no two overlap.

### 3. A blocked blow, and how long to stop

| Side | Show |
|---|---|
| Attacker | Weapon stops at the contact point and comes **back** along the arc. Chest is thrown back a little. No follow-through. The next blow starts from there |
| Blocker | Shield or weapon gives 5 to 10 cm toward the body, knees bend, weight to the back foot. Head stays on the foe |
| Both | Short stop, spark at the meeting point |

A heavy blow against a light block moves the blocker more and the attacker less; a light blow on a heavy shield does the opposite. Today the attacker's push is a fixed 0.6 and the blocker's a fixed 0.35 (`ArenaView._react`); both could come from the two weights. **Conclusion**, apart from the block-ends-the-chain rule [C09] and the shorter shielded stop [C10].

Hit-stop lengths are under Tekken above. Who: the two involved, never the whole picture. By how hard: linear in the damage share, which `_react` already computes as `hard`.

### 4. The second and third blow

- A blow's end is the next one's load. Right cut ends low on the left, which is where the backhand coils. Backhand ends out to the right, which is where the right cut or low cut coils. [C04] for the principle, the pairs are mine.
- So: do not return to guard on drawings 6 and 7 when the next blow follows soon. Hold the follow-through and let it drift.
- `Blows.choose` (APEX_BODY) should cost each candidate by the distance of its **coil** from the body now, as well as its first drawing.
- Honest limit: our blows are 1.15 to 2.6 s apart. Only `double_strike` and twin blades make a true chain. For the rest the gain is a long, readable follow-through and a return that does not pass through the same guard each time.

### 5. Eight fighters, the same clips

Keep the impact pose the same and change what surrounds it [C04]. Build on `Carriage`.

1. **Follow-through:** where the weapon ends and how long it is held (for example: wide and carried far; checked short; dropped to the ground; snapped back to guard).
2. **Spread:** elbows out and feet wide, or arms close and narrow. [C03] (The speaker labels these masculine and feminine; we should tie them to temper, not sex.)
3. **Order:** arm leads the body, or trails it. A per-person delay of a few frames on the weapon arm in `Motion`. [C05]
4. **Carry:** how the weapon rests in guard and walking: on the shoulder, point down, point at the foe, across the body.
5. **Walk:** stride rate, bounce and lean.

Seven tempers cannot make eight people distinct by themselves, and two may share one. Add one small value from the person's own `dna` hash, as `Carriage.tall` does. Files: `Carriage.gd`, `LiveFigures.gd`, `Motion.gd`. Cost: numbers only. Measure: pose distance between every pair of fighters at guard, through and walk; and whether someone can tell two of them apart in a film with the colours removed.

---

## Ranked by what it gives for what it costs

| # | Change | Cost | Sources |
|---|---|---|---|
| 1 | Make `swing_time` piecewise: load, hold, short strike | Small, code only. Risk from Motion's limits | [C06] [C08] [C19]; the split is mine |
| 2 | Redraw the right cut as a level cut, then backhand, low, thrust, sweep | Poses | [C04] [C06]; poses are mine |
| 3 | Blocked blows come back instead of following through | Small | [C07] [C09] |
| 4 | Hit-stop by hardness, attacker stops on `hurt`, victim shakes | Small | [C01] [C10] [C11] |
| 5 | Follow-through held, and per person | Small to medium | [C04] |
| 6 | Reactions from the struck part outward, legs late; falls by strength of blow | Medium | [C03] |
| 7 | Lead or trail of the weapon arm and carry, per person | Medium | [C05] |

## Leave alone

- **Motion matching:** needs hours of capture [C07].
- **Removing in-betweens for an anime look** (Arc System Works [C20] [C21]): it works against "all one big movement".
- **Stretched smear bones** (Overwatch): meant for close, fixed views. Our swing arc effect does the job. [C22]
- **Fighting-game hit-stop of 200 ms and more:** too long for 20 bodies [C01].
- **Turning victims toward the camera** [C02]: ours does not need it.

## Doubts

- Item 1 may be eaten by the joint acceleration limit. Try it on one weapon first and film it.
- 12 drawings a second leaves the strike as a single step from drawing 3 to 4. The path between them is whatever interpolation and `Motion` make of it; a level cut may need one extra drawing in the middle so the tip goes round and not through the body.
- The For Honor, Guilty Gear and Smash numbers are for close cameras and players who react. They give a range, not our answer.

## Videos worth a person's time

None was watched. What is said of each comes from the text under it.

- Sakurai, Eight Hit Stop Techniques [C23]
- Cartwright, Skullgirls animation, GDC 2014 [C24]
- McDonald, Taking an Axe to God of War Gameplay, GDC 2019 [C25]
- Inaki, Tekken 8 animation technology, CEDEC 2024, Japanese [C26]
- New Frame Plus on Guilty Gear Xrd [C20] and Motomura's GDC talk [C21]
