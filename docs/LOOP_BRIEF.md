# The loop: what it works on, and when a round is done

The owner's words, 29 December 2026: "do a loop for now add more depth etc mechanics and all the sprites etc also add more handsome and
pretty faces presets etc so not everyones ugly etc and overhaul some of them menus and combats etc the ai etc mechanics expand this prompt
comprehensively and loop etc".

Each pass takes the first round below that is not marked done, finishes it, logs it, and stops there.

## What holds in every round
- Ten floors. Floors 1 to 3 stay as they are.
- Attachment and loss come first. A mechanic that does not make somebody matter more, or their death cost more, needs a good reason.
- Original work only. Nothing traced or copied from a game, comic or picture. No AI images. No sexual content.
- The face tool is for us. Players never reach it.
- Women's jaws stay soft and tapered. The dead stay pencil on paper. The interface stays black ink, bone and one red.
- Chance goes through `DeterministicStream`. Saves from 0.1 load. A fight continues from a save to the same last number.
- Rules live in `core/`, numbers and words in `data/`. No new dependency.
- Never change a test only to make it pass. A test that was itself wrong is said out loud in the log.
- Local commits on `lobby-rings`. Nothing is pushed, published or sent anywhere. No agents.
- Where this departs from the design document, say so in `docs/DEPARTURES.md`.

## A round is done when
1. It is measured or seen before the change, so there is something to compare with.
2. It is built, with a check in `tests/cases` for every new rule.
3. It has been looked at in the real client, not only in a sheet.
4. All cases pass: every line of the suite says 0 failed and the count did not fall.
5. A change to fights has win rate, deaths and length measured before and after.
6. The log below has what changed, the numbers, and what is still weak. Then one commit.

A round that turns out to be a bad idea is dropped, with the reason in the log.

## Rounds

### 1. Faces worth looking at (done, see the log)
The faces are consistent but plain, and too many are odd. Add well-made face types for men and women (`data`), each a set of gene ranges:
eye shape and size, brow, nose, lips, jaw, cheek. Most people are drawn near one of them and then varied, some stay plain, a few are striking.
Good looks spread over every skin, age and hair in the game, not one ideal. Scars, age and tiredness stay: they are what happened to somebody.
No two alike. Done when a crowd of 28 has nobody who looks broken, several who are clearly good-looking, and people can still be told apart.
Old saves keep the faces people already know.

### 2. Monsters and people who fight with a head on them (done, see the log)
Monsters all walk at the nearest person. Give each kind a way of its own: goblins circle and lose heart when their group breaks, slingers keep
their distance and move when somebody closes in, raiders go for the weak or the hurt, the shaman hides behind others. Heroes: cover a
wounded friend, fall back to a healer or a shield, do not chase alone, choose targets together. Every choice has to be readable on the field.

### 3. Combat with more to decide (done, see the log)
Stamina that matters, blows that can be read and answered, a short act of its own for each class, flanking, narrow ground, and terrain that can
be used. Few buttons: the Master still only gives indirect orders.

### 3b. Infiltration
Guards who can fail to see somebody: a cone of sight, noise, light and dark. A mission on Floor 2 at night, on the ground that is already there.

### 4. Field sprites
The owner lifted the earlier "leave the field sprites" with "all the sprites". Better proportions, clearer weapons, hair and clothes that match
the portrait's genes, more frames for walking, striking, being hurt and dying, and monsters to the same standard. Same pixel size unless there
is a measured reason. Compare old and new side by side at the size they are played.

### 5. Menus
Expedition, person page, summoning, base and debrief. For each: what does the player decide here, what do they need to see, what can go.
The Expedition's left column scrolls and hides things. Fewer words, larger faces, one clear next step, readable at 640 by 360 and at large text.

### 6. Life in the settlement
People with plans of their own: practise with a friend, teach, avoid somebody, sit at a grave, ask the Master for something and remember the
answer. A carpenter back from the wall, somebody off the wagon who comes to say thank you. What happens in fights shows here the next day.

### 7. Loss that changes the place
A dead person's work goes undone, their pupil keeps a habit of theirs, a friend asks for their bed or refuses to see it given away, anniversaries.

### 8. Play it through
Whole accounts from the first summon to the Floor 3 clear, on all three difficulties: dull stretches, dead ends, anything always or never worth
doing, wrong words, slow frames. Fix what turns up, then `tools/dev/soak.sh 7`.

## Log
**0. Missions.** Siege and Escort on cleared floors, carpenters mending mid-fight. 33 cases, 1669 checks, 0 failed. Weak: siege losses of the
stone are rare (about 1 in 14 fights), Infiltration is missing.

**1. Faces.** Five kinds of face for men and five for women in `data/looks.json`, in three grades: 30% striking, 50% pleasant, 20% plain. One new
gene, `grace`, last in the list. Only people summoned from now on get one. 200 faces from before have the same genes, shapes and parts as on the
commit before. `tests/Crowd.gd -- looks` shows every kind large. 33 cases, 1688 checks, 0 failed. Weak: beards are one heavy mass, moustaches look
stuck on, short hair sits like a cap, and men have few good hairstyles. Take that up with the sprites in round 4, so that head and figure change together.

**2. Ways of fighting.** `way` on each monster in `data/floors_1_20.json`, case `x_ways`. Goblins (`pack`) get round behind whoever is busy and run for
three seconds, once, when nobody is left beside them, but not while a shaman or the chieftain is there. Bowmen (`skirmish`) give ground between shots.
Raiders (`cull`) go for the hurt. The shaman (`hide`) keeps a body in front. People take the leader's target while there is room on it (three), get
enemies off the badly hurt, do not chase alone, and under a third of their health get behind a shield or a Priest, once in twelve seconds.
Tags over their heads say so. 34 cases, 1711 checks, 0 failed. 60 fights a row without orders, before and after: Floor 2 at level 1 won 63% and 52%
(error about 6 either way, so a little harder), at levels 5 and 9 the same. Floor 3 at level 9, 33% and 27%, measured before the room-for-three rule.
The check that people stay in view averaged six fights and failed on two bad ones. It now averages 24 with the same limit of 6%. Over 80 fights a
version, old and new are the same within the error. Not measured on Hardcore or Unmeasurable. Weak: the squad falls back only 0.5 to 0.8 times a
fight, because most squads have no shield and no Priest.

**3. Combat with more to decide.** Everybody has breath (`wind`): blows, blocks and shots spend it, standing back or a flare brings it back, and without
it they are slower and stop blocking. Raiders wind up a heavy blow on marked ground: step off it and he is open, a shield with breath left
stops it, an act breaks it off. One act for each weapon (`acts` in `data/heroes.json`): Stand fast, Sweep, Crush, Slip behind, Pin down, Great fire, and
Keep them for a Priest. People use it on their own judgement, and a flare makes everybody in its light use it at once. A blow from
behind does 15% more, except in the opening of the palisade, and mud halves dodging. Case `x_acts`. `tests/OrdersTrial.gd` measures what orders are worth.
Floor 2 at level 1, 40 fights each: no orders 55% won and 3.1 dead, a flare whenever it can be paid for 85% and 2.1, waiting with it until three acts are ready
70% and 2.5 (the difference between those two is within what 40 fights can show). 60 fights with the plan bot: Floor 1 always won, Floor 2 at levels 1, 5 and 9 72%, 100%,
100%, Floor 3 2%, 3%, 35%. Not measured on Hardcore, Unmeasurable or the missions. Weak: pulling a tired person back with an arrow is worth nothing that can
be measured (57% against 55%). No high ground: the floors stay as they are.

**3c. Faces again, at the owner's word ("more handsome and prettier", then "no princess eyes", "not like Sims").** Tried: soft shading, larger eyes, coloured lids. Rejected
by the owner, kept only in the history of this log. What stayed, on top of the ink and hard shadow from before: six new cuts (curtains, wolf, swept, waves, hime, lob) for new people
(`cuts` in `data/looks.json`, `visual["cut"]`), hair that starts lower and fades into the skin, temples and sideburns, lashes that no longer tear, brows of single hairs,
short beards and moustaches painted on the skin. `tests/Crowd.gd -- close` shows eight faces at full size. People from before keep their genes and their cut; only the drawing is better.
**The owner's taste, for anything drawn from here on: adult and drawn, with ink lines and hard shadow. Not soft, not smooth, not doll-like, no large eyes.**

**Swarm, stopped by the owner at 20% usage.** Ten branches, each in `../sw-<name>`, none merged. Nothing marked WIP may be merged before the import, its own case, the whole suite and a look at the client.
- `s-lobbyhud` 48b0770: small portraits keep the hair. Checked by two cases. The four screens are planned, not begun.
- `s-crafts` 8ab1a3b: synthesis with both people large, the lost in pencil in the Archive. One case passed. 59ce468 is WIP, never run (pencil hood, `synthesis_problem()`). Overlaps `s-lobbyhud` in `Portrait.gd`.
- `s-fighthud` f5d608f: squad cards with whole faces, the dead stay on paper. Two cases passed; x_screens, small screen and frame time open. Controls, effects and the end of a fight not begun.
- `s-foes` 1f285f4: enemies as a group. Four cases passed. Balance afterwards not measured: `runs/foes-measure.sh`, compare `runs/foes-before.txt`. The squad's half not begun.
- `s-sprites` cd7952a tool, e2c8149 WIP: poses and proportions. Look at `runs/sw-sprites-compare.png` first. People are baked by `tools/art/bake.py`.
- `s-menus` f0867bb WIP: title as a full picture; heads too large, haze too strong. Loading and summon not begun. Slowest switch is base to Tower, 0.5 to 1.2 s.
- `s-sight` 1ee2f6f WIP: rules of Infiltration, 36 checks pass, 2 fail (a guard stays calm). No screen, bot or balance.
- `s-life` WIP, never run: morning plans, a pupil's saying, the death day every 14 days. Beds, work left undone and requests not begun.
- `s-place` ac08c11 WIP, never run: worn ground from the routes people walk.
- `s-hunt`: no commits. By reading only: the same person twice in `start_mock`; moving round the terraces washes stress off for free; armour lost in synthesis and all gear on dismissal; `Dilemma.answer` stores a name in `who_id`; CUT, LOOK, FACE, MISSION missing from `SeedManager.STREAMS`; "Crush" does not break off a boss's act though its text says so.
Order to continue: lobbyhud, crafts 8ab1a3b, fighthud, foes, then the WIP ones.

**Four swarm branches merged** (`s-lobbyhud`, `s-crafts`, `s-fighthud`, `s-foes`). Whole heads on small portraits and centred whichever way they look, synthesis with both people large,
the dead in pencil on their card and in the Archive, enemies who decide as a group (`core/combat/WarBand.gd`). Their pull towards lone, hurt or chieftain-fighting people was halved:
at full strength Floor 3 at level 9 fell from 34% to 24% won over 120 fights, now 30% over 120. Other floors and both missions within a few points. 36 cases, 1785 checks.

**The owner lifted the rule against new floors: "lets aim for 10 floors".** Floors 1 to 3 stay as they are, 4 to 10 are to be built.


**Floors 4 to 10 and nine new kinds of enemy.** Toll Gate (shields), Night Camp (Warlord with a horn), Gorge (wargs, both cliffs), Long Trench (mud, toads that hold people),
Second Palisade (standards), Warlord's Gate (a siege), Hall of Stolen Crowns (Overlord, three marks at once). New kinds: spearman, shieldbearer, cutpurse, standard-bearer, firebrand, warg, warg
rider, mire toad, hobgoblin sergeant. Six elite traits. Heads, clothes and four colourings vary from one to the next, by uid, picture only. Drawn in `tools/art/sets/beasts.py`.
**The drawing cache is not in git and the old copies are out of date: rebuild it from `assets/sprites.png` before baking a single part**, or hair and armour silently go back to old drawings.
`might` on a floor row is the one number for its difficulty. 32 fights each, plan bot, untrained skills, floor:level won/dead: 4:10 75%/2.8, 5:12 56%/3.4, 6:13 91%/2.5, 7:14 75%/2.9, 8:16 81%/2.8,
9:17 94%/1.2, 10:20 47%/3.8. Floor 2 at level 1 is unchanged (75%). Not measured: a whole account climbing from 1 to 10, Hardcore, Unmeasurable.

**After the owner played (docs/PLAYER_BRIEF.md): fighters who want to live, orders to everyone, Build as a drawer, candidates for six screens.** `core/combat/SquadMind.gd` holds the squad's plan and the stepping back.
Same 48 fights, before and after: Floor 2 dead 2.60 to 1.94, won 71% to 83%. Floor 3 did not move (29%, was 33% in that sample): one chieftain hits everybody, so there is seldom anybody fresher to go behind. It is now harder than Floor 4.
Stepping back alone saved few (4 of 29 came home). Binding the wound is what made it pay. Holding the badly hurt in reserve cost more than it saved and was taken out.
Floors 4 to 10 again, 32 fights, won/dead: 4 94%/2.1, 5 53%/3.5, 6 88%/2.7, 7 78%/2.8, 8 81%/2.8, 9 59%/1.1, 10 50%/3.6.
