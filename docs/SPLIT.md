# Two people, two Claudes

Each side owns folders. Nobody edits the other's folders. That is what keeps merges boring.

| | **Art** (the owner, on the Mac with the tools) | **Code** (the friend) |
|---|---|---|
| Work | People, faces, hair, clothes, monsters, animation, buildings, trailer, sound | Checklist rounds in `docs/ROADMAP.md`, balance, bugs, tests |
| Owns | `tools/` except `tools/dev`, `render/hero`, `render/portrait`, `assets/`, `data/sprite_frames.json`, `data/looks.json` | `core/`, `ui/`, `tests/`, `tools/dev`, every other file in `data/`, `docs/ROADMAP.md` |
| Branch | `art` | `code` |
| Why this way | Drawing people again needs Blender, MPFB and the bake tools, which are not in the repository | Needs only Godot 4.8 and a clone |

`render/arena`, `render/citadel` and `ui/` screens: whoever needs them says so first. By default they belong to Code.

## The one place where both meet
Code asks for a movement, a part or a look by name. Art draws it under that name. The names are in `data/sprite_frames.json` and `assets/people/parts.json`.
- Art never renames or removes a name that exists. New names are fine.
- Code never edits a picture. It writes what it needs in the list at the bottom of this page and uses an existing movement until it is there.
- `core/hero/FaceGenes.gd`, `Looks.gd` and `Dna.gd` decide who gets which face. Changing the order or number of genes changes everybody in every save, so talk first.
- `assets/sprites.png` and `sprites.json` cannot be merged. Only Art writes them.

## Sound
Only real recordings with a free licence (CC0). Nothing calculated by a script: the owner hears it. The game's own sounds are recordings too since 30 December (`docs/licenses.md`).

## How a day goes
1. `git fetch`, then merge `lobby-rings` into your own branch.
2. Work and commit on your own branch. Small commits.
3. Before handing over: `tools/dev/cases.sh`, all green.
4. Open a pull request into `lobby-rings`. The other person looks at it and merges. Never push straight to `lobby-rings`, never force-push.
5. The one who merges second fixes the conflict, if there is one.

Often is better: once a day at least. Two weeks apart is where it hurts.

## Before the friend starts
- The owner invites them on GitHub: repository, Settings, Collaborators, Add people.
- The loop that works through the checklist on the owner's Mac stops. Two Claudes on the same round is the one thing this page cannot repair.

## What to paste into Claude
**Art:** Read docs/SPLIT.md and docs/CONTINUE.md. You are Art. Work on the branch `art` and touch only the folders Art owns. Show me one hero and one enemy before changing the rest.

**Code:** Read docs/SPLIT.md, docs/CONTINUE.md, AGENTS.md and docs/ROADMAP.md. You are Code. Work on the branch `code` and touch only the folders Code owns. Take the first round that is not ticked and does not need the owner, build it, test it, run tools/dev/cases.sh, log it, commit. Then the next one. Ask me before pushing, publishing or downloading.

## Changed on the other side, 1 January 2027
Art changed these files of Code, all tested: `render/arena/ArenaView.gd` (a parrying shield follows the blade), `ui/combat/CombatHUD.gd`, `ui/Captions.gd`, `ui/overlays/` (Archive, Settings, Credits), `ui/hud/Onboarding.gd`, `core/world/WhyUs.gd`, `core/world/Saga.gd`, and stream 110 (`LID`) in `core/rng/SeedManager.gd`. `data/licenses.json` is written by `tools/gen_licenses.py`: run it after every change of `docs/licenses.md`.

2 January: `render/arena/ArenaView.gd` (two people striking keep clear of each other, in the picture only), `render/citadel/CitadelCrowd.gd` and `ThreeTerraceCitadel.gd` (half-rate joints from afar, ways round tables), and for promotion, writs and the hard climb `core/GameSession.gd`, `core/citadel/StarRoad.gd`, `data/star_road.json`, `net/CommandGate.gd`. If something large is put into an open room, add it to "things" of that room, or people walk through it.

Also 2 January, section M: `core/combat/CombatSimulator.gd` (a blow has a name and a tempo), `core/combat/CombatUnit.gd` (six new fields, all saved), `render/arena/ArenaView.gd` (asks `Wielding` how somebody stands), and new `core/combat/Strings.gd`.

Also 2 January, section N: `core/combat/Strings.gd` and one line in `CombatSimulator` (a blow can go on to somebody else), `render/citadel/CitadelCrowd.gd` (a hand on the shoulder of whoever mourns).

## Asked of Art by Code
Nothing yet.
