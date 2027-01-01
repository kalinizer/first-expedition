# First Expedition: The Tower Awaits. A 60-second gameplay reveal

Draft 2, 1 January 2027, after Grok's review. The owner's brief asks for a third-person action RPG reveal. This is that brief fitted to the game that exists.

## 1. What the brief assumes, and what is true

| The brief asks for | In the game | In the film |
|---|---|---|
| A hero the player steers, walking and fighting | **No.** The player is the Master. Five people fight by themselves; the Master gives orders | We stay with one person, the leader of the squad. Nothing in picture or text says that the viewer steers them |
| Third-person camera | **Not yet.** The game looks down from 50 degrees | Tried on 1 January in a real fight on Floor 1: it holds (`reveal/proof-low-camera.jpg`). Built into the game first, see 2 |
| First person | **Not yet.** | The same camera, a step further. Only where nothing stands within an arm's length, because it goes through shields and heads |
| Combo, dodge, parry, block, stagger | **Yes**, chosen by the people themselves | Filmed from real fights |
| Orders, retreat | **Yes** | One order, seen from above, and what comes of it below. This is the real game, so it is in the film |
| Exploring, touching things | **Partly.** The squad walks the road and finds the handcart on Floor 1. Its bowls and spoons are words, not things one can see | The handcart from outside, and the line somebody says |
| Bosses | **Yes** | Floor 3, and Floor 10: the Overlord with the barn door |
| NPCs, a settlement | **Yes**, a base where people eat, sit, mourn and train | Yes |
| A Keeper | **Not as a figure to meet** | Left out |
| The Tower in the landscape | **Painting only**, on the title screen | First and last picture, from the title screen |

## 2. The signature moment has to be true

The move from the Master's view down to somebody's shoulder exists: `render/teaser/CloseUp.gd`, built for the first teaser. It blends the lean of the bodies, keeps out of walls and people, and hides the interface (`reveal/proof-close-up.jpg`, a real boss fight on Floor 3). Only the film uses it so far, so the film would promise something the game does not do. It therefore goes into the game as **Look closer**: during a fight, go down to somebody, let go and be the Master again. It changes nothing in the fight.

Grok: a trick, unless it shows what cannot be seen from above. Agreed. What it has to show: a wound, fear, a refusal, who looked when somebody fell. If it is not good enough to ship, these shots go out of the film.

Eyes: Grok says never, because shields and heads fill the lens. That is right for fights. The owner wants first person as a signature, so one try, where nobody stands near: the quiet road after the fight. It stays only if it looks clean.

## 3. Storyboard

| Time | Shot | Camera | Sound |
|---|---|---|---|
| 0:00-0:05 | Floor 1, the fight is already on. An order is drawn on the ground and they move. Words: *You give the orders.* | Master | Rain, steel |
| 0:05-0:11 | **The dive:** in one move down to the shoulder of the one who got the order, as the blow lands on the shield | Master to shoulder, no cut | Muffled, then the hit at full |
| 0:11-0:16 | Parry, step aside, answer. The goblin reels. Words: *They do the fighting.* | Shoulder | Drums with the hits |
| 0:16-0:18 | Black. **FIRST EXPEDITION** | | One note |
| 0:18-0:25 | Afterwards. The squad walks the road; one of them goes up to the cart, a cloth moving on it. "That cart was packed by somebody." | Shoulder, and into the eyes if it holds | Steps in mud, wind |
| 0:25-0:35 | The base in one slow move: smith, table, two at the fire, somebody kneeling at the names. Words: *They live here.* | Sinking from Master height | Anvil, fire, voices |
| 0:35-0:38 | The Tower, and three of them looking at it | Slow push | Wind |
| 0:38-0:49 | The Overlord behind his barn door. Warning on the ground, the blow, somebody thrown, the archer, the door breaks | Master, dive, wide | Full music |
| 0:49-0:55 | Somebody does not get up. The nearest head turns. Words: *Nobody comes back.* | Shoulder, still | Everything out |
| 0:55-1:00 | **FIRST EXPEDITION: THE TOWER AWAITS.** small: *Work in progress. Captured in the game.* | | One hit, and its tail |

Differences from the brief, and why: it opens on the fight and not on a landscape, because most people will see it in a feed without sound, and the landscape is a painting. The order and the death are added, because command and loss are what this game has and the named references do not. The Keeper, "the player explores" and "your journey begins" are out, because the player does not walk.

## 3b. Faults the proof showed
Mended in the game: wrapped fists like white balls, dropped clubs standing upright, weapons beside the fist, shields in the air, people walking through the table. In the film: a better mixed squad, and the mess hall at a meal (`"live"` in `tools/teaser/Take.gd` lets the game's own hours pass first).

## 4. Limits

One 8 GB Mac: shots are rendered one at a time, 1920x1080, 30 pictures a second, with the game's own renderer. No AI pictures. Sound only from the recordings already in the repository.
