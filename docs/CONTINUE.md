# Continue here

For whoever carries on: another Claude session, or somebody else's Claude. This page is kept current after every round. If it and an older note disagree, this page wins.

## To the person starting it
1. Clone the repository, switch to the branch `lobby-rings`, and install **Godot 4.8 stable** (standard version, godotengine.org).
2. Start Claude Code in that folder and paste this:

> Read docs/CONTINUE.md, then AGENTS.md and docs/ROADMAP.md. Take the first round in ROADMAP.md that is not ticked and is not marked as needing the owner. Build it, add a check for every new rule, look at it in the real client, run the whole suite, write the log, tick the round, update docs/CONTINUE.md and commit locally. Then take the next one. Do not push, publish, download or create accounts without my yes. Stop when only rounds that need the owner are left.

Only one of you works on this branch at a time. Pull before you start, and hand it back with a push that its owner has agreed to.

## Where it stands, 30 December 2026
- Branch `visual-overhaul`. 74 cases, 3,617 checks, 0 failed.
- Checklist (`docs/NOVEL_CHECKLIST.md`, 40 items): 14 done, 8 partly, 18 open. The order is in `docs/ROADMAP.md`.
- **The branch `visual-overhaul` is the newest.** It holds the living lobby (Phase 1), the new look of home, world and fights, and every sound from recordings.
  Read `docs/visual-style.md`, `docs/visual/` and `docs/licenses.md`. Phases of the owner's master prompt: 1, 3 and 5 done, 4 done except the heroes.
  **Phase 2 and everything about human characters belongs to a friend of the owner. Do not touch figures, portraits or their data without asking.**
- Weekday dungeons (round 10), strikes, officers, goals that change, holding back, the second squad and watching a fight again are in, from the owner's chapter notes. What was left out and why: `docs/research/chapter_notes_compared.md`.
- **Next:** Floors 11 to 20 (`docs/ROADMAP.md`), and a phone in somebody's hand.
- Partly done by later work, so read the code first: house rules (`House.gd`), enemies who come back (`Nemesis.gd`), stories from the past (`past_*` in `data/events.json`), hometowns, five and six stars.

## Commands
```
export GODOT=/path/to/godot            # on a Mac: .../Godot.app/Contents/MacOS/Godot
tools/dev/cases.sh                     # the whole suite, three cases at a time
tools/dev/cases.sh -j 2 x_house        # one case
tools/dev/shot.sh plan.txt out 1280x720   # pictures of the real client, see tests/Drive.gd
"$GODOT" --headless --path . --script res://tests/Climb.gd -- 4 Standard 1   # whole accounts, for balance
```
On 8 GB of memory run at most three Godot processes at once.

## What the owner wants
- Attachment and loss first. Depth in what exists before more buttons. Little micromanagement.
- Adult and drawn: ink lines, hard shadow. Not soft, not doll-like, no large eyes. No AI images.
- Straight answers, criticism where it is deserved, nothing claimed that was not tested. English or Taglish.
- "Infinite" means every seed is its own world and its own base. One seed is one world for everybody in it.

## Not in the repository
- The trailer and its tools. The owner found the first one unclear and stiff; a version in drawn panels is being tested.
- Builds and export templates. Release files are made on the owner's computer.

## Only with the owner's yes
Pushing, publishing, downloads, accounts with any service, anything reachable from the internet, money, final names.
