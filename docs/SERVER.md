# The game server

Built in round 28. It runs on this computer and answers this computer only. Offline play is unchanged and stays the default.

## Use it
```
tools/server/start.sh      # starts it on 127.0.0.1:47800
tools/server/status.sh     # does it run, how many accounts, its last lines
tools/server/stop.sh
```
In the game: title screen, "Play on a server", "New account". Write the transfer code down: it is shown there, can be shown again on
that device, and nobody else has it.

Settings, before the command: `SERVER_PORT=5000`, `SERVER_DATA=/some/folder`, `GODOT=/path/to/godot`. There is no setting for listening
anywhere but here.

App and server have to come from the same version. The build number and a fingerprint of all of `data/` are compared, and a device that
does not fit is told so. **A change of code alone is not noticed**: raise `config/version` in `project.godot` with every build given away.

After a restart of the computer the server is off until it is started again.

## Where things lie
`~/Library/Application Support/First Expedition Server` (Linux: `~/.local/share/first-expedition-server`), readable for the owner only:

| | |
|---|---|
| `accounts/<id>.sav` | one file for each account |
| `older/<id>/` | how it was before, one every ten minutes of play, the last 12 |
| `daily/<date>/` | every account once a day, 14 days |
| `news/` | the signed news it hands out |
| `keys/news_private.key` | signs the news. **Keep a copy somewhere safe.** Without it no app that is out there takes news any more |
| `server.log` | starts, new accounts by id, fights nobody came back to. Never a code |

To bring an older copy back: stop the server, copy it over `accounts/<id>.sav`, start it. A damaged file is replaced by the newest good
older copy by itself and kept as `.damaged`.

## How it works
- `net/GameServer.gd` holds a `GameSession` for each account somebody plays: the same `core/`, without a screen.
- The device does every command at once and sends the same one up. The server does it too and answers with a fingerprint of the whole
  account. If the two differ, the server is right, and the device goes back to the title screen and says why.
- Every command carries the number of the state it was given on and an id of its own. An old number is refused. The same id twice is
  done once, so a command whose answer was lost can be sent again.
- An answer goes out only after the account is on the disk: a new file, then a rename.
- Fights: `core/combat/FightRecord.gd`. The device sends each order with its tick, and once a second how far it is. The server fights along.
  A tick that was reported cannot be taken back.
- A cut line stops the game and is tried again. In the Tower the server waits one minute, then plays the fight to its end with the orders it has.
- Opening the account on a second device closes it on the first.
- `net/CommandGate.gd` is the list of commands and what each may be given. Messages are JSON of at most 64 KB. Nothing from the line
  becomes an object or a script.
- `net/ServerLink.gd` is the device's side.

## The ranking and a look at another base
Built in round 29. Two questions change nothing in any account: `board` and `visit`. Only a device that has opened an account may ask.
- **Where it comes from.** `net/PublicBoard.gd` reads what the server itself worked out, after each save, and all accounts at the start. What a device says about itself
  is never used. On the list is every account that has cleared a floor, also while nobody plays it.
- **What others see:** the name over the gate if there is one, renown, floors, day, how many people, how many dead, seasons kept. A look adds the
  buildings with their levels, and the first names of the last three dead with the day. **Never** the id, the seed, the code, the names of the living, or when somebody plays.
- **A look is asked for by place** in the list that device was given last. The ids stay on the server. Nothing is written, and the other Master is not told.
- **Names** are what the player typed, cut to 18 signs, without anything that turns the writing round, stacks on a letter or cannot be seen. **There is no filter for rude words**, and nobody can report one.
- The first 40 and three on each side of whoever asks. Put in order at most once a second. One look every 0.4 seconds for each line.
- The device takes an answer only if every field has the form it should have.
- **Pay does not follow it.** The daily gold for a place still goes by the place among the 24 invented Masters. Both sides have to work out the same gold, and
  the device cannot know the others at that moment. The page says so.

The line speaks version 2 since then: **a server that was started before has to be started again** with the new app.

## News without a new app
```
tools/server/news.sh my_news.json
{"version": 2, "min_app": 17, "items": [{"id": "rain", "kind": "Event", "title": "Rain", "text": "It rains."}]}
```
`version` has to go up each time. The server need not be stopped. A device takes news when it connects and keeps the last good copy, also
for offline play. The app believes only what is signed with the key whose public half is in `data/server.json`.
Only the News page can be changed this way. Numbers, odds and event texts cannot yet: both sides would have to change over at the same moment.

## What is safe, and what is not
Tested in `tests/cases/x_server.gd`: no connection, two devices, a wrong code, stale numbers, twenty-eight wrong commands, broken and oversized
messages, a device that cheats in a fight, a cut line (also with a whole fight lost on the way), a server killed between commands and in a fight, a damaged file.

Weak spots, all known:
- **The line is not encrypted.** The code goes over it as it is. For that reason the app refuses any address but this computer.
- A device gets the whole account, with its seed. A changed app can work out the next summons, or try a fight many times in private before it
  plays the best one. It cannot change what comes out.
- A device that stays connected can stop in the middle of a fight for as long as it likes, as with Pause.
- A device that says a fight is over when it is not makes the server play the rest in one go, and everybody else waits for that long.
- Saved means handed to the system. If the power goes, the last seconds can be missing.
- All copies are on the same disk as the accounts.
- A lost code cannot be replaced, and one that got out cannot be changed.
- Several accounts of one person all stand on the ranking. Whoever tries a fight in private until it goes well also stands higher for it.
- One process, one processor core. How many can play at once has not been measured.

## Before friends can join over the internet
1. An encrypted line, and then the app may dial other addresses. A tunnel such as Cloudflare's speaks WebSocket: only `net/Wire.gd` changes.
2. The tunnel itself, or a rented computer. This server must not simply be opened to the network.
3. A copy of `daily/` and of `keys/` on another disk or computer.
4. A way to change a code. Later a sign-in with Google or Apple.
5. Limits for each address, not only for each line.
6. Something that starts the server with the computer and says when it is down.
7. The same fights on Linux, Windows and a phone: compare `--replay-proof` (see `docs/ONLINE_PLAN.md`). Only the Mac has been tested here.
