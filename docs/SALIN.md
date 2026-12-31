# Salin

Something my people really lived through becomes a word I can shout. Those who were there do it right. Those who only heard of it get exactly one
part wrong. When the last one who knows it dies, nobody answers. Offline, no AI service. Base: build 20, commit 10a9acd, tag `build-20-safe-local`:
135 cases, 6,668 checks, 0 failed.

## Rules
1. **Name it**: after a fight up to three moments are offered; one gets a short word.
2. **Carry it**: everybody has their own copy: did it, saw it, heard it, or nothing.
3. **Shout it**: the word is an order, and each body follows its own copy.
4. **Wrong, but clearly**: a heard copy has exactly one part changed: a side, the order of two steps, who does what, or a missing step.
5. **Lose it**: when the last carrier dies the word stays on the screen and nobody answers.
6. **Theft**: an enemy who heard it and got away knows how it begins. Then the Master can bluff: shout it, and they do the opposite.

Limits: a word needs a situation it fits, it tires whoever does it, and enemies read it more easily the more of them have heard it.

## How it is built
- `core/salin/SalinCore.gd`: the book, on plain dictionaries, knowing nothing of this game (to be used again elsewhere). Format in its header.
- `core/salin/Salin.gd`: switches, and who is asked when. `data/salin.json`: the ready-made word.
- One file for each stage, all called from hooks that are already placed. **Nobody edits a shared file for a hook without saying so.**
- Switches live in the account (`GameSession.salin["on"]`), off by default. The TEST build (feature `devicetest`) or `-- --salin` turns them on in `GameState`.
- With the switch off `sim.mind` has no key `salin` and a fight is that of build 20.
- In a fight, everything that matters is in `sim.mind["salin"][<part>]`: plain numbers, strings, arrays, dictionaries. It is saved with the fight.
- Chance only from `DeterministicStream.derive(s.root, TAG, index)` with the tags SALIN, SALIN_TOLD, THEFT, FATE, TOLDBOSS, OATH, or from `sim.minds`.
- `mind["salin"]["fight"]`, written by SalinFight, read by the pictures and by Theft:
  `{words: [{id, word, carriers: {hero id: {how, version, from, right: bool, beats: [..]}}}], now: {} or {id, bluff, target: uid, since: time, wait: seconds of shadow left,
  cast: {role: hero id}, does: {uid: [{does, to, side, when, at: Vector2, done: bool}]}, why: String}, tired: {hero id: seconds}, heard: {uid: times}, last: String (the one line after it)}`
  Later additions (who has it right, who was struck, the pace) stand in the header of `core/salin/SalinFight.gd`. The event `salin_line` carries `worked`.
- Pictures (`render/salin/*.gd`, Node3D, `arena.sim`) and `ui/salin/SalinHud.gd` (`hud.sim`) only read.

## Stages
- [x] 1 the smallest test: "Well!", four acts, shadows before bodies, one line why, copies to be checked before the fight
- [x] 2 the empty place
- [x] 3 naming, handing on, trust, tiredness, words that die out
- [x] 4 the supper table
- [x] 5 told shadows
- [x] 6 the oath
- [x] 7 theft and bluffing (own module, own switch)
- [x] 8 fate or fault, with luck of their own for each person
- [x] 9 The Told
- [ ] TEST build and test sheet
- [ ] old save, speed, whole suite

## Decisions
- The owner asked for a swarm on 31 December 2026, so there were more than two helpers at once. Each had files of their own.
- A copy of a wrong copy still has one mistake: the change is measured from what happened, not from the teller.
- Who dies out does not take a place among the six words any longer.
- "Was it my order?" counts 40 runs each way. In fights in which everybody fell the answer is nearly always the same both ways, and that is true.

## Measured (computer only, no person has played it yet)
- Four saves of build 20 with a fight going on: with the switch off the fight, four more days and the gold are those of build 20. With it on they go on without an error.
- The shouted word on floor 7, 60 fights for each player, seeds not used for tuning (standard error 6): good 55 % won and 2.03 dead a fight, normal 43 % and 2.63, lazy 33 % and 2.53, nobody shouting 28 % and 3.22. Good means that the copies heard wrong stay at home, normal that they do every second time. Between two neighbours the difference is within chance; between good and nobody it is not.
- The Told and the empty place were measured before the word was made stronger.
- The empty place, floors 4, 10, 17 and 22, 96 pairs of fights: won 45 without and 42 with it, deaths 2.24 and 2.44 a fight (difference 0.20, standard error 0.21).
- Theft on floor 6, 40 seeds, with the stronger word: open blows a shout: plain 0.63, bluff 0.70, a mix 0.73 (each about 0.07 either way), won 93, 90 and 93 %, nobody shouting 85 %. No clear best.
- Speed of one step of a fight on a quiet computer, 12,000 steps, three times: build 20 0.84 ms, now with Salin off 0.85 ms, with it on 0.87 to 0.89 ms. Not measured on a phone.
- The Told on floor 3, 40 fights: an echo won 92 %, The Told agreed on 95 %, disputed 65 %.
- Fate: one question took 3 to 28 s of computing, in slices of 4 ms, so up to 100 s on the screen of a computer. A phone is slower.

## Known problems
- For a lazy player the ready-made word almost never works (0.1 times a fight): with the usual five along there is always a wrong copy. That is the point of the game, but it may read as broken.
- Only the word "Well!" was measured in fights. Since then a word that worked also leaves everybody near it "Off guard" for 6 seconds: they take half as much again from every blow, a boss a quarter. Measured with that on seeds not used before: floor 7, 40 pairs, 48 % won against 22 % without the word (+0.25, error 0.07); floor 22, 44 pairs, 61 % against 41 % (+0.20, error 0.08).
- **On floors where the wall has to be held the word does not help.** Floor 14: 41 % against 54 % in 100 pairs, 54 % against 57 % in another 72. The shout itself works (487 health off them in 8 seconds), but then all of them strike back at once, those left stand further off, our people do not leave the wall to reach them, and after 40 seconds the lead is gone. Tried without any gain: a stronger and longer effect, weaker blows from whoever is off guard, a pause before the next wave, a longer rest after it, and keeping the squad's saved skills. Not solved.
- At 740 x 360 the legend and the line crowd the fight during the first two shouts.
- The marks on the parts of The Told crowd together when the boss bends.
- A move for two and "held while others got away" are offered in tests, but never came up in the fights the helpers played.

