# Apex Motion 2: one body, in the rules and in the picture

Contract, 1 January 2027. Goes on from `APEX_MOTION.md`. What is built, and what was decided otherwise on the way, stands at the end.

## What is wrong today
1. A blow has no place on the body. `_strike` and `_hurt` know who and how hard, never where.
2. The wound somebody brings home is rolled after the fight from their lowest health and the kinds of monster met. Somebody struck down by a leg sweep can come home with a concussion. For a game about attachment that is a lie told at the worst moment.
3. The picture has one swing for each kind of weapon. A second blow starts where the first one did.
4. A hit pushes the trunk. It never snaps a head, drops an arm or buckles a knee. `hurt` events do not even say who struck.
5. A hurt arm or leg shows only as a limp, and only from wounds older than this fight.
6. The dead all fall with one clip.

## Who owns what
| Truth | Owner | Others |
|---|---|---|
| Whether a blow lands, when, how hard, **where** | `core/combat/` | the view reads events |
| Harm to each part during a fight | `CombatUnit.parts` | the view and `SquadMind` read it |
| Wounds that last | `HeroData.persistent_injuries` through `Wounds` | everybody reads `Wounds.parts_of(hero)` |
| How a joint moves | `render/motion/Motion.gd` | nobody writes a bone but `LiveFigures` and `Motion` |
| Which drawing of a blow is shown | `render/motion/Blows.gd` (new) | the rules never ask |

`core/` never reads anything from `render/`. Timing stays with the rules: a clip is stretched to the wind-up, never the other way round.

## Parts of a body
`head, body, arm_r` (weapon), `arm_l` (shield or second hand), `leg_r, leg_l`. Six, and the same six for everything on two legs. Beasts on four legs: `arm_*` are the forelegs. What has no such part (worm, moth, egg, statue) has `body` only. The boss parts that exist (`_hit_part`) stay as they are and come first.

## Rules (`core/combat/Anatomy.gd`, `data/anatomy.json`)
- `struck(sim, by, t, flank) -> String`: the part. Weights from the weapon kind, times the side it came from (a shield covers `arm_l` and `body` from the front), times what the build of the target allows. Draws from `sim.body_luck`, a stream of its own (tag 92), saved with the fight. **No existing draw moves.** A fight with every effect below set to nothing must come out number for number as before.
- `factor(part, clothes) -> float`: how much of the blow arrives there. Normalised for every pair of weapon and clothing so that the expected factor is 1.
- `t.parts[part] += dmg / t.max_hp`.
- A part **gives** when it has taken `GIVES` (about 0.30) of their health, once a fight, and only what is seen: weapon arm, weaker blows; shield arm, blocks less; a leg, slower; head, dodges less; body, breath comes back slower. At most two parts give in one fight, so that nobody spirals. The same for both sides.
- Saved in `CombatUnit.FIELDS` as `parts`. A fight saved by an older build has none, and goes on.

Events: `hit` and `hurt` also carry `part`, `from` (direction, Vector2) and `by`. New: `part_gives {uid, part}`.

## Wounds
`Wounds.roll(h, lowest, met, rng, parts := {})`: when `parts` is not empty, the injuries that fit are those of the part that took most, then those of the kind of harm. Same number of draws as now. Chance and grade do not change.

## Picture
- `Motion.struck(m, part, from, hard)`: a push into the joints of that part, in the stream that exists: head goes back, arm is thrown off its line, knee gives. Never a clip.
- `Motion.favours(m, parts)`: what somebody does about it: weight on the other leg, arm held close, guard lower. Fed by `CombatUnit.parts` in a fight and by `Wounds.parts_of(hero)` everywhere else, also at home.
- `Blows.choose(body, weapon, state) -> String`: which drawing of a blow. Every blow clip has features at its first drawing and at the moment it lands (both hands, blade direction, chest turn, hips, weight on which foot). The cost is the distance from the body as it is now, in place and in speed, plus what the situation asks for (height of the target, hurt arm, temper). Lowest cost wins, the last one shown costs extra. This is the part of motion matching that a small library can carry: a search over poses at the moments that matter, not every frame.
- New clips, all from `tools/figures/moves.py`: for one-handed blades a cut from the left, a low cut and a thrust; for poles a sweep and a high thrust; a parry; a recoil when a blow is stopped; falls to the back, to the front and to each side.
- Second hand on the shaft by IK at run time, for whoever carries a two-handed weapon.
- Feet on sloping ground.

## Out of reach, and said so
- **Full motion matching**: needs hours of recorded movement. We have 21 short clips written by hand.
- **Input latency, cancel windows for a player**: nobody steers a fighter in this game. What is measured instead: the blow in the picture lands on the tick it counts.
- **Simulated ragdolls for everybody**: only if they turn out cheap and steady on a phone. Otherwise falls steered by the blow.

## Must hold
1. With all effects off, the same fights, number for number, for 40 seeds.
2. With effects on, squads win within 2 points of the old rate on Floors 1 to 30.
3. Old saves load, old fights go on, and the server's honest copy agrees.
4. Motion's measures do not get worse (`FightReport`): sudden moments, feet sliding, whole body jumping.
5. At most 0.3 ms more for 7 bodies on this computer.
6. One line, no number, when a part gives: "Vekevi's sword arm hangs."

## What is built, and where it differs from the above
| | State |
|---|---|
| A place for every blow | **Built.** Not drawn from a stream: worked out from `body_seed` (tag 98, BODY), the tick and the two fighters. So no old fight changes, and the picture can ask before the blow lands. A shield does not change the place; a stopped blow simply harms no part |
| Parts that give | **Built.** Arms, legs, head; never the body. Each has its own threshold in `data/anatomy.json` (0.25; legs 0.35, because on Floor 8 wolves bite legs and squads won 54 of 120 fights instead of 63; with 0.35 it is 63 again), not one `GIVES`. At most two in a fight, and one of those that keep blows off. Costs are small: 8 % power, 8 % pace, a fifth of block or dodge. Binding a wound in the fight makes it good again, and it does not give twice. What gives after that can be bound as well, without more health. Event `gives {uid, part, by, says}` |
| `factor()`, armour by part | **Not built.** Clothing that exists may cover parts later. No new slots |
| Wounds from the part that took most | **Built.** Of several wounds on one part only the worst counts. Two grave ones on the sword arm used to cost 76 % of somebody's power |
| Others react | **Built.** Friends relieve somebody whose part gave earlier (`SquadMind.LAME`), raiders would rather go for them (`LAME_PULL`) |
| `Blows.choose` | **Built**, smaller than planned: distance from the blade now to where the blow begins, how the blow suits the part, and not the same one twice. Falls are chosen by the way of the last blow |
| Second hand on the shaft | **Built** |
| Parry, feet on slopes | **Not built** |

### How it was checked
- With giving switched off, 40 fights on 8 floors come out as before, to the byte. This was run by hand and is not in the test suite.
- First settings cost squads too much (Floor 3: 9 wins became 6 of 40). Thresholds went up and costs down until both sides were even.
- Point 5 above (0.3 ms) has not been measured on a quiet computer since.
