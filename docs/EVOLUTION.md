# Minds that learn: how people, squads, the house and the enemy change from what happens

What this is, why it is built this way, what was measured, and what was not. The research behind it is in
[research/ai/MATRIX.md](research/ai/MATRIX.md) (79 sources side by side), [research/ai/minds_and_societies.md](research/ai/minds_and_societies.md)
and [research/ai/learning_and_combat.md](research/ai/learning_and_combat.md). Source numbers below are theirs: M is the first, L the second.

Labels: **[E]** established in shipped games or repeated studies. **[X]** experimental, shown in papers or prototypes. **[A]** our adaptation of
something published. **[O]** our own, with no published test we know of. **[?]** not verified.

## 1. In one page

- The fight is still decided by the same scorer: hard rules in order, then a sum of named reasons. Learning moves a few of the
  reasons by a bounded amount. Nothing in the game writes or runs new code.
- A fight writes down what happened to each person. Nothing reads that during the fight, so watching cannot change it.
- Afterwards each survivor reads one thing into each of those moments. Which one follows from their traits, a bent of their own, and what
  they believe already. Readings are evidence. Evidence from one fight is never enough.
- With enough of it they try one thing. After three more fights with that sort of enemy it is kept, halved or given up.
- A squad is not an object. What it can do together is what its members carry about each other.
- The enemy learns only if one of them got away or was left standing. It learns whom to go for, never to be stronger.
- A way of fighting can be taught, and becomes a custom of the house when several people hold it. Memories are never passed on.
- New combinations are bred offline. The result is a small table of numbers, and nobody is handed one.

| What | File | Saved in |
|---|---|---|
| The numbers a fight reads | `core/evolve/Ways.gd` | `CombatUnit.sway.ways`, `CombatSimulator.mind.folk` |
| What a fight writes down | `core/evolve/Lived.gd` | `CombatUnit.lived` |
| People: evidence, trial, verdict | `core/evolve/Habits.gd` | `HeroData.habits` |
| Squads: how well they know each other, which plans they trust | `core/evolve/Drill.gd` | `HeroData.habits.with`, `.plans` |
| The other side | `core/evolve/Folk.gd` | `GameSession.evolve.folk` |
| Teachers and customs | `core/evolve/Custom.gd` | `GameSession.evolve.custom` |
| Every rate, limit and sentence | `data/ways.json`, `data/schools.json` | |
| Breeding | `tools/dev/breed.py`, `tests/Breed.gd` | |
| Trials and the report for whoever works on this | `tests/WayTrial.gd`, `tests/LifeTrial.gd`, `tests/Minds.gd` | |
| Checks | `tests/cases/x_evolve.gd` | |

## 2. What was adopted, and what was not

| Candidate | Verdict | Why |
|---|---|---|
| Utility scoring with personal weights (Killzone L:S40, XCOM L:S44, Guild Wars 2 M:S9) | **Kept, extended** [E] | It is what the game already had, shipped games got distinct characters from weights alone, and every number has a name |
| GOAP and HTN planners (F.E.A.R. M:S1, M:S5, M:S6) | Not adopted | Plans in a fast squad fight go stale (M:S7). Taken over: squad orders as one reason among others, and saying the reason aloud |
| LimboAI 1.9.0 (M:S4) | Not adopted | Healthy, MIT, needs Godot 4.8. But it has no scoring, memory or learning, and its random tasks use the engine's global chance, which would break our seeds |
| Generative Agents, Concordia (M:S2, M:S3) | Two ideas only | Kept: small events add up until something is concluded, and every conclusion names its evidence. Not kept: a language model. The published retrieval code also gives the *oldest* memory the most recency; we checked that in its source |
| Dynamic scripting (L:S30) | **Adapted** [A] | Weights change after a fight around a break-even point, and stay readable. Too slow alone: 12 to 137 fights on average |
| Evolution first, learning after (L:S32) | **Adapted** [A] | Shortened learning in a strategy game. It is why the start is hand-made judgement and not zero knowledge |
| Few-sample shrinkage and fading (L:S14, L:S15) | **Adapted** [A] | Fading evidence, and bounded steps from a strong start |
| MAP-Elites with re-testing (L:S16, L:S19, L:S20) | **Adapted** [A], offline | Keeps many good answers instead of one, and does not trust a lucky one |
| NEAT-Python, EvoTorch, pyribs (L:S6, L:S5, L:S17) | Not used | Sound, but for 32 numbers with a Godot process as the judge, 200 lines of our own are lighter than their dependencies |
| Godot RL Agents, RLlib, PettingZoo (L:S3, L:S7, L:S1) | Not adopted | Needs C# and ONNX on Android, millions of steps, and cannot say why. Taken over: the test that runs two copies with one seed |
| OpenSpiel (L:S2) | Idea only | Both sides are judged against more than the newest rival |
| Organisational learning (M:S21 to M:S23) | **Adapted** [A] | Fights that were trivial or hopeless teach little: a lesson can feel strong and be wrong |
| Cultural transmission (M:S19, M:S20) | **Adapted** [A] | Teaching loses something, and a custom needs living people who do it |

No code from any of them is in the game. Ideas and formulas only, so no licence applies to us. `docs/licenses.md` needs no new line.

## 3. Three layers

**During a fight.** Numbers are read and not changed. They are worked out before the door opens and saved with the fight, so a
fight can be saved, resumed and watched again exactly. There is no learning at 20 steps a second.

**Between fights.** `GameSession._learn_from_it` runs once after a fight, `Custom.dawn` and `Folk.dawn` once a day. No chance is used, so no
new stream of `SeedManager` was needed: the same life gives the same person.

**Offline.** `tools/dev/breed.py` on a computer. Its result is data that has been checked on fights it was not bred on.

### How each part works, and what else was possible

**Reading a moment [O].** Problem: with 5 to 40 fights in a life nobody can learn from winning and losing alone. Ten tries tell a 60% option from
a 40% one only three times in four (L, finding 5). So the evidence is what happened to them: caught alone, hit with no breath left, a
friend saved. Alternatives were a bandit over stances (too few samples) and a network (cannot explain itself). Limit: what a moment
can mean was written by us. The table is in `data/ways.json`, and the trial that follows is there because a reading can be wrong.

**On trial [A].** A lesson that felt right can be wrong. Everything new is judged against what this person was used to with that sort of
enemy, allowing for a worse start (`mind.edge0`). Limit: three fights are a weak test. It catches what is clearly bad, not what is a
little worse. That is why a step is small and the ends are fixed.

**Squads without a squad [O].** Problem: a squad bonus that belongs to a squad id is a fixed tree with another name. Here two people know
each other by the fights they shared, the lower count of the two. The plans of `SquadMind` are liked or not by each person. What five people
agree on counts only as far as they know each other. Replace one, and it is weaker at once. The newcomer learns it by being there.

**The other side [O].** Problem: enemies that know what they cannot know feel like cheating. Here a witness is needed. Knowledge belongs to
a floor, reaches its neighbours a day later and weaker, and fades. All answers together have a ceiling, so each one costs them another. The page
before the door says what they have learned, who saw it, and what can be done about it. No stat is ever touched; a check holds that.

**Customs [A].** Two people sure of the same way make it a custom, named after whoever had it first. Everybody who lives here drifts to
part of it, except in what they tried themselves and gave up or see the other way. When nobody does it any more it fades.

**Falling into place [O].** Whoever has found two parts of a bred way of fighting may try the third. The table never gives anybody a
first step.

## 4. Safe

- Every value has fixed ends in `data/ways.json`. `Habits.sound`, `Folk.sound` and `Custom.sound` bring a loaded file back inside them and drop
  what they do not understand: not-a-number, unknown names, broken rows. One bad row does not cost the rest.
- An old save has none of this and opens as people who have learned nothing, which is exactly the old game: 18 fights on nine floors are
  the same to the last decimal as before.
- Rolling back: each change holds the value it came from, and giving up restores it. `"on": false` in `data/ways.json` puts everybody back
  on the starting judgement without losing what they learned.
- `version` is written into every save, so a later change of rules can tell what it is looking at.
- Chance: none. No clock, no `randi()`, no network, no language model.

## 5. Gaps

What we looked for and did not find. One search a topic in English is weak evidence, so this is not a claim to be the first.

- A tested rule from "recorded event" to "decision weight" for a person who may die after ten fights.
- A light way to share out the credit for a squad fight between its members. Ours scores what happened to each and is not proven better.
- Group learning that is limited to what surviving witnesses saw.
- Whether players notice, or like, a person whose judgement shifts by a tenth. **We have not tested that either.**

## 6. A legal question for the owner

US patent 10,926,179 ("Nemesis") is listed as active until August 2036, with two more like it. We checked the status and a summary of
claim 1: an event between a character controlled by the player and a first enemy changes the parameters of a second enemy, and the game shows
that change. Here the player controls no figure in the fight, floors learn and not enemies, and there are no ranks. **Whether that is enough
is for a patent lawyer and not for us.** The game already had an elite who keeps a dead hero's weapon (`Nemesis.gd`), and the same question
applies to it. Before a release in the US, ask. To leave the enemy side out, empty `folk_learn.seen` in `data/ways.json`.

