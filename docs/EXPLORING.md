# Floors to explore

Asked for by the owner on 30 December 2026: "each floor doesn't have the same layout left to right, it's too predictable, like they'd explore, like a real map, finding stuff", then "towns, fallen towns, ruins, infinite variations", and when the first version came out as a grid of rooms: "not every map is a grid, just simulate real environments, you won't really know how the map is, like those open world games".

Built for the plain floors (mode Annihilation, from Floor 2 on, 18 of the first 30). Bosses, sieges, escorts, night visits, side doors, missions and trips with two squads keep their ground.

## What there is
- **The land** (`core/tower/Wilds.gd` grows it, `core/tower/Country.gd` knows the way). Woods, crags, lakes, a river with fords, trodden tracks, houses at any angle, or what is left of them. Cells of half a metre, out of (seed, floor). Every floor is another one, and the goal can lie in any direction.
- **What it was** (`core/tower/Places.gd`, `data/places.json`): 16 kinds of place, 12 ways it ended, 3 ages, 33 uses for its houses, a name. Every second one is a town out of the history of this world.
- **Fog by eyesight.** They know what they have laid eyes on, 10.5 m, not through walls, rock or woods. Water stops nobody's eye. The map in the corner has the squad in its middle and shows only what was seen, so it never says how much more there is. The map before the door shows as much as can be seen from the way in.
- **Bands live there.** They stand along the way and off it, and come when they are seen. Those in hiding come when somebody is among them. A band across open ground watches until the first one is dealt with. Half of those off the way who do not hide **walk a round** over three or four parts of the land. The squad hears steps before it sees anybody. Where a band is follows from the time alone (`Explore.whereabouts`), so a saved fight has nothing to remember about it.
- **Things to find**, most of them off the way: a chest, an old camp, a page of the history of this world. Weapons lie by racks, and two flasks a floor.
- **They explore by themselves** (`core/combat/Explore.gd`). Who they are, how hurt they are and how late it is decide how far they stray. A tap on the corner map points them somewhere, and they go there next.

- **They grab what lies there when they have to** (`core/combat/Grab.gd`, numbers in `data/combat_rules.json`, "grab"). Empty hands take up a fallen friend's weapon, or whatever else will do. An archer or mage with a blade in their face takes the nearest one, a friend's first, and gives it back when there is room. A fighter too far from a friend who has a few hits left throws what lies at their feet, once a minute at most. Whoever is nearly dead goes for a flask, unless somebody needs it more.

## How it is drawn
`render/arena/Scape.gd` (ground, woods, crags, water), `render/arena/Ruins.gd` (walls, what stood in the houses, what was left behind), `render/arena/Unseen.gd` (the dark), `ui/combat/LandMap.gd` (the corner map). What stands towards the camera stays low, so it never hides anybody.

## Must hold, and is tested (`x_explore`, `x_places`)
- An old save loads, and a fight that was running when it was saved ends on the ground it began on.
- The same seed gives the same land everywhere, or the server would call an honest player a cheat.
- From everywhere there is a way to the goal and back, and nobody goes through anything, however hard they are pushed.
- **Nobody waits for ever** (`x_standstill`). One fight in a hundred ran to its time limit because one of them could not get past a corner, circled a rock or could not choose between two fires, and the others waited. Whether a straight walk arrives is now worked out exactly (`Country.passes`), a path begins at the square with the shortest way on (`Country._onto`), and a fire is chosen by how long the walk is. Whoever has the shortest walk to a find fetches it, not whoever is nearest through a wall.
- The old floors come out the same to the last decimal: thirty fights compared.

## Not done
- Goals that surprise (somebody lost, a shortcut that opens), trips with two squads.
- Speed on a phone has not been measured.
