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
- Pictures (`render/salin/*.gd`, Node3D, `arena.sim`) and `ui/salin/SalinHud.gd` (`hud.sim`) only read.

## Stages
- [ ] 1 the smallest test: "Well!", four acts, shadows before bodies, one line why, copies to be checked before the fight
- [ ] 2 the empty place
- [ ] 3 naming, handing on, trust, tiredness, words that die out
- [ ] 4 the supper table
- [ ] 5 told shadows
- [ ] 6 the oath
- [ ] 7 theft and bluffing (own module, own switch)
- [ ] 8 fate or fault, with luck of their own for each person
- [ ] 9 The Told
- [ ] TEST build and test sheet
- [ ] old save, speed, whole suite

## Decisions
- The owner asked for a swarm on 31 December 2026, so there were more than two helpers at once. Each had files of their own.
- A copy of a wrong copy still has one mistake: the change is measured from what happened, not from the teller.

## Known problems
