# Learning, evolution and combat AI: what the sources support

Research date: 30 December 2026. Repository facts were read on that day.

How to read this file:

- **[S12]** points to the numbered source register in section 7. Every register line has a link and says how far the source was opened.
- Source kinds: peer-reviewed, preprint, talk, documentation, code, secondary.
- **Shown** means a source measured it. **Inference** means it is our reasoning from the sources. **Our number** means a starting value we chose; no source proves it for this game.
- Nothing fetched was run, built or installed.

---

## 1. What this means for us

### Verdict

**Evolve the parameters of the existing utility policy. Do not train deep RL. Do not ship evolved networks in the first version.**

| Option | Tiny data per hero | Explainable | Exact replay | No CUDA | Android | Verdict |
|---|---|---|---|---|---|---|
| Evolve about 10 to 25 bounded weights offline, ship a table, nudge a few weights at runtime | Good: a hero moves a few numbers from a strong start | Good: every number has a name | Good: table lookup and integer sums | Good: work is plain CPU simulation | Good: no new runtime | **Do this** |
| Evolve small networks offline (NEAT, or a fixed small net) | Offline only; no safe per-hero learning | Weak | Possible, but float inference must match on every device | Works on CPU | A small forward pass is cheap | Keep as a later experiment |
| Deep RL (PPO, QMIX, MAPPO, a league) | No: millions of steps | Poor | Training is seed-sensitive; inference adds a runtime | Poor fit | Needs ONNX with C#, or a native extension | **Reject for now** |

Confidence in the verdict: high for rejecting per-hero deep learning, high for starting with weights, medium for weights beating a small network in final strength. Nobody has measured that last point on our game.

### The findings that should decide the design

**1. The structure we already have is the one that shipped.**
Killzone scored positions with a weighted sum of simple factors (proximity 20, partial cover 40, cover from other threats 20, preferred range 10) [S40]. XCOM: Enemy Unknown scored tiles and abilities, then chose at random with weight on high scores; different weights gave each alien its own character [S44]. One press summary counts about 17 behaviour sets; we saw that number only in a search summary. The Last of Us rated posts with normalised criteria and shipped 17 post selectors [S41]. Personality came from changing weights, not from changing the algorithm.
*Sure: high for Killzone and The Last of Us (developers' own texts), medium for XCOM (press reports of a talk).*

**2. Evolving weights with MAP-Elites has worked on a nearby problem.**
Dockhorn and others evolved 11 script weights, each with 5 allowed values, in a turn-based strategy game. They used 40 random starts, 500 iterations and 20 games per candidate. That is about 10,800 games. They got maps with 30, 23 and 14 different play styles [S22, section V].
*Sure: high that it works there; medium that it transfers to a real-time squad fight.*

**3. Archive scores cannot be trusted without a separate validation.**
In that same study six reported elites were replayed over 500 games. Three fell (60% to 55.2%, 75% to 70.2%, 85% to 74.37%). Three held or rose (75% to 75.2%, 60% to 62%, 50% to 58.1%) [S22, Table II]. So 20 games per candidate gave errors of up to 11 points. The best-looking elite fell the most. An archive that keeps the highest score also keeps lucky results. Our own calculation shows how large that can get: if 50 candidates are all truly 50% and each gets 10 fights, the best one will look like about 84% on average. With 30 fights it still looks like 70%.
*Sure: high for the mechanism; the six elites are a small sample.*

**4. Telling two policies apart usually takes hundreds of fights.**
At 80% power and 5% error: a 20-point gap needs about 93 fights per policy, a 10-point gap about 388, a 5-point gap about 1,565. See section 3.6.
*Sure: high (standard arithmetic).*

**5. So one hero can never "learn what works" by win rate alone.**
A life has 5 to 40 expeditions. Even between a 60% option and a 40% option, 10 trials split evenly pick the right one only about 74% of the time; 40 trials give about 89% (our calculation). Runtime learning must therefore be a small, bounded lean from a strong shared baseline. It must use more signals than win or loss.
*Sure: high.*

**6. Dynamic scripting is the best precedent for online learning, but it is too slow for one hero.**
It changes rule weights after each fight and keeps their sum constant. From equal starting weights it needed on average 12 to 137 fights to overtake a fixed tactic, and the worst single run needed 1,767 [S30, Table 5.1]. It was tested in *Neverwinter Nights* as well as in a simulation. Better starting rules, found by offline evolution, shortened learning in a strategy game [S32].
*Sure: high. This pairs exactly with our plan: evolve offline, then adapt a little.*

**7. The same seeds for every candidate are our biggest free gain, if the random streams are separate.**
Shared seeds cut the variance of a difference by twice the covariance [S37]. If paired results correlate at 0.5, the 10-point case falls from 388 to about 198 seeds. But one shared stream breaks as soon as two policies draw a different number of times. Each purpose needs its own stream.
*Sure: high for the theory, unknown for our correlation. Measure it first.*

**8. Re-test elites inside the archive.**
Methods that re-evaluate the archive beat plain MAP-Elites under noise [S19, S20]. The newest one spends 25% of each generation on re-testing elites and keeps 8 candidates per cell [S20]. EvoTorch re-evaluates by default for the same reason [S5, `algorithms/mapelites.py`].
*Sure: high on robot benchmarks, medium for games.*

**9. Both sides must be tested against a pool, never only against the newest rival.**
In AlphaStar's ablation, plain self-play had a high Elo but its worst win rate against its own past was 46%; adding prioritised past opponents raised this to 71% [S24, Fig. 3]. In a small Go study, removing the hall of fame raised the needed generations from 7 to 12, and removing fitness sharing raised it to 29 [S26, Table 1].
*Sure: high for the principle, low for exact numbers in our game.*

**10. The Godot path to deep RL does not suit an Android GDScript game.**
Godot RL Agents runs trained models through a C# class and ONNX Runtime 1.15.1; its sample project targets Godot 4.0 and .NET 6 [S3]. Godot 4.8 still calls C# on Android experimental [S46]. A newer C++ extension avoids C#, but its Android arm64 build has not been checked on a real device [S4].
*Sure: high.*

**11. The graphics card does not help.**
The current ROCm support list starts at RDNA 2 for Radeon cards and does not list Polaris or the RX 470 [S47]. NEAT-Python's optional GPU code needs CUDA [S6]. Our cost is the simulation, which runs on the CPU anyway. Eight cores are the budget.
*Sure: high.*

**12. Coordination should use roles and limits, not learning.**
The Last of Us used one coordinator that hands out roles such as flanker or shooter [S41]. Kingdoms of Amalur limited attackers with two budgets, grid capacity and attack capacity, and scaled difficulty by changing them [S42]. Halo 3 put squads into prioritised tasks with capacities [S43]. These are readable and deterministic. Their limits are good parameters to evolve.
*Sure: high.*

**13. Hidden adaptation can work, but secret difficulty is a risk.**
In one study of 42 people, players with a secretly adjusted timer felt more immersed and nobody noticed [S38]. Another found that automatic adjustment affects how much control players feel they have [S39]. A permadeath game depends on fairness. So adapt style and show the reason, and do not secretly tune strength to the player.
*Sure: medium; both studies are small and not about squad tactics.*

**14. "Enemies remember you" needs a legal check before release.**
US patent 10,926,179 is listed as active until August 2036. Claim 1 is wide: an event between the player's avatar and one enemy leads to changed parameters for a second enemy, and the game outputs an indication of the change [S45]. Survivors that report back and change their group may come close. This is a flag, not legal advice.
*Sure: high that the patent exists and what the claim says; we cannot judge whether it applies.*

**15. A useful starting point in GDScript already exists.**
`godot-native-rl` (MIT) contains evolution strategies, separable CMA-ES, shared seeds, an opponent pool and Elo in plain GDScript [S4]. Its evolution code can be read and adapted without using its neural-network part. It is young: created in May 2026.
*Sure: high that it exists and what the code contains; we did not run it.*

### The design these findings point to

1. **Offline:** MAP-Elites over a short vector of named weights. Shared seeds. Hall of fame on both sides. Independent validation. Export one integer table.
2. **At runtime:** each hero, squad and enemy group stores a small offset from its table row. Offsets are bounded, shrink towards zero, fade over time and list the events that caused them.
3. **Diversity:** comes from different table rows, not from noise. Two heroes with the same history still differ because they started from different elites.
4. **Reversible:** keep the evidence, not only the result. Recompute the offsets from the evidence. Deleting one event then restores the earlier state exactly.

---

## 2. Source entries

Each entry uses the same fields. "Runtime cost" means cost in the shipped game unless it says otherwise.

### 2A. The six requested sources

**PettingZoo** [S1]
- Authors: J. K. Terry and others; now Farama Foundation.
- Publication: preprint 2020 (arXiv 2009.14471), later NeurIPS 2021; documentation; code.
- Research problem: one common interface for multi-agent RL environments.
- Architecture: the Agent Environment Cycle (agents act in turn) plus a parallel interface where all act at once (`pettingzoo/utils/env.py`, class `ParallelEnv`).
- Main algorithms: none. It is an interface with example environments.
- Strengths: the paper documents real bugs caused by unclear step order (section 4). `test/seed_test.py` runs two copies with one seed and compares every output.
- Limitations: Python only. Windows is not officially supported. It gives no training and no speed.
- Runtime cost: none; it would never ship.
- Integration: only if we later want Python RL. We would need a bridge process to headless Godot.
- License: MIT.
- Reusability: idea only. Copy the two-copies seed test and the rule that step order is explicit.
- Relevance: low for the product, medium for test design.
- Health: v1.28.0 on 30 Nov 2026; last commit 29 Dec 2026; 12 open issues; Python 3.11 or newer; needs numpy 2 and gymnasium 1.1; has a test suite.

**OpenSpiel** [S2]
- Authors: Marc Lanctot and others, DeepMind.
- Publication: preprint 2019 (arXiv 1908.09453); documentation; code.
- Research problem: shared games and algorithms for learning and search in games.
- Architecture: C++ core with Python. Games are state trees, and chance is an explicit player.
- Main algorithms: CFR, fictitious play, PSRO, replicator dynamics, alpha-rank, Elo, Nash averaging.
- Strengths: small, readable references. `python/egt/dynamics.py`, function `replicator`, is one line of maths. `python/algorithms/psro_v2/psro_v2.py` shows how to keep a payoff table, with `sims_per_entry` fights per pair.
- Limitations: built for board, card and matrix games. A 20 Hz fight with 30 units does not fit its state tree.
- Runtime cost: none; offline only.
- Integration: export our payoff table as numbers and analyse it, or port the few lines we need.
- License: Apache-2.0.
- Reusability: adapt the analysis; do not port the game into it.
- Relevance: medium. Best source for league analysis.
- Health: v2.0.2 on 12 Aug 2026; last commit in our clone 13 Nov 2026; 47 open issues; wheels for Linux, macOS arm64 and Windows; large test suite.

**Godot RL Agents** [S3]
- Authors: Edward Beeching, Jilles Debangoye, Olivier Simonin, Christian Wolf.
- Publication: workshop paper (AAAI 2022 workshop, arXiv 2112.03636); code.
- Research problem: train Godot characters with Python RL libraries.
- Architecture: a Godot plugin talks over TCP to Python (`addons/godot_rl_agents/sync.gd`). Trained models are exported to ONNX and run in Godot through C#.
- Main algorithms: none of its own; wraps Stable-Baselines3, Sample Factory, RLlib and CleanRL.
- Strengths: easy sensors and examples. The paper reports about 12,000 interactions per second with 4 processes on a laptop, in simple scenes.
- Limitations: it speeds up time by raising `Engine.physics_ticks_per_second` and `Engine.time_scale`, which is a poor match for our own fixed step. ONNX support is called experimental. Closed issue 234 was about action order being swapped in ONNX inference.
- Runtime cost: a C# build of Godot plus ONNX Runtime. ONNX Runtime's own page gives 24.4 MB for the full Android package and 7.5 MB for a custom one (version 1.18) [S48].
- Integration: **Godot 4.8 is not stated as supported.** The plugin project declares Godot 4.0, `Godot.NET.Sdk/4.0.3`, `net6.0` and OnnxRuntime 1.15.1. The GDScript part may load in 4.8; we did not test it. On Android we would need the C# engine, which Godot 4.8 documents as experimental [S46].
- License: MIT for both repositories.
- Reusability: idea only.
- Relevance: low.
- Health: Python release 0.8.2 on 25 Feb 2025; last merge 13 Jun 2026; 19 open issues. The plugin has no GitHub release, 4 open issues and no test files. The Python side caps versions (torch up to 2.8.0, gymnasium up to 1.0.0).

**NEAT-Python** [S6]
- Authors: CodeReclaimers and contributors; the NEAT algorithm is by Stanley and Miikkulainen (2002).
- Publication: code and documentation.
- Research problem: evolve both the shape and the weights of small neural networks.
- Architecture: pure Python; genome, species, reproduction and reporters are separate classes.
- Main algorithms: NEAT with species and innovation numbers.
- Strengths: seeds are supported, including per-genome seeds in parallel runs (`docs/reproducibility.rst`). Networks export to plain JSON (`neat/export`). The cookbook names a noisy fitness function as a known cause of trouble.
- Limitations: Python controls the loop, so each candidate must be sent to Godot. Version 2.1.0 changed several behaviours, so results differ between versions.
- Runtime cost: a small network is cheap, but we would write and test the evaluator in GDScript.
- Integration: JSON network to typed arrays. Sums of floats must match across devices, or decisions must be quantised.
- License: BSD-3-Clause.
- Reusability: adapt, only for an experiment.
- Relevance: medium-low.
- Health: GitHub's latest release is v2.0.1 (14 Mar 2026) while the source says 2.1.0; PyPI showed 2.0.0. Last commit 23 May 2026; 0 open issues; Python 3.8 or newer; 51 test-named files. GPU code needs CUDA 12.

**EvoTorch** [S5]
- Authors: Nihat Engin Toklu, Timothy Atkinson, Vojtech Micka, Pawel Liskowski, Rupesh Kumar Srivastava (NNAISENSE).
- Publication: preprint 2023 (arXiv 2302.12600); documentation; code.
- Research problem: fast evolutionary computation on PyTorch.
- Architecture: a `Problem` object, a `SearchAlgorithm` object, and Ray workers for parallel work.
- Main algorithms: PGPE, XNES, SNES, CMA-ES, CEM, genetic algorithm, CoSyNE, MAP-Elites.
- Strengths: many methods behind one interface. Runs on CPU with `num_actors`. MAP-Elites re-evaluates old solutions by default and explains why.
- Limitations: heavy packages (torch, ray, pandas) for a problem with 20 numbers. The paper's speed gains come from four Tesla V100 cards; ours would not.
- Runtime cost: none; offline only.
- Integration: a Python function that starts headless Godot and reads a result file.
- License: Apache-2.0.
- Reusability: usable directly offline, but pyribs or our own loop is lighter.
- Relevance: medium.
- Health: v0.6.1 on 14 May 2025, also the last commit in our clone; 14 open issues; Python 3.10 to 3.13; has tests. Slow-moving.

**Ray RLlib** [S7]
- Authors: the Ray project (Anyscale and contributors).
- Publication: documentation; code.
- Research problem: scalable RL training.
- Architecture: `EnvRunner` workers collect data, `Learner` workers train, PyTorch models. Each agent maps to one policy through `policy_mapping_fn`.
- Main algorithms: PPO, APPO, IMPALA, SAC, DQN, DreamerV3, BC, CQL, MARWIL.
- Strengths: can freeze some policies while others learn (`policies_to_train`), which is what self-play needs. Can connect to an outside program over TCP.
- Limitations: the multi-agent page says such environments cannot yet be vectorised. The library is very large and changes often.
- Runtime cost: none in the game, but a trained network must then be shipped.
- Integration: poor. Needs a bridge, a network runtime and millions of steps.
- License: Apache-2.0.
- Reusability: idea only.
- Relevance: low.
- Health: Ray 2.61.0 on 5 Dec 2026; very active; about 4,000 open issues and pull requests for all of Ray.

### 2B. Quality diversity and evolution

**godot-native-rl** [S4]
- Authors: Andreas Schmidt (minigraphx).
- Publication: code and documentation.
- Research problem: train and run small policies inside Godot without Python or C#.
- Architecture: C++ extension with ncnn for networks; GDScript for training.
- Main algorithms: OpenAI-style ES (`training/es_math.gd`), separable CMA-ES (`training/cma_math.gd`), opponent pool, self-play manager, Elo.
- Strengths: `es_trainer.gd` gives every candidate the same episode seeds and explains a subtle trap: late events from the old episode must use up the old stream before the new seed is set. Its README reports a mean of 13.4 for CMA-ES against 2.3 for plain ES in one test with the same budget.
- Limitations: made for networks. Its author reports that evolution could not improve policies when physics could not be seeded. Young project.
- Runtime cost: none if we take only the maths files; otherwise a native library.
- Integration: Godot 4.5 or newer; tests run on 4.5.2 and 4.6.3, so 4.8 is not proven. Android arm64 is checked for symbols only.
- License: MIT.
- Reusability: adapt `cma_math.gd`, the seed handling and `opponent_pool.gd`.
- Relevance: high.
- Health: v0.4.0 on 15 Jul 2026; 11 open issues and pull requests; large test folder.

**MAP-Elites** [S16]
- Authors: Jean-Baptiste Mouret, Jeff Clune. Publication: preprint 2015 (arXiv 1504.04909).
- Research problem: find many good and different solutions instead of one.
- Architecture: a grid over chosen behaviour features; one best solution per cell.
- Main algorithms: random start, pick an elite, mutate, test, keep if the cell is empty or worse.
- Strengths: very simple; the grid is itself an explanation of the design space.
- Limitations: assumes one test gives the true score. The paper calls itself an early draft with preliminary experiments.
- Runtime cost: none; the table ships.
- Integration: about 100 to 200 lines of tool code (our estimate).
- License: paper; no code needed.
- Reusability: adapt.
- Relevance: very high.

**pyribs** [S17]
- Authors: ICAROS Lab, University of Southern California. Publication: code and documentation.
- Research problem: a small, flexible quality-diversity library.
- Architecture: archive, emitter and scheduler with an ask-and-tell loop.
- Main algorithms: MAP-Elites, CMA-ME, CMA-MAE, sliding boundaries, novelty archives, bandit scheduler.
- Strengths: ask-and-tell suits an outside simulator. CPU only is fine.
- Limitations: marked beta. We found no built-in re-testing of elites in the archive files, so noise handling is our job. The `learning_rate` and `threshold_min` options soften acceptance but do not re-test.
- Runtime cost: none. Integration: Python asks for weights, headless Godot returns score and features.
- License: MIT. Reusability: direct, offline.
- Relevance: high.
- Health: v0.12.2 on 23 Nov 2026; 4 open issues and pull requests; Python 3.10 or newer; good tests.

**CMA-ME** [S18]
- Authors: Matthew Fontaine, Julian Togelius, Stefanos Nikolaidis, Amy Hoover. Publication: GECCO 2020 (arXiv 1912.02400), peer-reviewed.
- Research problem: fill an archive faster in continuous spaces.
- Architecture: CMA-ES searches inside MAP-Elites. Main algorithms: emitters ranked by archive improvement.
- Strengths: learns step size and direction. Limitations: ranking is easily misled by noisy scores.
- Runtime cost: none. Integration: through pyribs. License: MIT in pyribs.
- Reusability: direct, as a second step after plain MAP-Elites works.
- Relevance: medium.

**Uncertain quality diversity: Adaptive sampling, Deep-Grid, Archive-sampling** [S19]
- Authors: Manon Flageat, Antoine Cully; adaptive sampling is by Niels Justesen, Sebastian Risi, Jean-Baptiste Mouret (GECCO 2019 companion).
- Publication: arXiv 2302.00463 and 2006.14253.
- Research problem: MAP-Elites when both score and features are noisy.
- Architecture: extra depth per cell plus repeated tests.
- Main algorithms: re-test the archive each generation; spend more tests on contested elites.
- Strengths: names two separate problems, wrong estimates and unreliable solutions. Reports that plain MAP-Elites prefers solutions whose behaviour varies a lot.
- Limitations: robot tasks and thousands of parallel tests. Full archive re-testing is costly on 8 cores.
- Runtime cost: none. Integration: use inside our tool. License: papers.
- Reusability: adapt. Relevance: very high.

**Extract-QD / Extract-ME** [S20]
- Authors: Manon Flageat, Johann Huber, François Helenon, Stéphane Doncieux, Antoine Cully.
- Publication: preprint 2025 (arXiv 2502.06585).
- Research problem: one reliable default for noisy quality diversity.
- Architecture: MAP-Elites plus depth, a results buffer and an extraction step.
- Main algorithms: 25% of tests go to re-testing elites, more often to those near the top of a cell; depth 8.
- Strengths: matched or beat earlier methods on its benchmarks, with 10 seeds each.
- Limitations: benchmarks are not games. Runtime cost: none.
- Integration: a small change to our loop. License: paper.
- Reusability: adapt. Relevance: very high.

**Play styles for strategy games (Tribes)** [S22]
- Authors: Diego Perez-Liebana, Cristina Guerrero-Romero, Alexander Dockhorn, Linjie Xu, Jorge Hurtado, Dominik Jeurissen.
- Publication: IEEE Conference on Games 2021 (arXiv 2104.08641), peer-reviewed.
- Research problem: different play styles without losing strength.
- Architecture: weighted scripts guide a tree search; MAP-Elites evolves the weights.
- Main algorithms: portfolio MCTS, MAP-Elites. Numbers are in finding 2.
- Strengths: the closest match to our offline tool; includes an honest validation.
- Limitations: turn-based, one fixed opponent, small archive. The authors suggest a noise-aware optimiser as future work.
- Runtime cost: its tree search is too heavy for us, but the weights are not.
- Integration: copy the method, not the agent. License: paper; code licence not checked.
- Reusability: adapt. Relevance: very high.

**GAME: Generational Adversarial MAP-Elites** [S21]
- Authors: Timothée Anne, Noah Syrkis, Sebastian Risi and others. Publication: preprint 2025 (arXiv 2505.06617).
- Research problem: explore both sides of a contest.
- Architecture: one side is frozen as a set of tasks while the other evolves; then they swap.
- Main algorithms: multi-task MAP-Elites, tournament between generations, behaviour trees as genomes.
- Strengths: tested on a battle game with spearmen, archers, cavalry, healers and grenadiers. Later generations improved on earlier ones.
- Limitations: 20 generations with 100,000 tests each, on a GPU simulator. It used one fixed seed for all battles, so robustness to luck was not the question there.
- Runtime cost: none. Integration: use the alternating idea with far fewer tests.
- License: code at github.com/Timothee-ANNE/GAME, licence not checked.
- Reusability: adapt the loop. Relevance: high.

**Rinascimento** [S23]
- Authors: Ivan Bravi, Simon Lucas. Publication: preprint 2021 (arXiv 2106.08371).
- Research problem: map what behaviours a board game allows.
- Architecture: MAP-Elites over agent settings. Main algorithms: MAP-Elites.
- Strengths: finds broken or degenerate play, so the tool doubles as a balance tester.
- Limitations: one board game. Runtime cost: none. Integration: same tool, second use.
- License: paper. Reusability: idea only. Relevance: medium.

**Novelty search and its hybrids** [S27]
- Authors: Joel Lehman, Kenneth Stanley (2011); Edoardo Conti and others (2018, arXiv 1712.06560).
- Publication: Evolutionary Computation 19(2), peer-reviewed; NeurIPS 2018.
- Research problem: goals can mislead search.
- Architecture: score a candidate by distance to its nearest neighbours in behaviour space. Main algorithms: novelty search; hybrids mix reward and novelty.
- Strengths: escapes dead ends in mazes and walking. Limitations: new is not the same as good.
- Runtime cost: none. Integration: MAP-Elites already gives us most of this.
- License: papers. Reusability: idea only. Relevance: medium.

**CMA-ES** [S28]
- Authors: Nikolaus Hansen. Publication: tutorial (arXiv 1604.00772); code `pycma`.
- Research problem: optimise continuous functions without gradients.
- Architecture: a normal distribution whose mean, step size and shape adapt. Main algorithms: CMA-ES.
- Strengths: few settings; default population is 4 + floor(3 ln n), which gives 12 for 20 weights.
- Limitations: finds one answer, not many. Noise calls for a larger population or more tests.
- Runtime cost: none. Integration: polish one elite after MAP-Elites.
- License: BSD-3-Clause for pycma. Reusability: direct, offline. Relevance: medium.
- Health: pycma r4.6.0 on 15 Nov 2026; active.

**OpenAI evolution strategies** [S29]
- Authors: Tim Salimans, Jonathan Ho, Xi Chen, Szymon Sidor, Ilya Sutskever. Publication: preprint 2017 (arXiv 1703.03864).
- Research problem: evolution as a parallel alternative to RL.
- Architecture: many workers that share random seeds. Main algorithms: mirrored sampling, rank shaping.
- Strengths: needs only a final score per episode. Limitations: 3 to 10 times more data than the RL method compared on Atari; the 10-minute result used 1,440 cores, and 18 cores needed 657 minutes.
- Runtime cost: none. Integration: only if we evolve networks.
- License: paper. Reusability: idea only. Relevance: low to medium.

**N-Tuple Bandit Evolutionary Algorithm** [S34]
- Authors: Simon Lucas, Jialin Liu, Diego Perez-Liebana. Publication: 2018 (arXiv 1802.05991) and follow-ups 1901.00723 and 2003.12331.
- Research problem: tune game agents with few, noisy games.
- Architecture: counts and means for each parameter value and each pair of values, with a UCB bonus. Main algorithms: NTBEA.
- Strengths: with only 336 game tests it beat grid search and a sliding-window genetic algorithm. Its tables show which settings matter, so it explains itself.
- Limitations: needs discrete values; finds one setting, not a set of styles.
- Runtime cost: none. Integration: easy, because our weights can have 5 to 9 steps.
- License: paper. Reusability: adapt. Relevance: high.

**Successive halving** [S35]
- Authors: Kevin Jamieson, Ameet Talwalkar. Publication: AISTATS 2016 (arXiv 1502.07943), peer-reviewed.
- Research problem: spend a fixed test budget on the best candidates.
- Architecture: rounds; drop the worse half, double the tests. Main algorithms: successive halving.
- Strengths: simple and parallel. Limitations: may drop a late bloomer early.
- Runtime cost: none. Integration: for choosing finalists. License: paper.
- Reusability: adapt. Relevance: high.

**Population-based training** [S36]
- Authors: Max Jaderberg and others, DeepMind. Publication: preprint 2017 (arXiv 1711.09846).
- Research problem: tune learning settings while training.
- Architecture: 10 to 80 learners; the bottom 20% copy from the top and change slightly.
- Main algorithms: exploit and explore. Strengths: finds schedules, not only values.
- Limitations: made for long network training. Runtime cost: none.
- Integration: not needed for a weight table. License: paper.
- Reusability: idea only. Relevance: low.

### 2C. Self-play, leagues and multi-agent RL

**AlphaStar league** [S24]
- Authors: Oriol Vinyals and others, DeepMind. Publication: Nature 2019, peer-reviewed (author manuscript read).
- Research problem: strong and robust play in StarCraft II.
- Architecture: main agents, main exploiters, league exploiters, frozen past players.
- Main algorithms: prioritised fictitious self-play, league training, imitation of human games.
- Strengths: clear evidence on forgetting and exploitation. In the ablation, adding exploiters raised population robustness from 6% to 35% to 62%.
- Limitations: 12 learning agents, each on 32 TPUs, for 44 days. Without human data the ablation fell to 149 Elo.
- Runtime cost: far too high. Integration: take the opponent sampling rule and one exploiter role.
- License: paper. Reusability: idea only, with one formula to adapt. Relevance: high as a principle.

**PSRO** [S25]
- Authors: Marc Lanctot and others. Publication: NeurIPS 2017 (arXiv 1711.00832), peer-reviewed.
- Research problem: independent learners overfit to their partners and rivals.
- Architecture: a growing set of policies and a payoff table. Main algorithms: best response to a mix of old policies.
- Strengths: covers self-play, fictitious play and double oracle in one view. Limitations: many simulations per table entry.
- Runtime cost: none. Integration: keep a payoff table between elites and hall-of-fame groups.
- License: Apache-2.0 code in OpenSpiel. Reusability: adapt. Relevance: medium-high.

**Coevolution with a hall of fame** [S26]
- Authors: Christopher Rosin, Richard Belew (1997); applied by Alex Lubberts, Risto Miikkulainen (2001).
- Publication: Evolutionary Computation 5(1), peer-reviewed; GECCO 2001 workshop paper.
- Research problem: rivals that evolve together forget old skills.
- Architecture: two populations plus an archive of old champions.
- Main algorithms: competitive fitness sharing, shared sampling, hall of fame.
- Strengths: random picks from the hall of fame worked as well as clever picks, according to the 2001 paper. Limitations: tiny game (small-board Go), few runs.
- Runtime cost: none. Integration: directly in the tool. License: papers.
- Reusability: adapt. Relevance: high. We read the 2001 paper fully and only summaries of the 1997 paper.

**Spinning tops** [S31]
- Authors: Wojciech Czarnecki and others. Publication: NeurIPS 2020 (arXiv 2004.09468), peer-reviewed.
- Research problem: the shape of real games.
- Architecture: theory plus nine games. Main algorithms: Nash clustering.
- Strengths: explains why middle skill levels hold the most rock-paper-scissors cycles, and why a population is needed.
- Limitations: two-player zero-sum symmetric games; ours is not symmetric. Runtime cost: none.
- Integration: one Elo number will hide counters, so report a table. License: paper.
- Reusability: idea only. Relevance: medium.

**QMIX, MAPPO, SMAC and SMACv2** [S8]
- Authors: Tabish Rashid and others (QMIX); Chao Yu and others (MAPPO); Benjamin Ellis and others (SMACv2).
- Publication: ICML 2018; NeurIPS 2022; NeurIPS 2023; all peer-reviewed. Code for SMACv2.
- Research problem: teams of small units learn to fight together.
- Architecture: central information in training, separate decisions in play.
- Main algorithms: QMIX splits a team value into unit values that only push it upwards; MAPPO is PPO with a shared critic.
- Strengths: the closest academic task to ours, squad micromanagement.
- Limitations: about 10 million steps per scenario. MAPPO used a 64-core machine and an RTX 3090. SMACv2 showed that in some old SMAC maps a policy that sees only the clock wins as often as a normal one, because the maps had too little variety.
- Runtime cost: one network pass per unit per decision, plus a runtime. Integration: poor.
- License: MIT for SMACv2 (last commit Feb 2024, 22 open issues and pull requests).
- Reusability: idea only. Relevance: medium. The lesson on varied test maps is important.

**Capture the Flag agents** [S9]
- Authors: Max Jaderberg and others. Publication: Science 2019, peer-reviewed (preprint 1807.01281 read).
- Research problem: teamwork with unknown partners.
- Architecture: 30 agents with their own inner rewards. Main algorithms: population-based RL.
- Strengths: varied partners made agents general. Limitations: about 450,000 games per agent.
- Runtime cost: too high. Integration: test policies with mixed partners. License: paper.
- Reusability: idea only. Relevance: low to medium.

**Policy diversity methods** [S10]
- Authors: Benjamin Eysenbach and others (DIAYN); Emily Halina, Matthew Guzdial (fighting games).
- Publication: ICLR 2019 (arXiv 1802.06070); preprint 2022 (arXiv 2211.02759).
- Research problem: many different skills or opponents.
- Architecture: networks rewarded for being recognisably different. Main algorithms: DIAYN; diversity-based RL.
- Strengths: the second paper aims at different opponents of similar difficulty, which is our wish.
- Limitations: network training; "different" may not mean anything to a player.
- Runtime cost: network inference. Integration: replace the learned measure with named features.
- License: papers. Reusability: idea only. Relevance: medium.

**Quality-diversity self-play with language models** [S11]
- Authors: Aaron Dharna, Cong Lu, Jeff Clune. Publication: Reinforcement Learning Journal 2025 (arXiv 2507.06466).
- Research problem: self-play settles on one strategy.
- Architecture: a language model writes policies as code; an archive keeps varied ones per side.
- Main algorithms: QDSP. Strengths: results are readable code.
- Limitations: tested on a chase game and a text puzzle; needs a paid model; code quality varies.
- Runtime cost: none. Integration: possible later for drafting new behaviours for human review.
- License: paper. Reusability: idea only. Relevance: low now.

**Deep RL that matters** [S12]
- Authors: Peter Henderson and others. Publication: AAAI 2018 (arXiv 1709.06560), peer-reviewed.
- Research problem: are RL results repeatable?
- Architecture and algorithms: comparison study of TRPO, PPO, DDPG and ACKTR.
- Strengths: shows that changing only the random seed can give clearly different result groups.
- Limitations: older methods. Runtime cost: none. Integration: always use several training seeds.
- License: paper. Reusability: idea only. Relevance: medium.

**Catastrophic forgetting (EWC)** [S13]
- Authors: James Kirkpatrick and others. Publication: PNAS 2017 (arXiv 1612.00796), peer-reviewed.
- Research problem: networks lose old skills when learning new ones.
- Architecture: a pull towards old weights, stronger for important ones. Main algorithms: elastic weight consolidation.
- Strengths: supports the idea of pulling towards a baseline. Limitations: made for large networks.
- Runtime cost: small. Integration: our shrinkage rule is a much simpler relative.
- License: paper. Reusability: idea only. Relevance: medium.

### 2D. Online adaptation with few samples

**Dynamic scripting** [S30]
- Authors: Pieter Spronck, Marc Ponsen, Ida Sprinkhuizen-Kuyper, Eric Postma.
- Publication: Machine Learning 63 (2006), peer-reviewed; Spronck's PhD thesis (2005) read in full detail for chapter 5.
- Research problem: game AI that adapts during play and stays sensible.
- Architecture: a rulebase per class; a script is drawn from it by weight; weights change after a fight.
- Main algorithms: reward and penalty around a break-even value, sum of weights kept constant. Difficulty scaling by weight clipping or top culling.
- Strengths: all behaviour comes from hand-written rules, so it is never absurd. Numbers can be read. Top culling gave an even game against all eight test tactics (45 to 52.2 wins in 100).
- Limitations: slow outliers; the thesis says it can forget a good tactic after finding it; tactics were tested against fixed opponents.
- Runtime cost: almost none. Integration: apply it to stances and priorities, not to full scripts.
- License: thesis and paper. Reusability: adapt. Relevance: very high.

**AKADS: evolution feeds dynamic scripting** [S32]
- Authors: Marc Ponsen, Héctor Muñoz-Avila, Pieter Spronck, David Aha. Publication: IAAI 2005, peer-reviewed.
- Research problem: good starting tactics without hand work.
- Architecture: offline evolution finds strong scripts; tactics are cut out; dynamic scripting uses them online.
- Main algorithms: genetic algorithm with population 50; dynamic scripting with minimum weight 25 and maximum 4,000.
- Strengths: supports our two-stage plan in a strategy game. Against one rush that could not be beaten before, learning now succeeded after 51 games on average.
- Limitations: fixed opponents, long games. Runtime cost: small.
- Integration: same plan with weights instead of build orders. License: paper.
- Reusability: adapt. Relevance: very high.

**rtNEAT and NERO** [S33]
- Authors: Kenneth Stanley, Bobby Bryant, Risto Miikkulainen. Publication: IEEE Transactions on Evolutionary Computation 2005, peer-reviewed.
- Research problem: evolve networks while the player watches.
- Architecture: replace one weak agent every n ticks, after a minimum age.
- Main algorithms: real-time NEAT; the share of agents too young to judge is I = m / (P · n).
- Strengths: 50 agents learned to seek the enemy in 99.7 seconds on average.
- Limitations: works because 50 agents live and are replaced all the time. We have 5 heroes with permadeath. The player trains the agents on purpose, so odd behaviour is part of the fun there.
- Runtime cost: networks for each agent. Integration: only the minimum-age rule.
- License: paper; NERO code not checked. Reusability: idea only. Relevance: medium.

**UCB1 and discounted UCB** [S14]
- Authors: Peter Auer, Nicolò Cesa-Bianchi, Paul Fischer (2002); Aurélien Garivier, Eric Moulines (2008).
- Publication: Machine Learning 47, peer-reviewed; preprint arXiv 0805.3415.
- Research problem: explore or exploit; the second one also when the best option changes.
- Architecture: one count and one mean per option. Main algorithms: UCB1, discounted UCB, sliding-window UCB.
- Strengths: no random draws, so replay is simple. Limitations: tries every option first, which wastes a hero's few fights and looks foolish.
- Runtime cost: almost none. Integration: useful offline to share out tests; at runtime use it without the bonus.
- License: papers. Reusability: adapt. Relevance: medium-high.

**Thompson sampling and discounted Thompson sampling** [S15]
- Authors: Daniel Russo and others (tutorial, 2018); Vishnu Raj, Sheetal Kalyani (2017); Han Qi and others (2023).
- Publication: Foundations and Trends in Machine Learning; preprints arXiv 1707.09727 and 2305.10718.
- Research problem: the same trade-off, with explicit uncertainty.
- Architecture: a win and loss count per option with a prior. Main algorithms: draw from each Beta distribution and take the best.
- Strengths: the prior is exactly where our offline knowledge goes. Fading widens the uncertainty but keeps the mean of unused options.
- Limitations: random draws add noise and need their own stream. The 2023 paper notes that the 2017 theory covers only a simple case.
- Runtime cost: almost none. Integration: use the counts and prior, skip the random draw.
- License: papers. Reusability: adapt. Relevance: high.

**Case-based adaptive AI and opponent modelling** [S49]
- Authors: Sander Bakkes, Pieter Spronck, Jaap van den Herik. Publication: Entertainment Computing 2009 and related papers, peer-reviewed.
- Research problem: adapt at once from stored games instead of many trials.
- Architecture: a case base of earlier games; find a similar one and use its best plan.
- Main algorithms: case retrieval, opponent classes. Strengths: moves the learning cost offline.
- Limitations: we could read only abstracts and search summaries. Needs a good similarity measure.
- Runtime cost: a lookup. Integration: the exported table can hold "against this kind of enemy, use this row".
- License: papers. Reusability: idea only. Relevance: high as an idea, evidence only partly read.

**Neural networks in Supreme Commander 2** [S50]
- Authors: Michael Robbins, Gas Powered Games. Publication: Game AI Pro (2013), chapter 30, secondary to peer review but written by the developer.
- Research problem: fight or flee choices for groups.
- Architecture: four networks with 34 inputs, 98 hidden and 15 output nodes. Main algorithms: online training against itself with random actions.
- Strengths: shipped; about one hour of training each; never more than 0.03 ms per use. This is the strongest case for small networks.
- Limitations: a reward mistake made armies run from the enemy commander, and it could not be found with a breakpoint. The author names the black box as the main drawback. Any change means training again.
- Runtime cost: small. Integration: possible later for one narrow choice, such as press or withdraw.
- License: book chapter. Reusability: idea only. Relevance: high as the counter-argument.

### 2E. Squad combat in shipped games

**Killzone** [S40]
- Authors: Remco Straatman, Arjen Beij, William van der Sterren. Publication: talk, GDC Europe 2005.
- Research problem: tactics that work anywhere without hand-placed hints.
- Architecture: candidate points, weighted sum, best point wins. Main algorithms: position evaluation; path cost raised under fire; suppression by scoring the enemy's own best positions.
- Strengths: up to 14 fighters on a PlayStation 2. A 64 KB table held cover data for 4,000 points.
- Limitations: the authors list "harder to control in detail" and "harder to test".
- Runtime cost: low with precomputed cover. Integration: direct match with our utility score.
- License: talk. Reusability: adapt. Relevance: very high.

**The Last of Us, enemies and companion** [S41]
- Authors: Travis McIntosh; Max Dyckhoff (Naughty Dog). Publication: Game AI Pro 2 (2015), chapters 34 and 35.
- Research problem: believable human enemies and a likeable partner.
- Architecture: prioritised skills, post selectors, exposure map, combat coordinator.
- Main algorithms: multiply criteria from 0 to 1; ask the coordinator for a role; flank by a cost shape around the combat direction.
- Strengths: 20 nearest cover points per fighter were enough. Path data was refreshed about every half second.
- Limitations: their first flanking method, based on the exposure map, changed its mind from frame to frame. Also, because criteria are multiplied, a single zero rejects a post.
- Runtime cost: moderate; spread over frames. Integration: roles fit our squad planner.
- License: book chapters. Reusability: adapt. Relevance: very high.
- Rescue: the companion can free the player from a grab. The authors kept this rare, because frequent help loses its meaning.

**Attack slots: Kingdoms of Amalur** [S42]
- Authors: Michael Dawe. Publication: Game AI Pro (2013), chapter 28.
- Research problem: many attackers without unfair crowding.
- Architecture: a central stage manager with eight slots around the target.
- Main algorithms: grid capacity limits who may approach; attack capacity limits which attacks run together. Example: soldier 4, troll 8, capacity 12.
- Strengths: clear to the player; difficulty changes with two numbers; slots are returned after an attack.
- Limitations: made for one player character. With five heroes each needs a grid. Visible waiting can look unnatural in a deadly simulation.
- Runtime cost: very low. Integration: easy, and deterministic if ties break by unit id.
- License: book chapter. Reusability: adapt. Relevance: high.

**Halo 3 objectives** [S43]
- Authors: Damian Isla, Bungie. Publication: talk, GDC 2008.
- Research problem: spread many squads over many tasks.
- Architecture: a tree of tasks with priority, condition and capacity. Main algorithms: squads flow down to the most important open task.
- Strengths: designers describe what needs doing, and the system decides who does it.
- Limitations: built for authored encounters. Runtime cost: very low.
- Integration: for press, close, cover and finish as tasks with capacities. License: talk.
- Reusability: adapt. Relevance: high.

**XCOM: Enemy Unknown** [S44]
- Authors: Alex Cheng, Firaxis. Publication: talk, GDC 2013; read through a press report (secondary).
- Research problem: aliens with character under simple rules.
- Architecture: score all tiles, then all abilities. Main algorithms: utility score with a weighted random choice.
- Strengths: closest genre match. Limitations: turn-based; we did not see the talk itself.
- Runtime cost: low. Integration: matches ours. License: talk.
- Reusability: adapt. Relevance: high.

**Left 4 Dead director** [S51]
- Authors: Michael Booth, Valve. Publication: talk, 2009.
- Research problem: exciting pace in repeated play.
- Architecture: one intensity value per player and four phases. Main algorithms: build up, hold the peak 3 to 5 seconds, fade, relax 30 to 45 seconds.
- Strengths: changes the number and timing of enemies, not their skill. Limitations: bosses are left out on purpose.
- Runtime cost: very low. Integration: only for pacing between fights, if wanted.
- License: talk. Reusability: idea only. Relevance: medium.

**Modular tactical influence maps** [S52]
- Authors: Dave Mark. Publication: Game AI Pro 2 (2015), chapter 30.
- Research problem: where is it safe, dangerous or crowded?
- Architecture: one location map and one threat map per side, plus small working maps.
- Main algorithms: stamp a ready-made shape per unit, then add, multiply and read the best cell. Ranged units get a ring shape.
- Strengths: cheap; updated once per second in the author's games.
- Limitations: ignores walls unless extra work is done. Runtime cost: low.
- Integration: a grid of integers fits our 20 Hz step; update a part each tick.
- License: book chapter. Reusability: adapt. Relevance: high.

**Tactical position selection (CryEngine)** [S53]
- Authors: Matthew Jack. Publication: Game AI Pro (2013), chapter 26.
- Research problem: position choice as a reusable tool.
- Architecture: generate points, filter them, then weigh them; a small query language.
- Main algorithms: cheap tests first; fallback options if no point passes; work spread over frames.
- Strengths: good engineering rules. Limitations: spreading by time budget would break exact replay; we must spread by fixed counts.
- Runtime cost: controlled. Integration: typed query objects in GDScript.
- License: book chapter. Reusability: adapt. Relevance: high.

**Open Godot code for squad tactics** [S54]
- Authors: several. Publication: code and asset pages, found by search.
- Research problem: ready-made position or squad AI for Godot.
- Architecture, algorithms: we found grid movement kits, one forum snippet for "nearest cover", and general node libraries.
- Strengths: small examples. Limitations: we found no maintained Godot 4 library with scored positions, influence maps and squad roles together.
- Runtime cost: unknown. Integration: write our own from S40 to S43 and S52.
- License: varies; not checked one by one. Reusability: idea only. Relevance: low.
- What we searched is listed in section 5.

### 2F. Players and method

**Hidden challenge adjustment** [S38]
- Authors: Alena Denisova, Paul Cairns. Publication: CHI PLAY 2015, peer-reviewed.
- Research problem: does secret adjustment harm the experience?
- Architecture: a short score-chasing action game whose timer ran faster or slower. Algorithms: a simple rule based on pilot players' scores.
- Strengths: controlled test with 42 people; the adjusted group was more immersed (p = 0.010).
- Limitations: one short game; the authors say it is unclear what happens when players know.
- Runtime cost: none. Integration: design guidance. License: paper.
- Reusability: idea only. Relevance: medium.

**How to present difficulty choices** [S39]
- Authors: Jan Smeddinck and others. Publication: CHI 2016, peer-reviewed; read as abstract and search summary only.
- Research problem: automatic or chosen difficulty.
- Architecture and algorithms: comparison of menu, in-game and automatic choice.
- Strengths: two studies. Limitations: other measures did not change as expected.
- Runtime cost: none. Integration: let the player choose how much enemies adapt.
- License: paper. Reusability: idea only. Relevance: medium.

**Common random numbers** [S37]
- Authors: Paul Glasserman, David Yao (1992); Michael Pearce, Matthias Poloczek, Juergen Branke (2019).
- Publication: Management Science 38(6), peer-reviewed; preprint arXiv 1910.09259.
- Research problem: compare simulated systems with fewer runs.
- Architecture: same random inputs for each system. Main algorithms: paired differences.
- Strengths: exact variance formula. Limitations: helps only if results move together; proofs cover special systems.
- Runtime cost: none. Integration: natural for a seeded simulation.
- License: papers. Reusability: direct. Relevance: very high.

---

## 3. Algorithms worth adapting

Constants marked **(source)** come from the cited source. Constants marked **(ours)** are starting values to test.

### 3.1 Small weight updates with shrinkage, for heroes, squads and enemy groups

Built from the Beta prior of Thompson sampling [S15], the discount of D-UCB [S14] and the break-even idea of dynamic scripting [S30]. The combination is ours.

**Step 1. Turn an event into evidence between 0 and 1.** Do not use the raw win. Compare with what was expected:

```
e = clamp(0.5 + 0.5 * (actual - expected), 0, 1)
```

`actual` and `expected` are both between 0 and 1. `expected` comes from offline simulation of similar fights. An easy win then teaches almost nothing, and a brave stand in a lost fight can still count as good.

**Step 2. Keep two fading sums for each option and context:**

```
S = gamma * S + q * e
N = gamma * N + q
```

- `q` is how much the event says about this choice, from 0 to 1.
- `gamma` = 0.95 per relevant event **(ours)**. Half of the memory fades after 13.5 events. The effective sample size can never pass 20.
- Fade per event, never per second or per frame. Then replay does not depend on time.
- The published tests of discounted Thompson sampling used 0.4 to 0.8 [S15]. Those tests had long runs and strong changes. With 5 to 40 events such values would forget nearly everything.

**Step 3. Shrink towards neutral:**

```
m = (k0 * 0.5 + S) / (k0 + N)          k0 = 12   (ours)
```

| Relevant events, no fading | 1 | 3 | 5 | 10 | 20 | 40 |
|---|---|---|---|---|---|---|
| Share of own experience, k0 = 8 | 11% | 27% | 38% | 56% | 71% | 83% |
| Share of own experience, k0 = 12 | 8% | 20% | 29% | 45% | 62% | 77% |
| Share of own experience, k0 = 20 | 5% | 13% | 20% | 33% | 50% | 67% |

**Step 4. Turn it into a bounded offset on the weight from the exported table:**

```
offset = clamp(2 * B * (2 * m - 1), -B, +B)     B = 0.25   (ours)
weight = table_weight * (1 + offset)
```

Worked example without fading: five events with mean evidence 0.7 give m = 9.5 / 17 = 0.559 and an offset of about +5.9%. Twenty such events give m = 0.625 and +12.5%. The change is slow, visible and capped.

**Rules that make it safe:**

- Store the list of events (kind, context, e, q, expedition number). The offset is always recomputed from the list. That gives reversal and a plain explanation: "keeps more distance, because of three fights against archers".
- Use integers. For example, count in 1/1024 units, with gamma = 973/1024. Godot's documentation says the random algorithm is an implementation detail that code should not depend on [S55]; the same care applies to decimal arithmetic on different processors. A small integer random generator of our own would remove the first risk.
- Do not draw random numbers for learning. If variety is needed, use a separate stream that belongs to the character.
- Save a version number with the table. An old save must keep its old table row or be migrated by a fixed rule.
- No exploration at runtime. A hero should not try a bad idea to gain information, because death is permanent. Exploration belongs offline.

### 3.2 Context buckets without starving them

Few samples and many contexts do not go together. Use at most 4 to 6 buckets **(ours)**, for example: ranged enemies, melee swarm, single large enemy, outnumbered.

Let each bucket lean on the hero's overall value, which leans on neutral:

```
m_all = (k0 * 0.5   + S_all) / (k0 + N_all)     k0 = 12
m_ctx = (k1 * m_all + S_ctx) / (k1 + N_ctx)     k1 = 8    (ours)
```

A new bucket starts from the hero's general habit, not from zero. The same rule can go one level higher: hero, then squad, then world baseline.

### 3.3 Dynamic scripting: weight change and redistribution

From the thesis, equation 5.6, and the 2004 paper, equation 1 [S30]. F is fitness from 0 to 1, b is break-even:

```
if F <  b:  change = -floor(P_max * (b - F) / b)
if F >= b:  change = +floor(R_max * (F - b) / (1 - b))
new weight  = clamp(old + change, W_min, W_max)
```

Only rules that were really used in the fight change directly. Then all weights are shifted so that the total stays constant.

| Constant | First version (source) | Improved version (source) | Strategy game (source) [S32] |
|---|---|---|---|
| Start weight | 100 | 100 | not read |
| b | 0.3 | 0.3 | 0.5 |
| R_max | 100 | 100 | 400 |
| P_max | 30 | 70 | 400 |
| W_min | 0 | 0 | 25 |
| W_max | 2,000 | 2,000 | 4,000 |

- Raising P_max from 30 to 70, plus falling back to older good weights, cut the average against the hardest tactic from 72 to 52 fights and the worst run from 716 to 393 [S30, Table 5.2].
- For our use **(ours)**: start 100, W_min 40, W_max 200, R_max = P_max = 12, b = expected result. The limits stop a priority from vanishing or taking over.
- Integer redistribution **(ours)**: let D be the total added. Take D from the unused rules in fixed id order, one point at a time, skipping rules at their limit, until the total is right again. The fixed order keeps replay exact.
- Drawing a script at random by weight is right for enemies between fights. For heroes, use the weights as multipliers in the utility score.

**Fair difficulty.** Weight clipping changes W_max by 10% after each win or loss. Top culling leaves weights alone but forbids rules above W_max. Top culling reached an even result against all eight test tactics [S30, Table 5.4]. If we ever scale difficulty, it is the easier one to explain: "they do not use their best trick yet".

### 3.4 Enemies that learn only from survivors

We found no source with this exact rule (searches in section 5). The proposal is ours:

1. During a fight, log events with the ids of enemies that could see them. Use the same vision test the simulation already has.
2. After the fight, keep an event only if at least one witness escaped alive.
3. Add it to the group's evidence with q = 1.0 for the witness's own group and q = 0.5 for a group it reports to.
4. Several witnesses of one event count once. Otherwise a large band learns too fast.
5. Apply section 3.1 with B = 0.20 and k0 = 12, per enemy group and per observed hero habit ("opens with archers", "retreats early").
6. Counter only what was seen. If nobody survived, nothing changes.

This also gives the player a clear lever: let nobody escape. Read the patent warning in finding 14 first.

### 3.5 MAP-Elites with noisy fights

**Genome.** 10 to 25 named weights, each with 5 to 9 allowed steps. Tribes used 11 weights with 5 steps [S22]. Steps make the table compact, let NTBEA work [S34] and avoid false precision.

**Features.** Two, easy to explain, such as average fighting distance and share of time spent protecting others. A 6 by 6 grid gives 36 cells **(ours)**. Features must not depend on winning: in Tribes the "winning turn" feature was noisy because it existed only for won games [S22, section V].

**Score (ours).** Win rate alone is a poor signal. Use a mix that is fixed in advance:

```
score = 0.6 * win + 0.25 * share_of_own_side_alive + 0.15 * enemy_health_removed
```

Beware of reward mistakes. In Supreme Commander 2 the score punished losses near the enemy commander, so armies ran from the unit they had to kill [S50].

**Loop**, following Extract-ME [S20] with the numbers scaled down for 8 cores:

```
fill the archive with the hand-written policy, single-weight extremes and random vectors
repeat:
    75% of tests: pick a cell, mutate 1 to 3 weights of its top elite, test the child on n seeds
    25% of tests: re-test elites, more often those near the top of a cell          (source)
    every result goes into that candidate's buffer; score and features are averages of the buffer
    if the average features now belong to another cell, move the candidate
    each cell keeps up to d candidates, ordered by a careful estimate
return the top candidate of each cell, then validate on new seeds
```

- Careful estimate **(ours)**: `mean - 1.0 * standard_error`. A lucky newcomer with few fights then ranks below a proven elite.
- Children: n = 20 seeds. Tribes used 20 [S22]. Depth d = 4 **(ours)**; Extract-ME used 8 **(source)**.
- Elites collect results from fresh seed blocks, up to about 200 fights.
- Final validation: at least 400 new seeds per exported row, including maps and enemy bands never used before. The seeds must be kept apart from the start.

**Random streams.** Give each purpose its own seed, derived by hashing `(master seed, block, purpose, unit id)`. Purposes are at least: map, spawn, hit rolls, and policy choices. When candidate A fires once more than candidate B, only that unit's stream moves. The trap described in `es_trainer.gd` [S4] applies too: finish all events of the old fight before seeding the next one.

**Do not evolve on one seed set.** GAME used one seed for all battles [S21]. That makes comparison fair but rewards tricks that fit that seed. Change the block of seeds each generation. All candidates in one generation share it.

### 3.6 How many fights are needed?

**Independent fights.** Two-sided test at 5%, around a 50% win rate:

```
n per policy = ( z_a * sqrt(2 * p * (1 - p)) + z_b * sqrt(p1*(1 - p1) + p2*(1 - p2)) )^2 / (p1 - p2)^2
z_a = 1.96     z_b = 0.84 for 80% power, 1.28 for 90% power     p = (p1 + p2) / 2
```

| True difference | Fights per policy, 80% power | Fights per policy, 90% power |
|---|---|---|
| 5 points (50 vs 55) | 1,565 | 2,095 |
| 10 points (50 vs 60) | 388 | 519 |
| 20 points (50 vs 70) | 93 | 124 |

**Same seeds for both policies.** The number of seeds needed at 80% power depends on how strongly the two results move together. Each seed costs two fights.

| True difference | Correlation 0 | 0.3 | 0.5 | 0.7 |
|---|---|---|---|---|
| 5 points | 1,568 | 1,099 | 787 | 475 |
| 10 points | 391 | 275 | 198 | 121 |
| 20 points | 96 | 69 | 51 | 33 |

We must measure our correlation. Run two similar policies on 200 shared seeds and compute it. It will be lower for very different policies.

**Precision of one win rate** (half width of the 95% interval near 50%): 20 fights ±22 points; 100 fights ±10; 400 fights ±5; 1,600 fights ±2.5.

**Search needs less than proof.** Simply picking the policy with the better score is right this often (independent fights, normal approximation):

| Fights per policy | Gap 5 points | Gap 10 points | Gap 20 points |
|---|---|---|---|
| 20 | 62% | 74% | 91% |
| 50 | 69% | 84% | 98% |
| 100 | 76% | 92% | about 100% |
| 200 | 84% | 98% | about 100% |

So 20 to 50 fights per child are fine for searching, and hundreds are needed for the final claim.

**Quick check for paired seeds.** Count only seeds where exactly one policy won (sign test, two-sided 5%). Of 10 such seeds, one policy must win at least 9; of 20, at least 15; of 40, at least 27.

**Many comparisons.** With 36 cells tested at 5%, about two false alarms are expected. Report intervals and confirm on new seeds.

**A graded score helps.** Damage margin or survivors carry more information per fight than win or loss. Use them for searching, and the win rate for the final claim.

### 3.7 Choosing finalists with successive halving

Method from [S35]; the numbers are an example of ours. Start with 64 candidates on 16 shared seeds. Drop the worse half and double the seeds each round.

| Round | Candidates | Seeds each | Fights |
|---|---|---|---|
| 1 | 64 | 16 | 1,024 |
| 2 | 32 | 32 | 1,024 |
| 3 | 16 | 64 | 1,024 |
| 4 | 8 | 128 | 1,024 |
| 5 | 4 | 256 | 1,024 |
| 6 | 2 | 512 | 1,024 |

Total 6,144 fights, against 32,768 if all 64 got 512 each. Halve within each cell or style group, not over all cells, or diversity dies.

**Racing** is a relative: stop testing a candidate as soon as a paired test says it is worse. Repeated checking raises false drops, so use a strict limit such as 1%. We could not open the irace report, so this point is general statistics and not taken from it.

### 3.8 Coevolution with a hall of fame

1. Freeze the enemy side. Evolve hero policies for G generations. Then swap. Alternating follows GAME [S21].
2. After each phase, add the validated best of each cell to the hall of fame. Never delete the hand-written baseline.
3. Opponents for each block of 20 seeds **(ours)**: 8 from the current other side, 8 from the hall of fame, 4 from fixed hand-written bands.
4. Pick hall-of-fame opponents with AlphaStar's rule [S24, Methods]:

```
P(opponent B) = f(x_B) / sum over all C of f(x_C)       x_B = our win rate against B
f_hard(x) = (1 - x)^p     focus on those that beat us    p = 2   (ours)
f_even(x) = x * (1 - x)   focus on equal opponents
```

5. Keep a minimum of 5% for every opponent **(ours)**. Then a forgotten one is still tested sometimes.
6. Fitness sharing [S26]: beating an opponent that few others beat is worth more. For each opponent, share one point among all candidates that beat it.
7. Watch the worst case, not only the mean. AlphaStar used the lowest win rate against past versions as its sign of forgetting [S24].
8. One exploiter run at the end: evolve enemies whose only goal is to beat the final hero table. If they win easily, there is a hole.

**Replicator dynamics** as a health check [S2, `egt/dynamics.py`]:

```
change of x_i = x_i * (fitness_i - average fitness)
```

Take the payoff table between styles. Start with equal shares and let them grow by this rule. If one style takes everything, balance is bad. If shares circle, the styles counter each other, which is good for variety. This is for analysis, not for the running game.

### 3.9 Compute budget

```
fights per hour = workers * speed_up * 3600 / fight_seconds
```

Example only, **not measured**: 7 workers, 50 times real speed, 60-second fights give 21,000 fights per hour. A run like Tribes (10,800 games) would take about half an hour. Forty exported rows with 400 validation fights would take under one hour. At 5 times real speed, everything takes ten times longer. **Measure the headless speed before choosing any of the numbers above.**

Run one process per worker. Compare the final hash of the same fight in two processes, as PettingZoo's seed test does [S1]. Also compare one fight on the PC and on the tablet.

### 3.10 The exported table

- One row per elite: id, version, side, role or enemy kind, grid cell, integer weights, validated win rate with interval, number of fights, hash of the simulation rules.
- 40 rows of 25 weights at 2 bytes are 2,000 bytes plus labels.
- When combat rules change, old rows must be validated again. The hash shows which ones.
- A readable sentence per row, written by a person after watching replays.

### 3.11 Attack slots and roles

From [S41, S42], adapted:

```
may_approach(e, target) = used_grid(target)   + grid_cost(e)   <= grid_capacity(target)
may_attack(a, target)   = used_attack(target) + attack_cost(a) <= attack_capacity(target)
```

- Example costs in the source: soldier 4, troll 8, target capacity 12; attack costs 3 to 6, attack capacity 10 **(source)**.
- Requests are handled in a fixed order: priority, then waiting time in ticks, then unit id.
- A role is held for a minimum time, for example 20 ticks **(ours)**. This stops the flank flicker reported for The Last of Us.
- Rescue is one more role with capacity 1 per fallen friend. Score it with the threat at the place and the time to get there, so two heroes do not both run into fire.
- Whether enemies hold back at all is a design choice. In a deadly simulation it may feel false. Let the capacity differ by enemy kind: a mindless swarm has none, trained soldiers do.

---

## 4. Prototype versus production

| Claim | Where it was shown | Status |
|---|---|---|
| Weighted position scoring works in real time | Killzone, shipped [S40] | Production |
| Post selectors and a role coordinator | The Last of Us, shipped [S41] | Production |
| Attack budgets | Kingdoms of Amalur, shipped [S42] | Production |
| Task tree with capacities | Halo 3, shipped [S43] | Production |
| Different alien characters from different weights | XCOM: Enemy Unknown, shipped [S44] | Production, read through the press |
| Pace control by intensity | Left 4 Dead, shipped [S51] | Production |
| Small networks for fight or flee, trained before release | Supreme Commander 2, shipped [S50] | Production, one game |
| Dynamic scripting | Simulation, a *Neverwinter Nights* module, a strategy game engine [S30, S32] | Research; we found no proof of use in a sold game |
| Evolving networks while playing | NERO [S33] | Research game |
| MAP-Elites for play styles | Tribes, Splendor, Parabellum [S21, S22, S23] | Research |
| MAP-Elites under noise | Robot simulations and test functions [S19, S20] | Laboratory |
| Discounted bandits | Theory and made-up reward series [S14, S15] | Laboratory |
| League training | StarCraft II against human players [S24] | Large research project, not a game feature |
| QMIX and MAPPO | StarCraft II micromanagement tests [S8] | Benchmark |
| Hidden adjustment improves immersion | 42 people, one small game [S38] | Laboratory |
| ES and CMA-ES training in GDScript | Example scenes of one young project [S4] | Prototype |
| ONNX inference in Godot | Example projects [S3] | Marked experimental by its authors |

---

## 5. Gaps

These points are not solved by anything we read:

1. **Permadeath with 5 to 40 samples per character.** Dynamic scripting needs dozens of fights. rtNEAT needs a steady flow of short lives. Bandit papers test much longer runs. The shrinkage design in 3.1 is our own mix and has not been tested.
2. **Credit inside a squad.** QMIX and similar methods share out credit with networks and millions of steps. We found no light, readable rule for five fighters and a few fights. Practical answer: score local events (a friend saved, damage taken in the open) and use `q` for the share of responsibility.
3. **Learning limited to what survivors saw.** We searched for the patent, for opponent modelling in games and for adaptive game AI. We found memory of single enemies in the Nemesis patent, but no paper on group learning limited by witnesses. That is not proof that none exists.
4. **Keeping heroes different while they learn from the same world.** Quality diversity gives different starts. We did not find a study on how long the differences last once online updates begin. We need a test: simulate 100 lives and measure the spread of offsets.
5. **Player understanding.** We found nothing on whether players notice or like a hero whose tactical weights shift by 10%. The change may be invisible. It may need words, icons or camp talk to be felt.
6. **Exact replay across processors.** Godot's documentation did not give us a promise that decimal results match between a PC and a tablet. This decides whether a policy validated on the PC behaves the same on Android.
7. **A comparison on our kind of game.** One targeted search found no 2024 to 2026 paper that compares evolved utility weights with deep RL in small squad fights. Closest: evolved behaviour trees for combat simulation (Annals of Operations Research [S56], seen only as a search summary).
8. **A ready Godot 4 library.** We ran one search for cover systems, influence maps, squad AI and environment queries, plus one for ONNX on Android. We did not go through the whole asset store.

Not covered in depth: racing (irace), credit assignment beyond QMIX, F.E.A.R., and formal threat assessment models. Threat is covered only through influence maps, exposure maps and the Supreme Commander 2 inputs.

---

## 6. Where sources disagree

- **Weights or networks?** Supreme Commander 2's developer says networks saved work and would use them again [S50]. The same text calls them black boxes that designers cannot adjust. Killzone, XCOM and The Last of Us chose readable scores. *Our reading:* explainability is a hard requirement here, so weights win.
- **Strong or weak punishment?** Dynamic scripting first used a small penalty (30 against 100) to protect good results. Later tests by the same author found that 70 gave fewer extreme runs [S30]. *Our reading:* use equal size, plus shrinkage.
- **Add or multiply?** Killzone adds weighted factors [S40]. The Last of Us multiplies criteria [S41]. Adding lets one strong factor hide a deadly one. Multiplying lets one zero reject everything. *Our reading:* use hard filters for musts, then add.
- **One seed or many?** GAME uses one seed so that battles are comparable [S21]. SMACv2 shows that too little variety lets blind policies win [S8]. *Our reading:* share seeds within a generation and change them between generations.
- **How to treat noise in an archive?** Deep-Grid avoids repeated tests; the later study by the same group finds it best for simple noise and prefers re-testing for complex tasks [S19]. Extract-ME takes a middle way [S20]. *Our reading:* fights are complex noise, so re-test.
- **Is a hall of fame enough?** The 2001 study gained speed from it, but fitness sharing mattered more [S26]. AlphaStar needed exploiters as well [S24]. *Our reading:* use hall of fame first, and one exploiter run as a check.
- **Fast or slow forgetting?** Tests of discounted Thompson sampling used 0.4 to 0.8 [S15]. The D-UCB theory picks values that move towards 1 when changes are rare [S14]. *Our reading:* with few events, stay near 0.95.
- **Is hidden adaptation good?** One study found more immersion [S38]. Another found an effect on the feeling of control [S39]. The Last of Us team avoided cheating by the companion even when the player might not notice [S41, chapter 35]. *Our reading:* show it.
- **Does shared memory across enemies need a licence?** Commentators differ on how far the Nemesis patent reaches [S45]. *Our reading:* ask a lawyer.

---

## 7. Source register

Access words: **full** = we had the full text and read the parts we cite. **Part** = only some of it. **Summary** = abstract, search summary or press report only. **Code** = source files read in a shallow clone.

| No. | Source | Kind | Access |
|---|---|---|---|
| S1 | PettingZoo: [paper](https://arxiv.org/abs/2009.14471), [docs](https://pettingzoo.farama.org/), [code](https://github.com/Farama-Foundation/PettingZoo), [seed test](https://github.com/Farama-Foundation/PettingZoo/blob/main/pettingzoo/test/seed_test.py), [env.py](https://github.com/Farama-Foundation/PettingZoo/blob/main/pettingzoo/utils/env.py) | preprint, documentation, code | paper full; docs read from the repository; code |
| S2 | OpenSpiel: [paper](https://arxiv.org/abs/1908.09453), [code](https://github.com/google-deepmind/open_spiel), [dynamics.py](https://github.com/google-deepmind/open_spiel/blob/master/open_spiel/python/egt/dynamics.py), [psro_v2.py](https://github.com/google-deepmind/open_spiel/blob/master/open_spiel/python/algorithms/psro_v2/psro_v2.py) | preprint, documentation, code | paper full; code |
| S3 | Godot RL Agents: [paper](https://arxiv.org/abs/2112.03636), [Python code](https://github.com/edbeeching/godot_rl_agents), [plugin](https://github.com/edbeeching/godot_rl_agents_plugin), [ONNXInference.cs](https://github.com/edbeeching/godot_rl_agents_plugin/blob/main/addons/godot_rl_agents/onnx/csharp/ONNXInference.cs), [sync.gd](https://github.com/edbeeching/godot_rl_agents_plugin/blob/main/addons/godot_rl_agents/sync.gd), [issue 234](https://github.com/edbeeching/godot_rl_agents/issues/234) | workshop paper, code | paper full; code; issue title only |
| S4 | [godot-native-rl](https://github.com/minigraphx/godot-native-rl), [asset page](https://www.godotengine.org/asset-library/asset/5358), [es_trainer.gd](https://github.com/minigraphx/godot-native-rl/blob/main/addons/godot_native_rl/training/es_trainer.gd) | code | code; its benchmark numbers are the author's own |
| S5 | EvoTorch: [paper](https://arxiv.org/abs/2302.12600), [docs](https://docs.evotorch.ai/), [code](https://github.com/nnaisense/evotorch), [mapelites.py](https://github.com/nnaisense/evotorch/blob/master/src/evotorch/algorithms/mapelites.py) | preprint, documentation, code | paper full; code and its built-in docs; docs website not opened |
| S6 | NEAT-Python: [code](https://github.com/CodeReclaimers/neat-python), [docs](https://neat-python.readthedocs.io/) | code, documentation | code; docs read from the repository |
| S7 | Ray RLlib: [docs](https://docs.ray.io/en/latest/rllib/index.html), [multi-agent page](https://docs.ray.io/en/latest/rllib/multi-agent-envs.html), [code](https://github.com/ray-project/ray) | documentation | both pages read through a page summariser; code not read |
| S8 | [QMIX](https://arxiv.org/abs/1803.11485), [MAPPO](https://arxiv.org/abs/2103.01955), [SMACv2](https://arxiv.org/abs/2212.07489), [SMACv2 code](https://github.com/oxwhirl/smacv2) | peer-reviewed, code | part of each paper; README |
| S9 | [Capture the Flag agents](https://arxiv.org/abs/1807.01281) | peer-reviewed, preprint read | part |
| S10 | [DIAYN](https://arxiv.org/abs/1802.06070), [diverse fighting-game agents](https://arxiv.org/abs/2211.02759) | peer-reviewed; preprint | abstracts and introductions |
| S11 | [Foundation Model Self-Play / QDSP](https://arxiv.org/abs/2507.06466) | peer-reviewed | part |
| S12 | [Deep RL that matters](https://arxiv.org/abs/1709.06560) | peer-reviewed | part |
| S13 | [Elastic weight consolidation](https://arxiv.org/abs/1612.00796) | peer-reviewed | abstract and introduction |
| S14 | [UCB1](https://homes.di.unimi.it/~cesabian/Pubblicazioni/ml-02.pdf), [discounted UCB](https://arxiv.org/abs/0805.3415) | peer-reviewed; preprint | part; formulas read in the text |
| S15 | [Thompson sampling tutorial](https://arxiv.org/abs/1707.02038), [discounted TS 2017](https://arxiv.org/abs/1707.09727), [discounted TS 2023](https://arxiv.org/abs/2305.10718) | peer-reviewed; preprints | part; Algorithm 1 of the 2017 paper read; 2023 paper as search summary |
| S16 | [MAP-Elites](https://arxiv.org/abs/1504.04909) | preprint | part |
| S17 | [pyribs code](https://github.com/icaros-usc/pyribs), [docs](https://docs.pyribs.org/) | code, documentation | code; docs website not opened |
| S18 | [CMA-ME](https://arxiv.org/abs/1912.02400) | peer-reviewed | header and general knowledge of the method; not studied in detail |
| S19 | [Uncertain Quality-Diversity](https://arxiv.org/abs/2302.00463), [Deep-Grid](https://arxiv.org/abs/2006.14253); adaptive sampling (Justesen, Risi, Mouret 2019) | preprints; companion paper | first one full for sections IV to X; adaptive sampling only as described there |
| S20 | [Extract-QD](https://arxiv.org/abs/2502.06585) | preprint | part, sections 3 and 4 |
| S21 | [GAME](https://arxiv.org/abs/2505.06617), [code](https://github.com/Timothee-ANNE/GAME) | preprint | part, sections III to VI; code not opened |
| S22 | [Play styles for Tribes](https://arxiv.org/abs/2104.08641) | peer-reviewed | full |
| S23 | [Rinascimento behaviour space](https://arxiv.org/abs/2106.08371) | preprint | abstract and introduction |
| S24 | AlphaStar: [author manuscript](https://storage.googleapis.com/deepmind-media/research/alphastar/AlphaStar_unformatted.pdf) | peer-reviewed | main text, Fig. 3 and league methods |
| S25 | [PSRO](https://arxiv.org/abs/1711.00832) | peer-reviewed | part |
| S26 | [Lubberts and Miikkulainen 2001](https://www.cs.utexas.edu/users/nn/downloads/papers/lubberts.coevolution-gecco01.pdf); Rosin and Belew 1997 ([summary](https://data.zhenzhi.com/details/1/877033365)) | workshop paper; peer-reviewed | first full; second summary only, the free copy did not load |
| S27 | [Novelty search](https://www.cs.swarthmore.edu/~meeden/cs81/f17/papers/lehman_ecj11.pdf), [ES with novelty](https://arxiv.org/abs/1712.06560) | peer-reviewed | part; second abstract only |
| S28 | [CMA-ES tutorial](https://arxiv.org/abs/1604.00772), [pycma](https://github.com/CMA-ES/pycma) | preprint, code | part; repository facts |
| S29 | [Evolution strategies](https://arxiv.org/abs/1703.03864) | preprint | part |
| S30 | Dynamic scripting: [Spronck's thesis](https://project.dke.maastrichtuniversity.nl/games/files/phd/Spronck_Thesis.pdf), [2004 paper on improvements](https://www.cp.eng.chula.ac.th/~vishnu/gameResearch/AI_August_2005/EnhancingThePerformanceOfDynamicScriptingInComputerGames.pdf), [2006 journal paper](https://link.springer.com/article/10.1007/s10994-006-6205-6) | thesis; peer-reviewed | chapter 5 read; 2004 paper part; the journal paper did not open, so the thesis was used |
| S31 | [Spinning tops](https://arxiv.org/abs/2004.09468) | peer-reviewed | abstract and introduction |
| S32 | [AKADS, IAAI 2005](https://cdn.aaai.org/AAAI/2005/IAAI05-012.pdf) | peer-reviewed | full |
| S33 | [rtNEAT and NERO](https://nn.cs.utexas.edu/downloads/papers/stanley.ieeetec05.pdf) | peer-reviewed | part, sections 4 and 5 |
| S34 | NTBEA: [2018](https://arxiv.org/abs/1802.05991), [2019](https://arxiv.org/abs/1901.00723), [2020](https://arxiv.org/abs/2003.12331) | peer-reviewed; preprints | first in part; others search summary |
| S35 | [Successive halving](https://arxiv.org/abs/1502.07943) | peer-reviewed | part |
| S36 | [Population-based training](https://arxiv.org/abs/1711.09846) | preprint | part |
| S37 | [Common random numbers, 1992](https://business.columbia.edu/sites/default/files-efs/pubfiles/4261/glasserman_yao_guidelines.pdf), [Bayesian optimisation with shared seeds](https://arxiv.org/abs/1910.09259) | peer-reviewed; preprint | first in part; second search summary |
| S38 | [Denisova and Cairns 2015](https://www-users.york.ac.uk/~pc530/pubs/Denisova_CHIPLAY15.pdf) | peer-reviewed | full |
| S39 | [Smeddinck and others 2016](https://research.tue.nl/en/publications/how-to-present-game-difficulty-choices-exploring-the-impact-on-pl/) | peer-reviewed | summary; the PDF did not load |
| S40 | [Killzone slides, GDC Europe 2005](https://www.guerrilla-games.com/media/News/Files/gdce05_killzone_ai.pdf) | talk | full |
| S41 | The Last of Us: [chapter 34](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter34_Human_Enemy_AI_in_The_Last_of_Us.pdf), [chapter 35](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter35_Ellie_Buddy_AI_in_The_Last_of_Us.pdf) | book chapters by the developers | 34 mostly read; 35 in part |
| S42 | [Beyond the Kung-Fu Circle](http://www.gameaipro.com/GameAIPro/GameAIPro_Chapter28_Beyond_the_Kung-Fu_Circle_A_Flexible_System_for_Managing_NPC_Attacks.pdf) | book chapter by the developer | mostly read |
| S43 | [Halo 3 objectives, GDC 2008](https://web.cs.wpi.edu/~rich/courses/imgd4000-d09/lectures/halo3.pdf) | talk | most slides |
| S44 | XCOM AI: [MCV report of the GDC 2013 talk](https://mcvuk.com/development-news/gdc-13-inside-x-coms-hidden-movement/) | secondary | page summary; the talk itself was not opened; the figure of 17 behaviour sets comes from a search summary |
| S45 | [US patent 10,926,179](https://patents.google.com/patent/US10926179B2/en) | legal document | claims 1 to 16 read; status is Google's estimate |
| S46 | Godot 4.8 docs: [Android export](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html), [C#](https://docs.godotengine.org/en/4.8/tutorials/scripting/c_sharp/index.html) | documentation | page summaries |
| S47 | [ROCm supported GPUs](https://rocm.docs.amd.com/en/latest/release/gpu_os_support.html) | documentation | page summary, ROCm 10.2.0 |
| S48 | [ONNX Runtime on mobile](https://onnxruntime.ai/docs/tutorials/mobile/) | documentation | page summary |
| S49 | Case-based adaptive AI: [2009 article record](https://repository.tilburguniversity.edu/items/898f07ea-9bd2-4a35-a520-b22416d6903a), [thesis record](https://research.tilburguniversity.edu/en/publications/rapid-adaptation-of-video-game-ai/) | peer-reviewed; thesis | search summary only; the thesis page refused access |
| S50 | [Neural networks in Supreme Commander 2](http://www.gameaipro.com/GameAIPro/GameAIPro_Chapter30_Using_Neural_Networks_to_Control_Agent_Threat_Response.pdf) | book chapter by the developer | mostly read |
| S51 | [The AI systems of Left 4 Dead](https://steamcdn-a.akamaihd.net/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf) | talk | pacing part read |
| S52 | [Modular tactical influence maps](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter30_Modular_Tactical_Influence_Maps.pdf) | book chapter | part |
| S53 | [Tactical position selection](http://www.gameaipro.com/GameAIPro/GameAIPro_Chapter26_Tactical_Position_Selection.pdf) | book chapter by the developer | part |
| S54 | Godot search results, for example [Grid Tactics Foundation](https://store.godotengine.org/asset/mesh-lab/grid-tactics-foundation/), [nodot](https://github.com/NodotProject/nodot), [cover forum thread](https://godotforums.org/d/42724-do-you-know-to-make-any-a-cover-system-for-an-enemy-ai) | code, secondary | search summary only |
| S55 | [Godot 4.8 RandomNumberGenerator](https://docs.godotengine.org/en/4.8/classes/class_randomnumbergenerator.html) | documentation | read |
| S56 | [Evolved behaviour trees for combat simulation](https://link.springer.com/article/10.1007/s10479-021-04225-7) | peer-reviewed | search summary only; page blocked automated reading |

Attempted and not opened: the irace technical report (timed out), the XCOM talk video, the PC Gamer report (cut off), and an interpretable multi-agent RL paper from the University of Trento (not a readable file).
