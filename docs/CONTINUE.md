# Continue here

For whoever carries on: another Claude session, or somebody else's Claude. This page is kept current after every round. If it and an older note disagree, this page wins.

## To the person starting it
1. Clone the repository, switch to the branch `lobby-rings`, and install **Godot 4.8 stable** (standard version, godotengine.org).
2. Start Claude Code in that folder and paste this:

> Read docs/CONTINUE.md, then AGENTS.md and docs/ROADMAP.md. Take the first round in ROADMAP.md that is not ticked and is not marked as needing the owner. Build it, add a check for every new rule, look at it in the real client, run the whole suite, write the log, tick the round, update docs/CONTINUE.md and commit locally. Then take the next one. Do not push, publish, download or create accounts without my yes. Stop when only rounds that need the owner are left.

Only one of you works on this branch at a time. Pull before you start, and hand it back with a push that its owner has agreed to.

## Where it stands, 30 December 2026
- Branch `lobby-rings`. 62 cases, 2,983 checks, 0 failed. Build 15 was made from it for Mac.
- Checklist (`docs/NOVEL_CHECKLIST.md`, 40 items): 14 done, 8 partly, 18 open. The order is in `docs/ROADMAP.md`.
- **On the branch `living-citadel`, not merged and not pushed: the living lobby** (Phase 1 of the owner's master prompt). Time runs while you watch, paused or at 1x to 5x,
  people choose what they do and say why, and may refuse. `core/ai/LobbyLife.gd` and `data/lobby.json` decide, `core/GameState.gd` holds the speed, `render/citadel/CitadelCrowd.gd` walks them,
  `ui/hud/SpeedStrip.gd` and `EventFeed.gd` show it. `tests/LobbyLog.gd` writes a diary of any base. **It waits at Checkpoint 1 for the owner. Phase 2 does not start without a yes.**
- **Next: round 10**, weekday dungeons. Finished on the branch `round-10` (`cf46394`), not merged: six bot accounts buried 64 people with the doors and 29 without, and two accounts make most of that. Find out why, then merge.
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
