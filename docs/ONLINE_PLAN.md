# Going online: plan

**Decided by the owner on 29 December: the game runs from a server, and the server owns the account.** Where an older line below
says otherwise, the section "The server owns the account" wins.

**Built in round 28, for this computer only: steps 2, 3 and 4 of "Order" below. How to use it, what is safe and what is missing: `docs/SERVER.md`.**
Not built: the tunnel (5), a host (6), and live content other than News.

## What the owner wants
Players log in, their progress loads, and events and updates arrive without a new version of the app. The server is the
owner's own computer for now.

## The server owns the account
| On the server | On the device |
|---|---|
| Account, seed, difficulty, stores, people, the dead | Pictures, sound, menus, camera |
| Summons, synthesis, promotion, building, dawn, the passing of time | The fight, so that no tap waits for the connection |
| The final word on every fight | The orders given in it, each with its tick |

- The server runs the same `core/` without a screen. The rules are not written twice.
- A command goes up ("summon", "send these five to floor 4"), the server applies it to its `GameSession` and sends the result back.
- A fight starts from what the server sent: seed, floor, squad. At the end the device sends its orders, and the server fights it
  again. What the server gets is what happened.
- A closed app or a cut line in a fight: the orders go up as they are given. If nobody comes back, the server plays the fight to its end
  with the orders it has. Pulling the plug must not save anybody.
- No server, no game. The app says so plainly and tries again.
- The check needs a fight to come out the same on every machine. `<game> --headless -- --replay-proof` prints fingerprints to compare.
- App and server must have the same rules and numbers. The app sends its version, and an old one is asked to update.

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
- While it sleeps nobody can play. That is acceptable for friends, not for a playtest.

## Rules
1. Content has a version and the lowest app version it works with. The app checks types and ranges, and keeps the last good copy.
2. New content is taken up on the login screen, never during a fight: the same seed has to give the same fight.
3. Content is signed. The app holds only the public key, so a stolen address cannot push fake events.
4. Sign-in: first a guest account with a transfer code. Later Google or Apple. Never passwords of our own.
5. The server's copy is the account. Every command carries the number of the state it was given on; one given on an old state is refused, and the
   device loads the new one. So a second device can never overwrite the first.
6. The server keeps older saves of every account, and a daily copy goes to a second place.
7. The salt in the app is no protection. Only what the server worked out itself counts.

## Order
1. Prove that a fight replays the same on Mac, Linux and a phone.
2. Record the orders of a fight with their ticks, and fight it again from them. **Done.**
3. A server on this computer: guest account, commands, fights checked. Tests for each way it can go wrong: no connection, two devices, a kill halfway. **Done.**
4. Live content from the same server. **Done for News.**
5. Tunnel and a few friends.
6. An always-on host before the real playtest.

## Open for the owner
Which host and what it may cost a month, and whether accounts from before the server may be taken over. They could have been edited.
