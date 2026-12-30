# Floors to explore (planned, nothing of it is built)

Asked for by the owner on 30 December 2026: "each floor doesn't have the same layout left to right, it's too predictable, like they'd explore, like a real map, finding stuff."

## How it is today
- A floor is a strip. A room is only how far right somebody stands (`FloorBlueprint.room_of(x)`), and a wall goes all the way across with one opening.
- Waves come when the squad has got far enough right (`at_x`), or when the last wave is dead.
- Finding a way already works on a graph of rooms and openings (`room_nav_graph`, `route`), so branches and loops need no new way of walking.
- About sixty places ask for the room by x alone. Portal, reserves, retreats, night watch and the dressing of the arena look at `walls[0]` or the right-hand edge.

## What it becomes
1. **A grid of rooms** instead of a strip: openings on every side, a main way that always reaches the goal, side rooms, at least one loop on larger floors, dead ends. From the seed, like everything else.
2. **Bands live in rooms.** They notice whoever comes in, or hear a fight next door. Some walk between rooms.
3. **Fog.** A room is dark until one of the squad has looked into it. The map before the door shows only what scouts know.
4. **Things to find** off the main way: chests, somebody lost, an old camp, a shortcut, an ambush, a page of the history of this world.
5. **They explore by themselves.** Who they are decides: the curious look into a side room, the careful stay together, the greedy go for the chest. The Master points somewhere, and does not steer.
6. **It has a price:** time, breath and blood. Straight for the goal is always possible.

## Order of work
1. `room_of` takes a place, not an x. The old floors must come out the same to the last decimal.
2. The generator and the check that every room can be reached. First for plain floors only; bosses, sieges, escorts and night visits keep their ground until the rest works.
3. Bands in rooms, fog, finds, exploring by character.
4. The arena draws walls in both directions, the camera follows, the map screen shows rooms.
5. Balance over whole accounts, speed, tests.

## Must hold
- An old save loads, and a fight that was running when it was saved ends on the ground it began on.
- The same seed gives the same map everywhere, or the server would call an honest player a cheat.
- Nobody can be stuck: from every room there is a way to the goal and back.
