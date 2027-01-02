# Fight vault: what makes a big enemy readable

Watched in a browser on 2 January 2027, stepped through by time. Nothing was downloaded, no picture, move set or choreography is kept here or in the
game: only how long things last and why that works. Five were watched, not the fifteen of the list. They are few on purpose and lean towards heavy
fighters, because the lord of Floor 10 was waiting for them. Times are read from strips 0.10 to 0.15 s apart, so they are right to about that much.

| Watched | What was measured | What it does |
|---|---|---|
| [Sekiro, Isshin](https://www.youtube.com/watch?v=grp0df15iig), 53 to 60 s | Blade held high about 0.5 s, down in 0.1 to 0.2 s, then about 0.9 s of near stillness before the next chain | The blow itself is always fast. What warns is the hold, what gives room is the stillness |
| [Elden Ring, Godfrey](https://www.youtube.com/watch?v=1ALcyTpizr0), 60 to 70 s | Wind-ups of about 1.0, 0.4 and 1.1 s in one chain. The ground bursts about 1 s after an axe has landed | The chain is uneven, so it cannot be answered by counting. The second danger comes where people have just relaxed |
| [Dark Souls, Smough](https://www.youtube.com/watch?v=OAjADK7pK4I), 82 to 92 s | In the air about 0.8 s, then 1.3 to 1.5 s beside his hammer before he moves. When he changes, 150 to 156 s: some 3 s upright with his arms out | The bigger the blow, the longer he is open. Everybody sees that the fight is about to change |
| [Seven Samurai, the duel](https://www.youtube.com/watch?v=GOgeAf1L2Ik) | About 6 s of two people standing still, one blow, and three cuts to those who watch | Stillness is what gives one blow weight. Faces tell what it meant |
| [Demon Slayer, Uzui and Gyutaro](https://www.youtube.com/watch?v=yVndvvCdvU4), 60 to 71 s | Bursts of 2 to 3 s, then 2.3 s almost frozen on one face, an eye filling the picture just before the next strike | Fast only reads as fast next to something that stands |

## The rules taken from it

1. **Slow up, a hold, fast down.** The blow takes the same short time for a hammer and for a knife; only the gathering is long.
2. **Uneven chains.** Middle, short, long. Never three equal ones.
3. **The last one is the worst, and the longest to see.**
4. **After the biggest blow, open.** As long as the blow was dangerous, and it must show in the body.
5. **The ground answers late.** One more danger about a second after, drawn on the floor before it comes.
6. **A change of mind is a pause.** Two seconds and more in which he does nothing but be seen.

## What was changed for this game

Those players steer one body with their thumbs. Here somebody gives orders to five people, so a wind-up of 0.4 s cannot be answered at all: it would be
damage by decree. The lord of Floor 10 therefore has 1.3, 0.8 and 1.7 s. The order of short and long is kept, the lengths are our own, and so are all of his
drawings (`data/stances.json`). See `core/combat/BossMoves.gd` and his row in `data/floors_1_20.json`.
