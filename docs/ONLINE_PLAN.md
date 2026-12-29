# Going online: plan

Nothing here is built except the News page, which reads `data/news.json` from inside the app.

## What the owner wants
Players log in, their progress loads, and events and updates arrive without a new version of the app. The server is the
owner's own computer for now.

## What can change without an app update
| Can be sent | Needs a new app |
|---|---|
| News, event texts, banners, prices, odds | New screens and new rules |
| Enemy numbers, floor rosters made of existing enemies | New enemy trades, attacks, floor mechanics |
| Names, dialogue, dawn choices in the existing form | New art, unless it is sent as plain images |

All numbers and texts already sit in `data/*.json` (about 143 KB together) and are read in one place, `Tables.table()`.
A newer copy from the server can be laid over the bundled one there.

Send data only, never Godot packs (`.pck`) or scripts. A pack can carry code, so whoever gets into the server could run code
on every player's device. The app stores also restrict downloaded code.

## Two separate things
**1. Live content.** Files everybody may read. No accounts, no database. Any static file host does it, and it stays up
when the owner's computer is off. This gives most of the "push it in real time" wish.

**2. Accounts and cloud saves.** Needs a program and a database that must not lose anything. In a game about permanent death,
a lost or doubled save is the worst bug there is.

## The owner's computer as the server
Good for: building it, and a test with a few friends.
Not good for strangers: when it sleeps, restarts or loses its connection, everybody is locked out, and one disk holds every save.
If the internet provider shares one address between customers, opening a router port does not even work.
- Do not open router ports. The server listens on this computer only, and a tunnel program connects outwards.
- Cloudflare's quick tunnel needs no account, but is for testing only, and its address is temporary. A lasting one needs an account and,
  as far as we could confirm, a domain.
- The game must start and play without the server. Local save first, upload when there is a connection.

## Rules
1. Content has a version and the lowest app version it works with. The app checks types and ranges, and keeps the last good copy.
2. New content is taken up on the login screen, never during a fight: the same seed has to give the same fight.
3. Content is signed. The app holds only the public key, so a stolen address cannot push fake events.
4. Sign-in: first a guest account with a transfer code. Later Google or Apple. Never passwords of our own.
5. A save goes up with its number (`IronmanSerializer` already counts every save) and the number it follows. If two devices played apart,
   the player chooses; nothing is merged and nothing is overwritten silently.
6. The server keeps older saves of every account, and a daily copy goes to a second place.
7. The salt in the app is no protection. Rankings against real players need the server to replay the fight from seed and orders.

## Order
1. Live content from a server on the same computer. Pull the plug and check that the game does not notice.
2. Guest accounts and cloud saves, same computer, with a test for each way it can go wrong: no connection, two devices, a kill halfway.
3. Tunnel, five friends, two weeks.
4. Move to an always-on host before anybody unknown plays.

## Open for the owner
Where the content files live (this computer or a static host), and whether the game may be played with no account at all.
