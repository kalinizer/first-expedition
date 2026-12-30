# Research for the living worlds, 30 December 2026

What was read for `core/world/Annals.gd`, `Lore.gd` and `Errands.gd`, what was taken from it, and what was not.
**Read** means the text itself. **Partly** means that a tool handed over the first part word for word and the rest as a summary. **Excerpt** means search results and a summary, not the whole text. **Abstract** means only the public summary. No code was copied and no library added: everything in the game is its own GDScript.

| Reference | Kind | Main idea | Strength | Limitation | Decision |
|---|---|---|---|---|---|
| Riedl & Young 2010, *Narrative Planning: Balancing Plot and Character* (read) | Research, algorithm described in the paper | A plan links every step to the step that made it possible, and a character only pursues a goal that something gave them | Explains why a story feels caused and its people feel like people | A search over plans, too slow and too open-ended to run at the start of every account | **Taken as rules:** every event names its causes; a side may only act on a fact that already exists, and out of its own want or nature. Built forward by simulation, not by search |
| Breault, Ouellet & Davies 2021, *Let CONAN tell you a story* (read) | Research demonstration | World as facts, actions with conditions and effects, quests from what characters prefer | Quests come from the state of the world | Their quests can be long and flat; no truth against belief | **Taken:** facts, `needs`, `not`, `gives`, `takes` for every act in `data/history.json` |
| Prins et al. 2023, *StoryWorld* (read) | Research demonstration | Events leave memories, memories make knowledge and wishes | Who knows what is part of the model | Authors call the memory too simple | **Taken:** each event stores who knows of it. Whoever did it lies, whoever heard repeats the lie |
| de Lima, Feijó & Furtado, quests with genetic algorithms and planning (abstract) | Research | Evolves quests towards a story arc | Steers tension | Costs many evaluations; result hard to explain when it is wrong | **Not used.** Three tries and a checker are enough here, see the numbers in `docs/LIVING_WORLD.md` |
| Kreminski & Wardrip-Fruin 2018, *Storylets Design Space* (read) | Concept | Small pieces of story, each with a condition | Writing stays by hand, order does not | Without a director the same piece repeats | **Taken:** `data/errands.json` is a set of storylets bound to events. The director lowers the worth of what was just seen |
| *A New Non-Deterministic Drama Manager*, 2020 (**could not be read**: the DOI in the brief answered 404) | – | – | – | – | Nothing is claimed from it. The director follows the storylet paper and our own tests |
| Kreminski et al., *Generative Games as Storytelling Partners* (partly, about four fifths) | Concept | Players finish the story when the game gives it in steps and with edges | Fits a game about loss | – | **Taken:** the World page shows what is missing ("3 more things happened that nobody has mentioned") |
| Grinblat & Bucklew 2017, history in *Caves of Qud* (excerpt) | Shipped game | First the event, then a reason for it; the same event told in two ways | Cheap, and reads as history | Reasons are made up afterwards, so they do not hold if you dig | **Half taken:** two tellings of one event, yes. Reasons afterwards, no: ours must hold, because quests are built on them |
| Dwarf Fortress, interview with Tarn Adams, 2008 (partly, about two thirds) | Shipped game | A long simulated past that the player finds later | Consequences are real, because they were simulated | The part that could be read is mostly about how the program works, not about how its history is made, so little can be taken from it | **Own decision:** simulate too, but only 10 to 14 events that all matter to the Tower |
| Emily Short on quality-based and salience-based narrative (excerpt) | Concept | Show everything allowed, or the one thing that fits best | Clear choice for a designer | – | **Taken:** one errand at a time, the one that fits best. Fits "little micromanagement" |

## Tools that could have been used

| Tool | Licence, last change | Language | Decision |
|---|---|---|---|
| [inkle/ink](https://github.com/inkle/ink) | MIT, November 2026 | C# | Good for long branching dialogue. Our game is GDScript without .NET, and the texts are short cards with values. Not used |
| [paulloz/godot-ink](https://github.com/paulloz/godot-ink) | MIT, July 2026 | C# | Would need the .NET build of Godot. Not used |
| [storylet-studio/storylets](https://github.com/storylet-studio/storylets) | MIT, December 2026, 16 stars | TypeScript, with a GDScript runtime | **The one real alternative.** Closest to what we need and it runs in Godot. Against it: our conditions ask a generated history, its cards would need the same code around them, and chance and saves must run through our own streams for the server to agree. The part it would replace is about 60 lines. Worth another look if somebody writes hundreds of cards and wants its editor |
| [galaxykate/tracery](https://github.com/galaxykate/tracery) and [spandrel](https://github.com/gordonbrander/spandrel), [tracery-rs](https://github.com/caranatar/tracery-rs) | Apache 2.0, MIT, MIT | JavaScript, TypeScript, Rust | Grammars make variety without sense. `String.format` with checked values does our part. Not used. The Gamedeveloper article on Tracery could not be opened |
| [ShiJbey/neighborly](https://github.com/ShiJbey/neighborly) | MIT, archived April 2026 | Python | Simulates every person of a town. Not maintained and another language. Only looked at |
| [Ceptre](https://github.com/chrisamaphone/interactive-lp) | no standard licence, 2024 | Standard ML | Rules over facts, close to our acts. Only looked at |
| A language model, at run time | – | – | **Not used.** The game must run offline, give the same world for the same seed on phone and server, and cost nothing per player. It could help an author to draft lines, which a person then reads |

Licences and dates are as GitHub gave them on the day this was written. Only descriptions and file lists of these repositories were looked at, not their whole source.
