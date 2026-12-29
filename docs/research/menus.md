# Menu and management UI research (740x360, 48-unit targets, ~40 people)

"Read" = page opened. "Snippet" = search result only, unverified. Layouts below are my proposals, not copies.

## Principles

**1. Build menu**
- Get out of the way once something is picked. Sims 4 collapses its catalogue on selection and reopens where you were (read) https://news.xbox.com/en-us/2023/05/30/the-sims-4-xbox-buttons/
- Name the items, and give them space. Against the Storm added names and widened its construction menu after complaints; it did not shrink it (read) https://eremitegames.com/interface-hotfix-we-hear-you/
- Categories first, items second: Frostpunk console's radial (read). It suits a thumbstick; on touch I expect rings to waste space. https://news.xbox.com/en-us/2019/09/20/frostpunk-console-edition-radial-driven-design-of-gameplay-and-controls/

**2. Group orders**
- Per-person, per-hour grids do not scale. RimWorld schedules are per colonist (read) https://rimworldwiki.com/wiki/Schedule ; a player with 55 pawns and mechs wanted one-step assignment and got it from a mod (read) https://steamcommunity.com/app/294100/discussions/0/6682809959397132866
- Fine-grained schedules can backfire by interrupting work and adding travel (one player, read) https://steamcommunity.com/app/294100/discussions/0/3211505894110442135
- Rigid priorities produce silly behaviour, such as hauling distant items first (read) https://rimworldwiki.com/wiki/Work
- Indirect control fails when people ignore emergencies or stay locked on the wrong task (Majesty 2 thread, read) https://steamcommunity.com/app/73020/discussions/0/612823460263268132
  So: an order must yield to danger and hunger.

**3. Maps**
- Darkest Dungeon: small corner map, icons per content, distinct unexplored/scouted/visited shading, clear "you are here" (read) https://darkestdungeon.wiki.gg/wiki/Dungeon_map
- Slay the Spire: branching upward graph, planned ahead (third-party page, read) https://saschb2b.github.io/game-mechanics/games/slay-the-spire/map-and-nodes
- Arknights: tapping a stage offers layout, enemies, rewards before committing (read) https://arknights.wiki.gg/wiki/Operations
- Limbus: distinct icons for node types (read; layout not described) https://limbuscompany.wiki.gg/wiki/Mirror_Dungeons

**4. Reports and death**
- Losses should hurt but leave a usable bench (read) https://gamedeveloper.com/design/encouraging-the-player-to-have-a-deep-bench-darkest-dungeon
- Battle Brothers players asked for a way to review the dead (snippet) https://steamcommunity.com/app/365360/discussions/0/3183345176714898341
- Darkest Dungeon shows state changes as explicit numbers, and uses speech and a paused reveal (read) https://gamedeveloper.com/design/game-design-deep-dive-i-darkest-dungeon-s-i-affliction-system

**5. Sacrifice**
- Persona 5 frames fusion as execution ("Guillotine"), so the verb itself carries the cost (read, partial page) https://en.wikipedia.org/wiki/Persona_5
- My inference, not sourced: repeated fusion turns units into ingredients. Weight needs a history the player remembers, not a longer animation. SMT's screens: **not verified**. Lobotomy Corporation: found nothing on a comparable screen.

**6. Title and loading**
- Set the tone before play; restraint suits heavy stories; the title can change with progress (read) https://www.superjumpmagazine.com/the-unappreciated-beauty-of-the-title-screen/

**7. Helper who does chores**
- **Weak evidence: I found no source on an adviser offering to do a task.** Constant talking helpers annoy (snippet) https://tvtropes.org/pmwiki/pmwiki.php/Main/AnnoyingVideoGameHelper
- Proposed rule: speak only with a doable offer ("6 are hungry. Feed them?"), show who is affected, allow undo, "stop asking" per chore.

## Screens

### Title
**A. The roster hall.** A still ink scene with your living people; dead names on paper at one edge; Continue in red. Stronger attachment and changes with progress; needs art states and is empty on a first run. 
**B. Carved word.** Serif title, three text buttons, one slow ambient loop. Cheapest and most legible; forgettable.
**Pick:** B's layout with A's memory, a few names under the title once someone has died.

### Loading
**A. One person's line.** A living person's name, portrait and one true fact from the save. Builds attachment cheaply; repeats if the facts are thin, and may flash past.
**B. Descent mark.** A hand-inked bar tracing floor depth, plus one rule tip. Honest progress and teaches; generic mood.
**Pick:** A, falling back to B on a new save. Never hold the screen open just to be read.

### Lobby orders
**A. Order bar.** Bottom strip: All train / rest / eat / Auto; tapping one opens a one-line confirm: "31 will go, 9 skipped (hurt 5, pinned 4)", with Undo. Two taps and the hall stays visible; coarse, and only one activity at once.
**B. Squad board.** A side sheet with 3-4 named groups, each given a standing routine; drag people between them. Far less repeat work and handles mixed needs; more setup, and drag among 40 small portraits is fiddly on a phone.
**Pick:** A first, with an Everyone / squad selector so B can grow from it. Orders are temporary, expire back to routine, and never override emergencies or pinned people.

### Build
**A. Bottom tray.** About 112 units high: category tabs, then a sideways row of named cards with cost; it shrinks to a Cancel chip while placing. Keeps the hall's width; a 360-high screen loses nearly a third, and tabs plus cards are tight.
**B. Right drawer.** About 240 wide, vertical list with name, cost and one-line effect; collapses while placing. Reads and scrolls better and suits desktop; covers a third of the width and may hide the build spot.
**Pick:** A, since the 2.5D hall is probably wide. Pause or not should be a separate setting.

### Floor map
**A. Vertical shaft.** Floors stacked downward, branching nodes, scroll; tapping a node opens a side card with threat and reward. Shows depth and supports planning; at 360 high only about 3-4 rows fit.
**B. Horizontal route.** Current floor left to right, next 3 choices large, deeper floors fogged. Fits landscape and is easy to tap; weaker long planning and sense of descent.
**Pick:** B, with a thin depth gauge at the edge to keep the descent. Icons need distinct shapes, not colour.

### Synthesis chamber
**A. Facing each other.** Giver left, receiver right, with their shared history and one spoken line; a centre column shows exact gains and what vanishes (name, skills, bonds). Then press-and-hold the red button. Informed and personal; text-dense at 740x360.
**B. Walk into the chamber.** You drag the giver to the door; the screen empties to them and the receiver, gains behind a tap; holding shuts the door, releasing early cancels. Strongest ritual and feeling; slower, and hidden numbers can cause regret that feels like a trick.
**Pick:** A's information with B's hold-to-close. Show consequences before, never after. Turn the giver's card to paper only once done. Do not add a skip-confirm option.

### After the expedition
**A. Dead first, then the living.** Each death gets a paper card (name, floor, cause, days with you), then a compact list of survivors and loot. Gives loss room; repeated taps after a wipe.
**B. One ledger page.** All 4 or more in rows: changes, injuries, the dead as paper rows; tap for detail. Fast and comparable; a death reads as a data row.
**Pick:** A for deaths (one "see all" after the first), then B. Keep the dead reviewable later.

### Person
**A. Split sheet.** Portrait and name fixed left; right tabs: Now, Skills, Story. Current state and order buttons first. Fast to manage; history is a tab away.
**B. One scrolling record.** Portrait, then a timeline of floors, injuries, friends, with skills inline. Builds attachment; slow to find a stat, poor for 40 people.
**Pick:** A, with one history line under the name, previous/next arrows, and a persistent Back. For navigation trouble: every panel closes the same way, in the same corner, and tapping outside closes it (never the synthesis confirm).

## Not verified
SMT fusion screens; Game UI Database and Interface In Game (not opened); Fallout Shelter and Two Point build/order screens (snippets only, unused). Gematsu, Push Square, Megaten Wiki and GameSpot returned 403. All layouts need testing on a real phone.

## Ten layouts (tests/Layouts.gd), 2026-12-29
Looked at the store screenshots of Darkest Dungeon, XCOM 2, Persona 5 Royal, Metaphor, This War of Mine, Citizen Sleeper, Suzerain, Limbus Company, Crusader Kings III, Against the Storm, Inscryption, Frostpunk 2.
Taken from them is where things stand and what stays on screen, nothing drawn.
1 rooms (XCOM, This War of Mine), 2 pins (Citizen Sleeper), 3 one column of talk (Disco Elysium, Suzerain), 4 the people always on the right (Darkest Dungeon), 5 cards on a table (Inscryption), 6 giant words (Metaphor, Persona 5), 7 morning board (Football Manager), 8 columns (Crusader Kings III), 9 ring (Crusader Kings III on consoles), 10 the day as a chart (RimWorld).
Numbers in the pictures are examples, except the synthesis forecast, which the game worked out.
